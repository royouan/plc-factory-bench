"""Check API transcripts contain only the fixed system prompt and task brief."""
import ast,hashlib,json
from pathlib import Path
root=Path(__file__).resolve().parents[2]
tree=ast.parse((root/'eval/run_api.py').read_text())
system=next(ast.literal_eval(n.value) for n in tree.body if isinstance(n,ast.Assign) and any(isinstance(t,ast.Name) and t.id=='SYSTEM' for t in n.targets))
rows=[]
for model in ['qwen3.8-27b','deepseek-v4.1-flash','qwen3.8-27b-nothinking','qwen3.8-27b-thinking-64k','deepseek-v4.1-flash-local']:
 for path in sorted((root/'runs'/model/'nosim').glob('*/trial*/transcript.json')):
  tid=path.parent.parent.name
  expected=(root/'tasks/nosim'/tid/'instruction.md').read_text().replace('/app/devsim/run_dev.py /app/program.st','the development simulator')
  messages=json.loads(path.read_text())
  valid=len(messages)==3 and [m['role'] for m in messages]==['system','user','assistant'] and messages[0]['content']==system and messages[1]['content']==expected
  assert valid,str(path)
  rows.append({'transcript':str(path.relative_to(root)),'input_matches_system_plus_brief':valid,'brief_sha256':hashlib.sha256(expected.encode()).hexdigest()})
(root/'runs/pilot-1/prompt-audit.json').write_text(json.dumps(rows,indent=2)+'\n')
print('Audited transcripts:',len(rows))
