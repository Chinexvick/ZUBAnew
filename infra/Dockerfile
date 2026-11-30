# GPU image for data prep, training, evaluation and serving.
FROM pytorch/pytorch:2.6.0-cuda12.4-cudnn9-devel
ENV DEBIAN_FRONTEND=noninteractive PIP_NO_CACHE_DIR=1 HF_HUB_ENABLE_HF_TRANSFER=1
RUN apt-get update && apt-get install -y --no-install-recommends ffmpeg sox libsndfile1 git && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt && pip install hf_transfer && \
    MAX_JOBS=8 pip install flash-attn --no-build-isolation || echo "flash-attn not built; training falls back to sdpa"
COPY . .
CMD ["bash"]
