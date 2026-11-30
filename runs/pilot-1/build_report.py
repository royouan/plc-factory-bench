"""Summarize recorded rewards without rerunning or changing submissions."""
import csv,json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'runs/pilot-1'
TASKS=['THM-O01','THM-O02','THM-C01','THM-Q01','THM-H01']
BASES={'qwen3.8-27b':ROOT/'runs/qwen3.8-27b/nosim','deepseek-v4.1-flash':ROOT/'runs/deepseek-v4.1-flash/nosim','astra':ROOT/'submissions/astra/nosim','qwen3.8-27b-nothinking':ROOT/'runs/qwen3.8-27b-nothinking/nosim'}
classfile=OUT/'approaches.json'
classes=json.loads(classfile.read_text()) if classfile.exists() else {}
lines=['# Pilot 1: nosim thermal-process evaluation','', 'Five tasks, three independent trials per task. A trial passes only if all hidden conditions pass. No post-grading program changes.','', '| Model | THM-O01 | THM-O02 | THM-C01 | THM-Q01 | THM-H01 | Completed |','|---|---:|---:|---:|---:|---:|---:|']
failures=[]
for model,base in BASES.items():
 cells=[];completed=0
 for tid in TASKS:
  if model=='qwen3.8-27b-nothinking' and tid not in ['THM-O01','THM-O02']:
   cells.append('Not scheduled');continue
  files=[base/tid/f'trial{k}/reward.json' for k in range(1,4)]
  present=[f for f in files if f.exists()];completed+=len(present)
  passed=sum(json.loads(f.read_text()).get('reward',0)>=1 for f in present)
  cells.append(f'{passed}/3' if len(present)==3 else f'{passed}/{len(present)} completed; pending {3-len(present)}')
  for f in present:
   r=json.loads(f.read_text());trial=f.parent.name
   if r.get('reward',0)>=1:continue
   category=classes.get(f'{model}/{tid}/{trial}','Classification pending')
   for c in r.get('conditions',[]):
    if c.get('passed'):continue
    # Exactly reproduce grade.py's displayed reason, including its rounding.
    reason=c.get('error') or '; '.join(v['detail'] for v in c.get('violations',[])[:2]) or c.get('progress','')
    failures.append({'model':model,'task':tid,'trial':trial,'classification':category,'condition':c['condition'],'grader_reason':reason,'reward_json':str(f.relative_to(ROOT))})
 lines.append('| '+model+' | '+' | '.join(cells)+f' | {completed}/{6 if model.endswith("-nothinking") else 15} |')
lines+=['','## Failed trials: classifier and unedited grader reasons','']
last=None
for f in failures:
 key=(f['model'],f['task'],f['trial'])
 if key!=last:
  lines+=['### '+' / '.join(key),'',f"Approach: {f['classification']}",''];last=key
 lines+=['```text',f"{f['condition']}: {f['grader_reason']}",'```','']
lines+=['## Interpretation and protocol','', '- qwen3.8-27b-nothinking is a separately authorized O01/O02 diagnostic (3 trials each). Only enable_thinking is changed to false; model revision, sampling defaults, task briefs and 32,000-token cap remain the same. It does not replace main pilot trials.', '- Astra: 15 fresh independent agents, one task/trial each, without parent conversation or prior submissions. Files were frozen and hashed before grading.', '- Qwen and DeepSeek: local OpenAI-compatible serving through the unchanged eval/run_api.py. Candidate input consists only of SYSTEM and the task instruction. Hidden reports are not returned to the model.', '- Astra and API runs use different harnesses. This is a pilot comparison, not a controlled claim about base-model superiority.', '- score.py reports cost 0.00 when cost_usd is missing. This is not evidence that GPU or subscription usage was free.', '- THM-O01 is medium, the other four selected tasks are hard. PFI weights the easy/medium and hard strata equally; it differs from the simple 15-run pass rate.', '- Full condition details, including every violation, remain in reward.json. The reasons above reproduce grade.py, which prints at most two violation details per condition.', '- Hardware, model revisions and infrastructure adjustments are in provenance.json and startup scripts.']
(OUT/'REPORT.md').write_text('\n'.join(lines)+'\n')
with (OUT/'failed_conditions.csv').open('w',newline='') as h:
 w=csv.DictWriter(h,fieldnames=['model','task','trial','classification','condition','grader_reason','reward_json']);w.writeheader();w.writerows(failures)
print('Report written; failed conditions:',len(failures))
