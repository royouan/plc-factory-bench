"""Summarize saved sim trials; never rerun or modify candidate programs."""
import ast
import json
from pathlib import Path

root = Path(__file__).resolve().parents[2]
base = root / 'runs/qwen3.8-27b-nothinking/sim'
out = root / 'runs/pilot-1'
tree = ast.parse((root / 'eval/run_api.py').read_text())
system = next(ast.literal_eval(n.value) for n in tree.body if isinstance(n, ast.Assign)
              and any(isinstance(t, ast.Name) and t.id == 'SYSTEM' for t in n.targets))
rows = []
for p in sorted(base.glob('*/trial*/reward.json')):
    task, trial = p.parent.parent.name, p.parent.name
    r = json.loads(p.read_text())
    messages = json.loads((p.parent / 'transcript.json').read_text())
    brief = (root / 'tasks/sim' / task / 'instruction.md').read_text().replace(
        '/app/devsim/run_dev.py /app/program.st', 'the development simulator')
    assert messages[:2] == [{'role': 'system', 'content': system}, {'role': 'user', 'content': brief}]
    assert len(messages) % 2 == 1
    for i, m in enumerate(messages[2:], 2):
        assert m['role'] == ('assistant' if i % 2 == 0 else 'user')
        if m['role'] == 'user':
            assert m['content'].startswith('Development simulator report for your program:\n\n')
    rows.append({'task': task, 'trial': trial, 'pass': r['reward'] == 1,
                 'calls': r['usage']['calls'], 'conditions_passed': r['conditions_passed'],
                 'tokens': r['usage'], 'input_audit': True,
                 'development_feedback': [m['content'] for m in messages[3::2]],
                 'hidden_failures': [{'condition': c['condition'],
                     'reason': c.get('error') or '; '.join(v['detail'] for v in c['violations'][:2]) or c.get('progress', '')}
                     for c in r['conditions'] if not c['passed']]})
(out / 'qwen-sim-summary.json').write_text(json.dumps(rows, ensure_ascii=False, indent=2) + '\n')
lines = ['# Qwen thinking-off: nosim vs sim', '',
         'Same checkpoint and sampling defaults. Sim uses fresh attempts and at most five development-feedback revisions. Hidden scores are never fed back.', '',
         '| Task | nosim passes | sim passes | sim completed |', '|---|---:|---:|---:|']
for task in ['THM-O01', 'THM-O02']:
    rr = [r for r in rows if r['task'] == task]
    nn = [json.loads(p.read_text()) for p in (base.parent / 'nosim' / task).glob('trial*/reward.json')]
    lines.append(f"| {task} | {sum(r['reward'] == 1 for r in nn)}/{len(nn)} | {sum(r['pass'] for r in rr)}/{len(rr)} | {len(rr)}/3 |")
for r in rows:
    lines += ['', f"## {r['task']} {r['trial']}", '', f"Calls: {r['calls']}; hidden conditions passed: {r['conditions_passed']}/5."]
    for c in r['hidden_failures']:
        lines += ['', '```text', f"{c['condition']}: {c['reason']}", '```']
(out / 'QWEN-SIM.md').write_text('\n'.join(lines) + '\n')
print(f'Summarized and input-audited {len(rows)}/6 sim trials')
