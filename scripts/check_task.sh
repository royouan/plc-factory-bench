#!/bin/bash
# Smoke-test one built Harbor task without Docker: run its solution, then its verifier, with temporary
# stand-ins for /app, /tests and /logs. Needs root and python3. Usage: scripts/check_task.sh tasks/nosim/MOT-H01
set -euo pipefail
TASK=$(cd "$1" && pwd)
for d in /app /tests /logs; do
  if [ -e "$d" ]; then echo "$d already exists; run this in a throwaway container or VM"; exit 1; fi
done
trap 'rm -rf /app /tests /logs' EXIT
mkdir -p /app /logs/verifier
cp -r "$TASK/tests" /tests
[ -d "$TASK/environment/devsim" ] && cp -r "$TASK/environment/devsim" /app/devsim
bash "$TASK/solution/solve.sh"
if [ -d /app/devsim ]; then python3 /app/devsim/run_dev.py /app/program.st; grep -c "HIDDEN = \[\]" /app/devsim/task.py >/dev/null; fi
bash /tests/test.sh | tail -1
echo "reward.txt: $(cat /logs/verifier/reward.txt)"
