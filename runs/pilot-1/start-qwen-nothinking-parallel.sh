#!/bin/bash
set -euo pipefail
cd /root/work/pilots/plc-factory-bench-pilot1
mkdir -p runs/pilot-1
export PATH=/root/work/pilots/pilot1-venv/bin:$PATH
export CUDA_VISIBLE_DEVICES=1
export CUDA_HOME=/root/work/pilots/pilot1-venv/lib/python3.11/site-packages/nvidia/cu13
export PATH=$CUDA_HOME/bin:$PATH
export HF_HOME=/mnt/nvme/youna-pilot1-hf
mkdir -p "$HF_HOME"
nohup vllm serve Qwen/Qwen3.8-27B --revision 37561816e66b5b9153b1b64c10968c18c1e6f4a0 --tensor-parallel-size 1 --max-model-len 65536 --max-num-seqs 5 --port 8001 --default-chat-template-kwargs '{"enable_thinking":false}' > /root/work/pilots/vllm_qwen_nothinking_parallel.log 2>&1 < /dev/null &
echo $! > /root/work/pilots/vllm_qwen_nothinking.pid
