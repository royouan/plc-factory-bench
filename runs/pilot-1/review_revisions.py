"""Post-hoc development-only revision audit. Official final scores stay fixed."""
import concurrent.futures
import hashlib
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from eval.run_api import extract_st
from plcbench.registry import all_tasks
from plcbench.plant import run_task

OUT = ROOT / 'runs/pilot-1/revision-review'
BASE = ROOT / 'runs/qwen3.8-27b-nothinking/sim'

def evaluate(job):
    task, trial, index, text = job
    dest = OUT / task / trial / f'revision{index}'
    dest.mkdir(parents=True, exist_ok=True)
    source = extract_st(text)
    (dest / 'program.st').write_text(source)
    t = all_tasks()[task]
    report = run_task(source, t['plant'], t['dev'])
    (dest / 'development.json').write_text(json.dumps(report, indent=2) + '\n')
    conditions = report['conditions']
    progress = 0.0
    for c in conditions:
        match = re.match(r'(\d+) of (\d+)', c.get('progress', ''))
        if match and int(match[2]):
            progress += int(match[1]) / int(match[2])
    rank = [report['conditions_passed'], sum(not c.get('error') for c in conditions),
            sum(c['safe'] for c in conditions), sum(c['goal_met'] for c in conditions),
            progress, -sum(len(c['violations']) for c in conditions)]
    return {'task': task, 'trial': trial, 'revision': index, 'rank': rank,
            'source': str((dest / 'program.st').relative_to(ROOT)), 'sha256': hashlib.sha256(source.encode()).hexdigest()}

def main():
    jobs = []
    originals = {}
    for transcript in sorted(BASE.glob('*/trial*/transcript.json')):
        task, trial = transcript.parent.parent.name, transcript.parent.name
        original = transcript.parent / 'program.st'
        originals[str(original)] = hashlib.sha256(original.read_bytes()).hexdigest()
        messages = json.loads(transcript.read_text())
        answers = [m['content'] for m in messages if m['role'] == 'assistant']
        assert extract_st(answers[-1]) == original.read_text()
        jobs += [(task, trial, i, text) for i, text in enumerate(answers)]
    with concurrent.futures.ProcessPoolExecutor(max_workers=4) as pool:
        rows = list(pool.map(evaluate, jobs))
    best = []
    for task, trial in sorted({(r['task'], r['trial']) for r in rows}):
        group = [r for r in rows if (r['task'], r['trial']) == (task, trial)]
        winner = max(group, key=lambda r: r['rank'])
        best.append(winner)
    (OUT / 'selection.json').write_text(json.dumps({'ranking': ['conditions_passed', 'conditions_without_error',
        'safe_conditions', 'goals_met', 'sum_progress_fraction', 'negative_violation_count'],
        'tie_break': 'earliest revision', 'uses_hidden_scores': False, 'official_scores_unchanged': True,
        'best': best, 'all_revisions': rows}, indent=2) + '\n')
    lines = ['# Development-best revision audit', '',
        'Post-hoc analysis only. Official score uses the final submission. No hidden conditions used in selection.', '',
        'Ranking (lexicographic): passed conditions, error-free conditions, safe conditions, goals met, total completion fraction, fewer violations. Earliest revision wins ties. Revision 0 is the initial answer.', '',
        '| Task | Trial | Selected revision | Development conditions passed | Final revision |', '|---|---|---:|---:|---:|']
    for r in best:
        lines.append(f"| {r['task']} | {r['trial']} | [revision {r['revision']}]({r['task']}/{r['trial']}/revision{r['revision']}/program.st) | {r['rank'][0]} | 5 |")
    (OUT / 'README.md').write_text('\n'.join(lines) + '\n')
    errors = []
    pairs = [(ROOT / r['source'], ROOT / r['source'].replace('program.st', 'development.json'), 'development revision') for r in rows]
    pairs += [(p.parent / 'program.st', p, 'official final') for p in (ROOT / 'runs/qwen3.8-27b-nothinking').glob('*/*/trial*/reward.json')]
    for source, report_path, kind in pairs:
        report = json.loads(report_path.read_text())
        code = source.read_text().splitlines()
        for error in sorted({c['error'] for c in report['conditions'] if c.get('error')}):
            match = re.search(r'line (\d+)', error)
            number = int(match[1]) if match else None
            lo, hi = (max(1, number-3), min(len(code), number+3)) if number else (1, min(25, len(code)))
            errors.append({'kind': kind, 'source': str(source.relative_to(ROOT)), 'report': str(report_path.relative_to(ROOT)),
                'error': error, 'line': number, 'excerpt': '\n'.join(f'{i}: {code[i-1]}' for i in range(lo,hi+1)),
                'standard_ST_verdict': 'Pending reviewer assessment; no external PLC compiler validation'})
    (OUT / 'errors.json').write_text(json.dumps(errors, indent=2) + '\n')
    lines = ['# Compiler/runtime error review', '', 'Original programs are unchanged. Standard ST validity is not assumed from interpreter output. For runtime errors without a line number, review the linked full program.', '']
    for e in errors:
        rel = Path(e['source']).relative_to('runs')
        link = '../../' + str(rel)
        if e['line']:
            link += f"#L{e['line']}"
        lines += [f"## {e['kind']}: {e['source']}", '', f"[Original code]({link})", '', '```text', e['error'], '```', '', '```text', e['excerpt'], '```', '']
    (OUT / 'ERRORS.md').write_text('\n'.join(lines))
    for path, digest in originals.items():
        assert hashlib.sha256(Path(path).read_bytes()).hexdigest() == digest
    print(f'Reviewed {len(rows)} revisions; {len(errors)} unique per-program errors; official programs unchanged.')

if __name__ == '__main__':
    main()
