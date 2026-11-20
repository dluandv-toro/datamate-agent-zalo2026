"""DataMate inference entry point: multi-sample text-to-SQL with dynamic view drafting and consensus voting."""

import argparse
import json
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from .ingest import cleanup_db, load_business, sandbox_db
from .llm import Engine
from .pipeline import Pipeline, load_questions, run_in_background
from .submission import write_submission


def parse_args(argv=None):
    p = argparse.ArgumentParser(description="DataMate Agent Inference Engine")
    p.add_argument(
        "--data",
        type=Path,
        required=True,
        help="Path to data directory containing questions.jsonl and data/<shop>",
    )
    p.add_argument(
        "--output",
        type=Path,
        required=True,
        help="Output directory for submission.jsonl and logs",
    )
    p.add_argument(
        "--model",
        required=True,
        help="HF model name or path (e.g. Qwen/Qwen2.5-Coder-14B-Instruct-AWQ)",
    )
    p.add_argument(
        "--k", type=int, default=8, help="Number of SQL samples per question"
    )
    p.add_argument("--temperature", type=float, default=0.7)
    p.add_argument(
        "--threshold",
        type=float,
        default=0.50,
        help="Minimum consensus threshold to answer (else abstain)",
    )
    p.add_argument(
        "--ids",
        type=Path,
        help="Optional text/jsonl file with question ids to evaluate",
    )
    p.add_argument("--limit", type=int, help="Optional limit on number of questions")
    p.add_argument("--tp", type=int, default=1, help="Tensor parallel degree")
    p.add_argument(
        "--gpu-mem", type=float, default=0.9, help="vLLM GPU memory utilization"
    )
    p.add_argument(
        "--quant",
        default=None,
        help="Quantization method (awq, gptq, None). Default: None (auto-detect from model config)",
    )
    p.add_argument(
        "--context", type=int, default=32768, help="Max model context length"
    )
    p.add_argument(
        "--hide-raw", action="store_true", help="Hide raw tables once views are drafted"
    )
    p.add_argument(
        "--notes", action="store_true", help="Prefill short reasoning notes before SQL"
    )
    p.add_argument(
        "--canon-names",
        action="store_true",
        help="Normalize spelling variations across tables",
    )
    p.add_argument(
        "--views",
        choices=["llm", "none"],
        default="llm",
        help="Draft canonical sales views dynamically with LLM",
    )
    p.add_argument(
        "--view-think",
        type=int,
        default=4096,
        help="Thinking token budget for view drafting",
    )
    p.add_argument(
        "--views-from",
        type=Path,
        help="Optional directory to reuse views from (omit for full dynamic drafting)",
    )
    p.add_argument(
        "--repairs",
        type=int,
        default=3,
        help="Greedy error repair turns per failed SQL sample",
    )
    p.add_argument("--lora", type=Path, help="Optional LoRA adapter path")
    p.add_argument(
        "--lora-thinking", action="store_true", help="Apply LoRA to thinking samples"
    )
    p.add_argument(
        "--answer-unanswerable",
        action="store_true",
        help="Permit unanswerable when that is the voted group",
    )
    p.add_argument(
        "--debt-route",
        action="store_true",
        default=True,
        help="Route debt questions through debt macros",
    )
    p.add_argument(
        "--fewshot",
        type=Path,
        default=Path(__file__).parent.parent / "assets" / "fewshot_bank.jsonl",
        help="Fewshot bank file",
    )
    p.add_argument(
        "--fewshot-k", type=int, default=4, help="Number of fewshot examples per prompt"
    )
    p.add_argument(
        "--debt-views",
        action="store_true",
        default=True,
        help="Draft debt layer macros dynamically",
    )
    p.add_argument(
        "--save-prompts", action="store_true", help="Save user prompts in trace"
    )
    p.add_argument(
        "--shard", default="0/1", help="i/n shard for distributed multi-GPU processing"
    )
    p.add_argument(
        "--max-tokens", type=int, default=2048, help="Max new tokens for SQL generation"
    )
    p.add_argument(
        "--think-k",
        type=int,
        default=0,
        help="Extra thinking samples for low-agreement questions",
    )
    p.add_argument("--think-below", type=float, default=0.75)
    p.add_argument("--think-budget", type=int, default=12288)
    p.add_argument(
        "--deadline", type=float, default=0, help="Max time budget in seconds"
    )
    p.add_argument("--seed", type=int, default=42)
    p.add_argument(
        "--engine", type=json.loads, default={}, help="Extra vLLM kwargs as JSON"
    )
    return p.parse_args(argv)


def main(argv=None):
    a = parse_args(argv)
    t0 = time.time()
    qs, shops = load_questions(a)
    a.output.mkdir(parents=True, exist_ok=True)
    (a.output / "logs").mkdir(parents=True, exist_ok=True)
    write_submission(a.output / "submission.jsonl", qs, {})
    if not shops:
        (a.output / "trace.jsonl").write_text("", encoding="utf-8")
        print(
            f"Shard {a.shard} has 0 shops assigned; skipping engine initialization.",
            flush=True,
        )
        return
    print(
        f"Loaded {len(qs)} questions across {len(shops)} shops. Initializing pipeline...",
        flush=True,
    )

    # Ingest shops in parallel (up to 4 threads) while model engine initializes.
    # ThreadPoolExecutor is safe here because load_business is I/O-bound (file reads + DuckDB in-memory).
    def _load_one(b):
        db, meta = None, None
        try:
            db, meta = load_business(a.data, b, canon=a.canon_names)
            sandbox_db(db, b, meta=meta)
            return db, meta
        except Exception as e:
            cleanup_db(db, meta)
            print(f"[load error] {b}: {e}. Questions for this shop will abstain.", flush=True)

    def load_all():
        workers = max(1, min(len(shops), 4))
        with ThreadPoolExecutor(max_workers=workers) as ex:
            futures = {b: ex.submit(_load_one, b) for b in shops}
            return {b: result for b in shops if (result := futures[b].result()) is not None}

    future = run_in_background(load_all)
    eng = Engine(
        a.model,
        tp=a.tp,
        gpu_mem=a.gpu_mem,
        context=a.context,
        seed=a.seed,
        quant=a.quant,
        lora=a.lora,
        engine_kwargs=a.engine,
    )
    loaded = future.result()
    print(
        f"Loaded {len(loaded)}/{len(shops)} shops into DuckDB. Starting pipeline inference...",
        flush=True,
    )

    pipe = Pipeline(a, eng)
    results, n_repair = pipe.run(qs, shops, loaded, t0)
    write_submission(a.output / "submission.jsonl", qs, results)
    print(
        f"Done in {time.time() - t0:.1f}s. Total repairs: {n_repair}. Output written to {a.output / 'submission.jsonl'}",
        flush=True,
    )


if __name__ == "__main__":
    main()
