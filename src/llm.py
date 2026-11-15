"""vLLM engine wrapper providing unified interface for chat completion, sampling, and prompt token measurement."""
import os


class Engine:
    def __init__(self, model, *, tp=1, gpu_mem=0.9, context=32768, seed=0, quant=None, lora=None, enforce_eager=False, engine_kwargs=None):
        # Guarantee spawn method for CUDA multiprocessing safety
        os.environ.setdefault("VLLM_WORKER_MULTIPROC_METHOD", "spawn")
        os.environ.setdefault("VLLM_USE_FLASHINFER_SAMPLER", "0")

        from vllm import LLM, SamplingParams
        from vllm.lora.request import LoRARequest

        self.SamplingParams = SamplingParams
        kwargs = dict(engine_kwargs or {})
        if enforce_eager and "enforce_eager" not in kwargs:
            kwargs["enforce_eager"] = True
        kwargs.setdefault("language_model_only", True)
        use_quant = quant if (quant and str(quant).lower() != "none") else None
        use_lora = lora if (lora and os.path.exists(str(lora))) else None

        self.llm = LLM(
            model=model,
            tensor_parallel_size=tp,
            gpu_memory_utilization=gpu_mem,
            max_model_len=context,
            enable_prefix_caching=True,
            disable_log_stats=False,
            seed=seed,
            trust_remote_code=True,
            **({"quantization": use_quant} if use_quant else {}),
            **({"enable_lora": True, "max_lora_rank": 64, "max_loras": 1} if use_lora else {}),
            **kwargs
        )
        self.lora = LoRARequest("sql", 1, str(use_lora)) if use_lora else None
        self.tokenizer = self.llm.get_tokenizer()
        tmpl = str(getattr(self.tokenizer, "chat_template", ""))
        self.supports_thinking = "enable_thinking" in tmpl or "<think>" in tmpl

    def params(self, **kw):
        return self.SamplingParams(**kw)

    def chat(self, chats, params, *, thinking=False, lora=False, prefill=False):
        """Batched chat completion."""
        kw = {"use_tqdm": False}
        if self.supports_thinking or thinking:
            kw["chat_template_kwargs"] = {"enable_thinking": bool(thinking)}
        if lora and self.lora:
            kw["lora_request"] = self.lora
        if prefill:
            kw.update(add_generation_prompt=False, continue_final_message=True)
        return self.llm.chat(chats, params, **kw)

    def n_tokens(self, chat):
        return len(self.tokenizer.apply_chat_template(chat, tokenize=True, add_generation_prompt=True, return_dict=False))
