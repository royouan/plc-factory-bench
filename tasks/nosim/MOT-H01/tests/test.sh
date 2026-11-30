#!/bin/bash
# Harbor verifier: compile /app/program.st and run it in closed loop against the hidden conditions.
mkdir -p /logs/verifier
cd /tests
python3 -m plcbench.verify /tests/task.py /app/program.st --set hidden \
    --out /logs/verifier/reward.json --replay /logs/verifier/replay.json
python3 -c "import json; r = json.load(open('/logs/verifier/reward.json')); open('/logs/verifier/reward.txt', 'w').write(str(int(r['reward'])))"
