"""Preserve Pod JSONL verbatim and make reward paths portable for score.py."""
from pathlib import Path
import json
root=Path(__file__).resolve().parents[2]
for model in ['qwen3.8-27b','deepseek-v4.1-flash','qwen3.8-27b-nothinking','qwen3.8-27b-thinking-64k','deepseek-v4.1-flash-local']:
 p=root/'runs'/model/'nosim/results.jsonl'
 if not p.exists():continue
 raw=p.read_text();rows=[json.loads(l) for l in raw.splitlines() if l.strip()]
 if any(Path(r['reward_json']).is_absolute() for r in rows):
  (root/'runs/pilot-1'/f'{model}-pod-original-results.jsonl').write_text(raw)
 for r in rows:
  r['reward_json']=f"runs/{model}/nosim/{r['task']}/trial{r['trial']}/reward.json"
  assert (root/r['reward_json']).is_file()
 p.write_text(''.join(json.dumps(r)+'\n' for r in rows))

# Paired sim diagnostic uses a separate output directory.
model='qwen3.8-27b-nothinking'
p=root/'runs'/model/'sim/results.jsonl'
if p.exists():
 raw=p.read_text();rows=[json.loads(l) for l in raw.splitlines() if l.strip()]
 if any(Path(r['reward_json']).is_absolute() for r in rows):
  (root/'runs/pilot-1'/f'{model}-sim-pod-original-results.jsonl').write_text(raw)
 for r in rows:
  r['reward_json']=f"runs/{model}/sim/{r['task']}/trial{r['trial']}/reward.json"
  assert (root/r['reward_json']).is_file()
 p.write_text(''.join(json.dumps(r)+'\n' for r in rows))
