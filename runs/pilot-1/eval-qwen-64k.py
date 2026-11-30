"""Two independent 65,536-output-token nosim diagnostic attempts."""
import concurrent.futures
import json
from pathlib import Path
import subprocess
import sys
import time
import urllib.request

root = Path(__file__).resolve().parents[2]
for attempt in range(180):
    try:
        models = json.load(urllib.request.urlopen('http://localhost:8001/v1/models', timeout=5))
        assert any(m['id'] == 'Qwen/Qwen3.8-27B' and m['max_model_len'] >= 98304 for m in models['data'])
        break
    except Exception:
        if attempt == 179:
            raise
        time.sleep(10)

def run(task):
    args = [sys.executable, 'eval/run_api.py', '--provider', 'openai', '--base-url', 'http://localhost:8001/v1',
            '--model', 'Qwen/Qwen3.8-27B', '--label', 'qwen3.8-27b-thinking-64k',
            '--mode', 'nosim', '--trials', '1', '--max-tokens', '65536', '--tasks', task]
    with (root / f'runs/pilot-1/qwen-64k-{task}.log').open('a') as log:
        result = subprocess.run(args, cwd=root, stdout=log, stderr=subprocess.STDOUT)
    print(task, 'exit', result.returncode, flush=True)
    return result.returncode

with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
    codes = list(pool.map(run, ['THM-O01', 'THM-O02']))
sys.exit(int(any(codes)))
