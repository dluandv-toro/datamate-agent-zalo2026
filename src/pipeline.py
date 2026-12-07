"""The inference pipeline, stage by stage.

    questions -> shops (loaded into DuckDB while the model starts)
              -> per shop, once: canonical sales views (views.py) and a debt layer (debts.py),
                 drafted dynamically by the model and tested on the data
              -> per question: K SQL samples over two system prompts, executed in DuckDB sandbox,
                 failed ones repaired. Thinking samples for low-agreement and debt questions.
                 Majority vote, disciplined answer or selective abstain (voting.py)
"""
import json
import re
import time
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass, field
from pathlib import Path

from . import debts, fewshot, views
from .hints import DEBT_WORDS, INSTALLMENT_CUE, data_span, outside, question_hints
from .ingest import cleanup_db, entity_hits, load_business, norm, profile, sandbox_db, schema_text
from .prompts import NOTES, SYSTEM, SYSTEM_ALT, chat, repair_hint
from .sqlexec import execute, parse
from .submission import write_submission
from .voting import debt_pool, effective_threshold, final_answer, top_votes, vote


def load_questions(a):
    qs = [json.loads(l) for l in (a.data / "questions.jsonl").read_text(encoding="utf-8-sig").splitlines() if l.strip()]
    if a.ids:
        keep = set(re.findall(r"q_[0-9a-f]+", a.ids.read_text()))
        qs = [q for q in qs if q["id"] in keep]
    qs = qs[:a.limit] if a.limit else qs
    i, n = map(int, a.shard.split("/"))
    load = Counter(q["business_id"] for q in qs)
    bins = [[] for _ in range(n)]
    for b in sorted(load, key=lambda b: (-load[b], b)):
        min(bins, key=lambda x: sum(load[y] for y in x)).append(b)
    shops = sorted(bins[i])
    return [q for q in qs if q["business_id"] in shops], shops


def _extract_thinking(ts):
    """Extract raw reasoning text before </think> from samples that used thinking mode."""
    out = []
    for t in ts:
        if "<think>" in t:
            body = t.split("</think>")[0] if "</think>" in t else t
            thought = body.split("<think>", 1)[-1].strip()
            if thought:
                out.append(thought)
        elif "</think>" in t:
            thought = t.split("</think>", 1)[0].strip()
            if thought:
                out.append(thought)
    return out if out else None


@dataclass
class Shop:
    name: str
    db: object
    meta: dict
    shown: dict
    view: str = ""
    debt: str = ""
    ctx: str = ""
    vinfo: dict = field(default_factory=dict)


