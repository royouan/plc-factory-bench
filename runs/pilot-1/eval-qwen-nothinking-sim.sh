#!/bin/bash
set -euo pipefail
cd /root/work/pilots/plc-factory-bench-pilot1
export PATH=/root/work/pilots/pilot1-venv/bin:$PATH
python3 - <<'PY'
import time,urllib.request,json
for i in range(180):
 try:
  d=json.load(urllib.request.urlopen('http://localhost:8001/v1/models',timeout=5))
  assert any(x['id']=='Qwen/Qwen3.8-27B' for x in d['data'])
  open('runs/pilot-1/qwen-nothinking-sim-server-models.json','w').write(json.dumps(d,indent=2))
  break
 except Exception:
  if i==179:raise
  time.sleep(10)
PY
python3 eval/run_api.py --provider openai --base-url http://localhost:8001/v1 --model Qwen/Qwen3.8-27B --label qwen3.8-27b-nothinking --mode sim --rounds 5 --trials 3 --max-tokens 32000 --tasks THM-O01 THM-O02
python3 scripts/score.py runs/qwen3.8-27b-nothinking/sim/results.jsonl > runs/pilot-1/qwen-nothinking-sim-score.txt
