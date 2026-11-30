#!/bin/bash
set -euo pipefail
cd /root/work/pilots/plc-factory-bench-pilot1
mkdir -p runs/pilot-1
export PATH=/root/work/pilots/pilot1-venv/bin:$PATH
export CUDA_VISIBLE_DEVICES=0
export CUDA_HOME=/root/work/pilots/pilot1-venv/lib/python3.11/site-packages/nvidia/cu13
export PATH=$CUDA_HOME/bin:$PATH
export HF_HOME=/mnt/nvme/youna-pilot1-hf
mkdir -p "$HF_HOME"
python3 -m pip freeze > runs/pilot-1/pod-packages.txt
nvidia-smi --query-gpu=index,name,memory.total,driver_version --format=csv > runs/pilot-1/gpu.csv
nohup vllm serve Qwen/Qwen3.8-27B --revision 37561816e66b5b9153b1b64c10968c18c1e6f4a0 --tensor-parallel-size 1 --max-model-len 65536 --max-num-seqs 1 --port 8000 > /root/work/pilots/vllm_qwen.log 2>&1 < /dev/null &
echo $! > /root/work/pilots/vllm_qwen.pid
