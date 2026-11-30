"""Run remaining independent trials concurrently using the original evaluator.

Only the trial-loop iterator is narrowed per worker; prompts, generation,
development feedback, extraction, and hidden grading remain unchanged.
"""
import concurrent.futures
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import time
import urllib.request

root = Path(__file__).resolve().parents[2]
source_path = root / 'eval/run_api.py'
out = root / 'runs/pilot-1'
if '--worker' in sys.argv:
    task, trial = sys.argv[-2:]
    source = source_path.read_text()
    old = 'for k in range(1, a.trials + 1):'
    assert source.count(old) == 1
    source = source.replace(old, f'for k in [{int(trial)}]:')
    sys.argv = [str(source_path), '--provider', 'openai', '--base-url', 'http://localhost:8001/v1',
                '--model', 'Qwen/Qwen3.8-27B', '--label', 'qwen3.8-27b-nothinking',
                '--mode', 'sim', '--rounds', '5', '--trials', '3', '--max-tokens', '32000', '--tasks', task]
    exec(compile(source, str(source_path), 'exec'), {'__name__': '__main__', '__file__': str(source_path)})
else:
    for attempt in range(180):
        try:
            models = json.load(urllib.request.urlopen('http://localhost:8001/v1/models', timeout=5))
            assert any(m['id'] == 'Qwen/Qwen3.8-27B' for m in models['data'])
            break
        except Exception:
            if attempt == 179:
                raise
            time.sleep(10)
    jobs = [(t, k) for t in ['THM-O01', 'THM-O02'] for k in range(1, 4)
            if not (root / f'runs/qwen3.8-27b-nothinking/sim/{t}/trial{k}/reward.json').exists()]
    (out / 'sim-parallel-execution.json').write_text(json.dumps({
        'jobs': jobs, 'max_workers': 5, 'eval_sha256': hashlib.sha256(source_path.read_bytes()).hexdigest(),
        'change': 'Only per-worker trial iterator narrowed; same original evaluation logic.',
        'infrastructure_abort': 'O01 trial2 interrupted before final result to enable batching; restarted from scratch.',
        'completed_preserved': 'O01 trial1', 'server_max_num_seqs': 5}, indent=2) + '\n')
    def run(job):
        task, trial = job
        with (out / f'sim-{task}-trial{trial}.log').open('a') as log:
            result = subprocess.run([sys.executable, __file__, '--worker', task, str(trial)],
                                    cwd=root, stdout=log, stderr=subprocess.STDOUT)
        print(task, trial, 'worker_exit', result.returncode, flush=True)
        return result.returncode
    with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
        codes = list(pool.map(run, jobs))
    sys.exit(int(any(codes)))
