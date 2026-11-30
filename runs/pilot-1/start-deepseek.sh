#!/bin/bash
set -euo pipefail
cd /root/work/pilots/plc-factory-bench-pilot1
export PATH=/root/work/pilots/pilot1-venv/bin:$PATH
export CUDA_HOME=/root/work/pilots/pilot1-venv/lib/python3.11/site-packages/nvidia/cu13
export PATH=$CUDA_HOME/bin:$PATH
export CUDA_VISIBLE_DEVICES=0,1
export HF_HOME=/mnt/nvme/youna-pilot1-hf
export VLLM_ENGINE_READY_TIMEOUT_S=3600
nohup vllm serve deepseek-ai/DeepSeek-V4.1-Flash \
 --revision 314113f8a7dadb388215396ba5fbee2c610a04d6 \
 --tokenizer-mode deepseek_v41 --reasoning-parser deepseek_v41 \
 --tensor-parallel-size 2 --max-model-len 65536 --max-num-seqs 1 \
 --max-num-batched-tokens 2048 --enforce-eager \
 --engram-config '{"cpu_offload":true}' --cpu-offload-gb 64 \
 --kv-cache-dtype fp8 --port 8000 \
 > /root/work/pilots/vllm_deepseek.log 2>&1 < /dev/null &
echo $! > /root/work/pilots/vllm_deepseek.pid