class Pipeline:
    def __init__(self, a, engine=None):
        self.a, self.engine = a, engine
        self.rulebook = (a.data / "rulebook.md").read_text(encoding="utf-8-sig")
        self.bank = fewshot.Bank(a.fewshot) if a.fewshot and a.fewshot.exists() else None
        if a.k < 2 or a.k % 2 != 0:
            raise ValueError(f"k must be an even positive integer (e.g. 2, 4, 8, 16) to split equally across dual system prompts, got {a.k}")
        self.half = a.k // 2
        base_prompts = (SYSTEM, SYSTEM) if self.bank else (SYSTEM, SYSTEM_ALT)
        self.systems = [s + "\n\nRULEBOOK:\n" + self.rulebook for s in base_prompts]
        self.alt_system = SYSTEM_ALT + "\n\nRULEBOOK:\n" + self.rulebook
        self.vfixed, self.dfixed = {}, {}
        self.vtexts, self.vchecked, self.dchecked = {}, {}, {}
        (a.output / "logs").mkdir(parents=True, exist_ok=True)

    def load_shops(self, shops):
        loaded = {}
        for b in shops:
            db, meta = None, None
            try:
                db, meta = load_business(self.a.data, b, canon=self.a.canon_names)
                sandbox_db(db, b, meta=meta)
                loaded[b] = db, meta
            except Exception as e:
                cleanup_db(db, meta)
                print(f"[load error] {b}: {e}", flush=True)
        return loaded

    def reuse_layers(self, loaded):
        a = self.a
        if a.views_from:
            for b in loaded:
                vf = (a.views_from / "logs" / f"_views_{b}.json") if (a.views_from / "logs" / f"_views_{b}.json").exists() else (a.views_from / f"_views_{b}.json")
                if vf.exists():
                    self.vfixed[b] = json.loads(vf.read_text(encoding="utf-8"))
                df = (a.views_from / "logs" / f"_debt_{b}.json") if (a.views_from / "logs" / f"_debt_{b}.json").exists() else (a.views_from / f"_debt_{b}.json")
                if df.exists():
                    self.dfixed[b] = json.loads(df.read_text(encoding="utf-8"))
            if self.vfixed:
                print(f"Reusing views for {len(self.vfixed)} shops from {a.views_from}", flush=True)

    def draft_views(self, loaded, t0):
        a, eng = self.a, self.engine
        drafted = [b for b in loaded if b not in self.vfixed]
        if a.views != "llm" or not drafted or eng is None:
            return

        def view_round(shops, seed, retry_notes=None):
            vchats = [[{"role": "system", "content": views.VIEW_SYSTEM + "\n\nRULEBOOK:\n" + self.rulebook},
                       {"role": "user", "content": "README:\n" + loaded[b][1]["readme"] + "\n\nSCHEMA:\n" + schema_text(loaded[b][1])
                        + (f"\n\nPREVIOUS ATTEMPT ERRORS (fix these in DuckDB SQL):\n{retry_notes[b]}" if retry_notes and retry_notes.get(b) else "")}]
                      for b in shops]
            sp_kw = {"presence_penalty": 0.8} if a.view_think else {}
            vsp = eng.params(n=a.k, temperature=0.6 if a.view_think else a.temperature, top_p=0.95, top_k=20,
                             max_tokens=a.view_think + 2048, seed=seed, **sp_kw)
            vouts = eng.chat(vchats, vsp, thinking=bool(a.view_think))
            texts = {b: [x.text for x in o.outputs] for b, o in zip(shops, vouts)}
            vchat_of = dict(zip(shops, vchats))
            if a.view_think > 0:
                unclosed = [(b, j) for b in shops for j in range(len(texts[b])) if "</think>" not in texts[b][j]]
                if unclosed:
                    fchats = [
                        vchat_of[b]
                        + [
                            {
                                "role": "assistant",
                                "content": texts[b][j].replace("<think>", "").replace("</think>", "").strip()[-4000:]
                                or "(analysis truncated)",
                            },
                            {
                                "role": "user",
                                "content": "Your analysis hit the token limit. Now output ONLY the final DuckDB SELECT query in one ```sql``` block based on your analysis above.",
                            },
                        ]
                        for b, j in unclosed
                    ]
                    fouts = eng.chat(
                        fchats,
                        eng.params(n=1, temperature=0.0, max_tokens=2048, seed=seed),
                        thinking=False,
                    )
                    for (b, j), fo in zip(unclosed, fouts):
                        thought = texts[b][j].removeprefix("<think>").lstrip("\n")
                        texts[b][j] = "<think>\n" + thought + "\n</think>\n" + fo.outputs[0].text
            checked = {b: views.check(loaded[b][0], ts) for b, ts in texts.items()}
            convo = {
                (b, j): vchat_of[b] + [{"role": "assistant", "content": (texts[b][j].split("</think>")[-1].strip() if "</think>" in texts[b][j] else (texts[b][j].strip() if not a.view_think and "<think>" not in texts[b][j] else "```sql\n-- truncated\n```"))}]
                for b in shops for j in range(len(texts[b]))
            }
            n_fix = 0
            for _ in range(3):
                fail = [(b, j) for b, c in checked.items() for j, (fp, _) in enumerate(c) if fp is None]
                if not fail:
                    break
                n_fix += len(fail)
                rch = [convo[b, j] + [{"role": "user", "content": f"ERROR: {checked[b][j][1]}\nFix the SELECT. Answer with the SQL only, in one ```sql``` block."}] for b, j in fail]
                routs = eng.chat(rch, eng.params(n=1, temperature=0, max_tokens=2048))
                for (b, j), c, o in zip(fail, rch, routs):
                    texts[b][j] += "\n#REPAIR\n" + o.outputs[0].text
                    convo[b, j] = c + [{"role": "assistant", "content": o.outputs[0].text}]
                    checked[b][j] = views.check(loaded[b][0], [o.outputs[0].text])[0]
            print(f"View drafts completed in {time.time() - t0:.0f}s ({n_fix} auto-repairs)", flush=True)
            return texts, checked

        self.vtexts, self.vchecked = view_round(drafted, a.seed)
        if weak := [b for b in drafted if 2 * top_votes(self.vchecked[b]) < a.k]:
            retry_notes = {}
            for b in weak:
                uniq_errs = list(dict.fromkeys(e.splitlines()[0][:200] for fp, e in self.vchecked[b] if fp is None and e))[:3]
                if uniq_errs:
                    retry_notes[b] = "\n".join(f"- {e}" for e in uniq_errs)
            t2, c2 = view_round(weak, a.seed + 1, retry_notes=retry_notes)
            for b in weak:
                self.vtexts[b] += t2[b]
                self.vchecked[b] += c2[b]

    def draft_debts(self, loaded, t0):
        a, eng = self.a, self.engine
        ddraft = [b for b in loaded if b not in self.dfixed]
        if not a.debt_views or not ddraft or eng is None:
            return
        dround = lambda shops, seed: debts.draft(lambda cs, sp, th, **kw: eng.chat(cs, sp, thinking=th, **kw), eng.SamplingParams,
                                                 {b: loaded[b] for b in shops}, self.rulebook, schema_text, k=a.k, think=a.view_think, temperature=0.6, repairs=3, seed=seed)
        print(f"Drafting debts for {len(ddraft)} shops: {', '.join(ddraft)}", flush=True)
        self.dchecked = {b: r[1] for b, r in dround(ddraft, a.seed).items()}
        if weak := [b for b in ddraft if 2 * top_votes(self.dchecked[b]) < a.k]:
            print(f"Retrying debt drafts for {len(weak)} weak shops: {', '.join(weak)}", flush=True)
            for b, r in dround(weak, a.seed + 1).items():
                self.dchecked[b] += r[1]
        print(f"Debt drafts completed in {time.time() - t0:.0f}s", flush=True)

    def setup_shop(self, b, db, meta):
        a, vfixed, vtexts, vchecked = self.a, self.vfixed, self.vtexts, self.vchecked
        view, vinfo = "", {}
        strict_sql, strict_fps = None, set()
        if a.output:
            (a.output / "logs").mkdir(parents=True, exist_ok=True)
        if b in vfixed:
            sql, nv, verr = vfixed[b]["sql"], vfixed[b]["agree"], vfixed[b]["errors"]
            vtexts[b] = vfixed[b]["drafts"]
            if sql:
                views.build(db, sql)
        elif b in vtexts:
            strict_sql, strict_nv = views.pick(db, vchecked[b])
            strict_fps = {fp for fp, _ in vchecked[b] if fp is not None}
            sql, nv = strict_sql, strict_nv
            verr = [e for fp, e in vchecked[b] if fp is None]
            uncontested_strict = bool(strict_sql and len(strict_fps) == 1)
            if not sql or (nv * 4 < a.k and not uncontested_strict):
                soft, sn = views.pick_soft(db, vtexts[b])
                if sn > nv:
                    sql, nv = soft, sn
                elif sql:
                    views.build(db, sql)
            if sql and len(bad := views.mixed_price_items(db, "v_sales")) >= 2:
                fixed = views.qty_by_price(sql)
                try:
                    views._timed_run(db, lambda: views.build(db, fixed), timeout=60, cleanup_prefix="v_")
                    left = views.mixed_price_items(db, "v_sales")
                    if len(left) < len(bad):
                        sql = fixed
                    else:
                        views._timed_run(db, lambda: views.build(db, sql), timeout=60, cleanup_prefix="v_")
                    print(f"[views] {b}: price per qty differs on {len(bad)} items -> fixed={sql == fixed}", flush=True)
                except Exception as e:
                    views._timed_run(db, lambda: views.build(db, sql), timeout=60, cleanup_prefix="v_")
                    print(f"[views] {b}: qty_by_price failed ({str(e)[:200]}); keeping original view", flush=True)
        if b in vtexts:
            nk = len(vtexts[b]) or (vfixed[b].get("k") if b in vfixed else 0) or a.k
            if sql and (nv * 4 >= a.k or (strict_sql and len(strict_fps) == 1)):
                view = views.describe(db, sql, nv, nk)
                meta["tables"] += [profile(db, v, "canonical view") for v in ("v_sales", "v_orders")]
            vinfo = {"agree": nv, "k": nk, "used": bool(view), "sql": sql, "errors": verr, "drafts": vtexts[b]}
            print(f"[views] {b}: {nv}/{nk} agree, used={bool(view)}, {len(verr)} failed drafts", flush=True)
        debt = ""
        if a.debt_views:
            dfixed, dchecked = self.dfixed, self.dchecked
            sqls, dn = (dfixed[b]["sqls"], dfixed[b]["agree"]) if b in dfixed else debts.pick(dchecked[b])
            dfps = dfixed[b].get("checked", []) if b in dfixed else [str(fp) for fp, _ in dchecked.get(b, [])]
            dk = dfixed[b].get("k", a.k) if b in dfixed else len(dchecked[b])
            if sqls and (dfixed[b]["used"] if b in dfixed else debts.accept(dfps, dn, dk or a.k)):
                try:
                    debts._timed_run(db, lambda: debts.build(db, sqls), timeout=60, cleanup_prefix="v_debt_")
                    debt = debts.describe(dn, dk)
                except Exception as e:
                    print(f"[debts] {b}: rejected: {str(e)[:200]}", flush=True)
            if a.output:
                (a.output / f"_debt_{b}.json").write_text(json.dumps({"agree": dn, "k": dk, "used": bool(debt), "sqls": sqls, "checked": dfps,
                                                                     "errors": [e for fp, e in dchecked.get(b, []) if fp is None]}, ensure_ascii=False, indent=1), encoding="utf-8")
            print(f"[debts] {b}: {dn}/{dk} agree, used={bool(debt)}", flush=True)
        if a.output:
            (a.output / f"_views_{b}.json").write_text(json.dumps(vinfo, ensure_ascii=False, indent=1), encoding="utf-8")
        shown, raw_note = meta, ""
        if a.hide_raw and view:
            shown, raw_note = views.hide_raw(db, meta, sql)
            view = view.split("\nBuilt from the raw tables")[0]
        ctx = "README:\n" + meta["readme"] + "\n\nSCHEMA:\n" + schema_text(shown) + raw_note + ("\n\nCANONICAL VIEWS:\n" + view if view else "") + ("\n\n" + debt if debt else "")
        return Shop(b, db, meta, shown, view, debt, ctx, vinfo)

    def build_chats(self, shop, todo):
        a, bank = self.a, self.bank
        shown_names = {t["name"] for t in shop.shown.get("tables", [])}
        hidden_raw = [t for t in shop.meta.get("tables", []) if t["name"] not in shown_names and not t["name"].startswith("v_")]
        hits_meta = dict(shop.shown, tables=shop.shown.get("tables", []) + hidden_raw)
        for q in todo:
            q["_hits"] = entity_hits(shop.db, hits_meta, q["question"])
            q["_periods"] = question_hints(q["question"], q["as_of_date"], shop.db, shop.meta)
            q["_oor"] = outside(q["_periods"], data_span(shop.meta))
        return [[chat(s if (shop.view or j == 0) else self.alt_system, shop.ctx, q, fewshot.block(bank.retrieve(q["question"], shop.name, a.fewshot_k, debt=bool(shop.debt))) if bank and shop.view and j == 1 else "")
                 for j, s in enumerate(self.systems)] for q in todo]

    def _repair(self, shop, todo, chats, texts, preds, errs, pairs, prompt_of):
        a, eng = self.a, self.engine
        conv = {(i, j): chats[i][prompt_of(j)] + [{"role": "assistant", "content": texts[i][j].split("</think>")[-1].strip()}]
                for i, j in pairs}
        turns = 0
        for _ in range(a.repairs):
            pairs = [(i, j) for i, j in pairs if preds[i][j] is None]
            if not pairs:
                break
            for i, j in pairs:
                e = errs[i][j].split(" | ")[-1]
                conv[i, j].append({"role": "user", "content": f"ERROR: {e}\n{repair_hint(e)}Fix the query. Answer again in the same format."})
            routs = eng.chat([conv[ij] for ij in pairs], eng.params(n=1, temperature=0, max_tokens=a.max_tokens), lora=True)
            for (i, j), o in zip(pairs, routs):
                out = o.outputs[0].text
                texts[i][j] += "\n#REPAIR\n" + out
                conv[i, j].append({"role": "assistant", "content": out})
                try:
                    preds[i][j] = execute(shop.db, out, todo[i]["question"])
                except Exception as e:
                    errs[i][j] += " | " + str(e)[:400]
            turns += len(pairs)
        return turns

    def sample(self, shop, todo, chats, is_behind):
        a, eng, half, systems, bank = self.a, self.engine, self.half, self.systems, self.bank
        PROMPT_OVERHEAD = 64   # chat-template framing tokens (BOS, role tags, etc.)
        budget = a.context - a.max_tokens - PROMPT_OVERHEAD
        fits = [max(eng.n_tokens(c) for c in cs) <= budget for cs in chats]
        sp = eng.params(n=half, temperature=a.temperature, top_p=0.95, max_tokens=a.max_tokens, seed=a.seed)
        batch = [c for cs, f in zip(chats, fits) if f for c in cs]
        if a.notes:
            batch = [c + [{"role": "assistant", "content": NOTES}] for c in batch]
        outs = eng.chat(batch, sp, lora=True, prefill=a.notes)
        it = iter(outs)
        texts = [[(NOTES if a.notes else "") + o.text for _ in systems for o in next(it).outputs] if f else [] for f in fits]

        preds = [[None] * len(t) for t in texts]
        errs, repair = [[None] * len(t) for t in texts], []
        for i, ts in enumerate(texts):
            for j, t in enumerate(ts):
                try:
                    preds[i][j] = execute(shop.db, t, todo[i]["question"])
                except Exception as e:
                    errs[i][j] = str(e)[:400]
                    repair.append((i, j))

        notype = [(i, j) for i, j in repair if errs[i][j].startswith("missing or invalid TYPE") and parse(texts[i][j])[1]]
        if notype:
            tchats = [chats[i][j // half] + [{"role": "assistant", "content": texts[i][j].rstrip() + "\nTYPE:"}] for i, j in notype]
            touts = eng.chat(tchats, eng.params(n=1, temperature=0, max_tokens=4), lora=True, prefill=True)
            for (i, j), o in zip(notype, touts):
                texts[i][j] = texts[i][j].rstrip() + "\nTYPE:" + o.outputs[0].text
                try:
                    preds[i][j], errs[i][j] = execute(shop.db, texts[i][j], todo[i]["question"]), None
                    repair.remove((i, j))
                except Exception as e:
                    errs[i][j] = str(e)[:400]

        n0 = a.think_k // 2 if (a.think_k >= 2 and len(systems) >= 2) else 0
        prompt_idx = lambda j: j // half if j < 2 * half else (0 if (j - 2 * half) < n0 else (1 if len(systems) >= 2 else 0))
        n_repair = self._repair(shop, todo, chats, texts, preds, errs, repair, lambda j: j // half)
        behind = is_behind()
        debt_q = [
            bool(shop.debt)
            and a.debt_route
            and bool(DEBT_WORDS.search(q_norm))
            and not INSTALLMENT_CUE.search(q_norm)
            for q_norm in (norm(q["question"]) for q in todo)
        ]
        if a.think_k and not behind:
            hard = [i for i, ps in enumerate(preds) if texts[i] and (debt_q[i] or vote(ps, len(ps), todo[i]["question"])[1] < a.think_below)]
            if hard:
                if n0 > 0:
                    n1 = a.think_k - n0
                    houts0 = eng.chat(
                        [chats[i][0] for i in hard],
                        eng.params(n=n0, temperature=0.6, top_p=0.95, top_k=20, max_tokens=a.think_budget + a.max_tokens, seed=a.seed, presence_penalty=0.6),
                        thinking=True, lora=a.lora_thinking,
                    )
                    houts1 = eng.chat(
                        [chats[i][1] for i in hard],
                        eng.params(n=n1, temperature=0.6, top_p=0.95, top_k=20, max_tokens=a.think_budget + a.max_tokens, seed=a.seed + 1, presence_penalty=0.6),
                        thinking=True, lora=a.lora_thinking,
                    )
                    pair_outs = [(i, [x.text for x in o0.outputs] + [x.text for x in o1.outputs]) for i, o0, o1 in zip(hard, houts0, houts1)]
                else:
                    houts = eng.chat(
                        [chats[i][-1] for i in hard],
                        eng.params(n=a.think_k, temperature=0.6, top_p=0.95, top_k=20, max_tokens=a.think_budget + a.max_tokens, seed=a.seed, presence_penalty=0.6),
                        thinking=True, lora=a.lora_thinking,
                    )
                    pair_outs = [(i, [x.text for x in o.outputs]) for i, o in zip(hard, houts)]
                added = []
                for i, ts_new in pair_outs:
                    for t in ts_new:
                        if ("</think>" in t or getattr(eng, "supports_thinking", False)) and "<think>" not in t:
                            t = "<think>\n" + t
                        j = len(texts[i])
                        texts[i].append(t)
                        added.append((i, j))
                if unclosed := [(i, j) for i, j in added if "</think>" not in texts[i][j]]:
                    fchats = [
                        chats[i][prompt_idx(j)]
                        + [
                            {"role": "assistant", "content": texts[i][j].replace("<think>", "").replace("</think>", "").strip()[-4000:] or "(analysis truncated)"},
                            {"role": "user", "content": "Your analysis hit the token limit. Now output TYPE: and ONE DuckDB ```sql``` query based on your analysis above."},
                        ]
                        for i, j in unclosed
                    ]
                    fouts = eng.chat(fchats, eng.params(n=1, temperature=0.0, max_tokens=a.max_tokens, seed=a.seed), thinking=False, lora=a.lora_thinking)
                    for (i, j), fo in zip(unclosed, fouts):
                        thought = texts[i][j].removeprefix("<think>").lstrip("\n")
                        texts[i][j] = "<think>\n" + thought + "\n</think>\n" + fo.outputs[0].text
                for i, j in added:
                    try:
                        preds[i].append(execute(shop.db, texts[i][j], todo[i]["question"]))
                        errs[i].append(None)
                    except Exception as e:
                        preds[i].append(None)
                        errs[i].append(str(e)[:400])
                n_repair += self._repair(shop, todo, chats, texts, preds, errs,
                                         [(i, j) for i in hard for j in range(2 * half, len(texts[i])) if preds[i][j] is None and "</think>" in texts[i][j]], prompt_idx)
        pools = [debt_pool(ts, 2 * half, dq) if a.debt_route else list(range(len(ts))) for ts, dq in zip(texts, debt_q)]
        return texts, preds, errs, pools, len(repair), n_repair, behind

    def decide(self, todo, preds, pools):
        out = []
        for q, ps, pool in zip(todo, preds, pools):
            voters = [ps[j] for j in pool]
            ans, conf = vote(voters, len(voters), q["question"])
            eff_threshold = effective_threshold(ans, voters, self.a.threshold)
            out.append((final_answer(ans, conf, eff_threshold, q["_oor"], self.a.answer_unanswerable), ans, conf))
        return out

    def run(self, qs, shops, loaded, t0):
        a = self.a
        by_shop = defaultdict(list)
        for q in qs:
            by_shop[q["business_id"]].append(q)
        self.reuse_layers(loaded)
        self.draft_views(loaded, t0)
        self.draft_debts(loaded, t0)
        results, n_repair = {}, 0
        (a.output / "logs").mkdir(parents=True, exist_ok=True)
        tr = (a.output / "trace.jsonl").open("w", encoding="utf-8")
        for b, (db, meta) in loaded.items():
            tb = time.time()
            shop = self.setup_shop(b, db, meta)
            todo = by_shop[b]
            chats = self.build_chats(shop, todo)
            tg = time.time()
            is_behind = lambda: a.deadline and time.time() - t0 > a.deadline * (len(results) + len(todo)) / max(1, len(qs))
            texts, preds, errs, pools, n_first, n_rep, behind = self.sample(shop, todo, chats, is_behind)
            n_repair += n_rep
            per_q = (time.time() - tb) / max(1, len(todo))
            for q, (r, ans, conf), ts, ps, es, cs in zip(todo, self.decide(todo, preds, pools), texts, preds, errs, chats):
                outputs = [pr for pr in ps if pr is not None]
                if meta.get("fallback_views") and not outputs and any(es):
                    r = {"type": "abstain"}
                results[q["id"]] = r
                thoughts = _extract_thinking(ts)
                codes = [sql for t in ts if (sql := parse(t)[1])]
                rec = {
                    "id": q["id"],
                    "business_id": b,
                    "question": q["question"],
                    "answer": r,
                    "final": r,
                    "vote": ans,
                    "conf": conf,
                    "elapsed_ms": max(0, int(round(per_q * 1000))),
                    "elapsed_seconds": round(per_q, 2),
                    "thinking": thoughts,
                    "code": codes or None,
                    "output": outputs or None,
                    "samples": [{"text": t, "pred": pr, "error": e} for t, pr, e in zip(ts, ps, es)],
                }
                if a.save_prompts:
                    rec["prompt_user"] = cs[0][1]["content"]
                tr.write(json.dumps(rec, ensure_ascii=False, default=str) + "\n")
                (a.output / "logs" / f"{q['id']}.json").write_text(json.dumps(rec, ensure_ascii=False, default=str, indent=1), encoding="utf-8")
            tr.flush()
            write_submission(a.output / "submission.jsonl", qs, results)
            cleanup_db(db, meta)
            print(f"[{b}] {len(todo)} q, {sum(r['type'] != 'abstain' for r in (results[q['id']] for q in todo))} answered, "
                  f"{n_first} repairs, gen {time.time() - tg:.0f}s, total {time.time() - tb:.0f}s{', behind pace' if behind else ''}", flush=True)
        tr.close()
        return results, n_repair


def run_in_background(fn, *args):
    return ThreadPoolExecutor(1).submit(fn, *args)
