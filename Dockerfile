FROM vllm/vllm-openai:v0.33.0

ENTRYPOINT []

ENV HF_HUB_OFFLINE=1 \
    TRANSFORMERS_OFFLINE=1 \
    PIP_NO_CACHE_DIR=1 \
    NCCL_P2P_DISABLE=1 \
    VLLM_NO_USAGE_STATS=1 \
    VLLM_WORKER_MULTIPROC_METHOD=spawn \
    VLLM_USE_FLASHINFER_SAMPLER=0 \
    TOKENIZERS_PARALLELISM=false \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONHASHSEED=0 \
    PYTHONPATH=/code

WORKDIR /code

COPY requirements.txt /code/requirements.txt
RUN pip install --no-cache-dir -r /code/requirements.txt \
    && python3 -c "import importlib.metadata as m, duckdb, pandas, openpyxl, python_calamine, tabulate; tv=tuple(int(x) for x in m.version('transformers').split('.')[:2]); assert m.version('vllm')=='0.33.0'; assert (5, 16) <= tv < (5, 21), m.version('transformers'); assert duckdb.__version__=='2.0.0'; assert pandas.__version__=='2.2.3'"

# Copy model weights first so code changes reuse cached weight layers
COPY models/ /code/models/
COPY training_code/ /code/training_code/
COPY assets/ /code/assets/
COPY pyproject.toml LICENSE README.md predict.sh model_manifest.json /code/
COPY src/ /code/src/

RUN chmod +x /code/predict.sh

CMD ["bash", "/code/predict.sh"]
