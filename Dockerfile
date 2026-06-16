# Keryx miner image — keryx-miner v0.3.2-OPoI + TinyLlama baked, ENV-driven.
# keryx-miner pakai OpenCL buat enumerasi GPU NVIDIA → butuh ocl-icd + nvidia.icd
# (libnvidia-opencl.so.1 di-inject runtime sama RunPod nvidia-runtime). CUDA 12.8 base.
FROM nvidia/cuda:12.8.1-runtime-ubuntu22.04

LABEL org.opencontainers.image.description="Keryx miner (keryx-miner v0.3.2-OPoI + TinyLlama baked, ENV: WALLET/NODE_IP/NODE_PORT/PUBLIC_KEY)"
LABEL org.opencontainers.image.source="https://github.com/Keryx-Labs/keryx-miner"

# OpenCL ICD (GPU detect) + ssh (manage) + tools
RUN apt-get update && apt-get install -y --no-install-recommends \
        ocl-icd-libopencl1 ca-certificates wget unzip openssh-server \
    && mkdir -p /etc/OpenCL/vendors \
    && echo "libnvidia-opencl.so.1" > /etc/OpenCL/vendors/nvidia.icd \
    && rm -rf /var/lib/apt/lists/*

# keryx-miner v0.3.2-OPoI (GPU PoW kHeavyHash + OPoI inference)
ADD https://github.com/Keryx-Labs/keryx-miner/releases/download/v0.3.2-OPoI/keryx-miner-v0.3.2-OPoI-linux-gnu-amd64.zip /tmp/km.zip
RUN unzip /tmp/km.zip -d /opt && chmod +x /opt/keryx-miner && rm /tmp/km.zip

# Bake TinyLlama (--light tier) di /root/models + .ok marker → keryx-miner SKIP download.
# Dari HuggingFace CDN (cepat). Kalau keryx tolak (CID-check), ganti model.safetensors ke keryx-labs IPFS:
#   https://keryx-labs.com/ipfs/QmdqcmS8aMngiZWYYdeZEaW22N6XRTd9zK5ZCJG1MPmrQ3
RUN mkdir -p /root/models/TinyLlama-1.1B && cd /root/models/TinyLlama-1.1B \
    && wget -q https://huggingface.co/TinyLlama/TinyLlama-1.1B-Chat-v1.0/resolve/main/config.json    -O config.json \
    && wget -q https://huggingface.co/TinyLlama/TinyLlama-1.1B-Chat-v1.0/resolve/main/tokenizer.json -O tokenizer.json \
    && wget -q https://huggingface.co/TinyLlama/TinyLlama-1.1B-Chat-v1.0/resolve/main/model.safetensors -O model.safetensors \
    && touch .ok

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh
WORKDIR /root
ENTRYPOINT ["/entrypoint.sh"]
