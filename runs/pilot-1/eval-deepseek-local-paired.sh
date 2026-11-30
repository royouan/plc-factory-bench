#!/bin/bash
set -euo pipefail
cd /root/work/pilots/plc-factory-bench-pilot1
export PATH=/root/work/pilots/pilot1-venv/bin:$PATH
for mode in nosim sim; do
 python3 eval/run_api.py --provider openai --base-url http://localhost:8000/v1 --model deepseek-ai/DeepSeek-V4.1-Flash --label deepseek-v4.1-flash-local --mode "$mode" --rounds 5 --trials 3 --max-tokens 32000 --tasks THM-O01 THM-O02
 python3 scripts/score.py "runs/deepseek-v4.1-flash-local/$mode/results.jsonl" > "runs/pilot-1/deepseek-local-$mode-score.txt"
done
