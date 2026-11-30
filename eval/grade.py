"""Grade programs that a coding agent wrote into a submissions folder.

Layout (what eval/AGENT_RUN.md asks the agent to produce):
  submissions/<label>/<mode>/<TASK>/trial<k>/program.st

Usage:
  python3 eval/grade.py submissions/<label>/<mode> --label <label> --mode nosim
Writes reward.json next to every program and results.jsonl in the folder; then
  python3 scripts/score.py submissions/<label>/<mode>/results.jsonl
"""
import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from plcbench.plant import run_task  # noqa: E402
from plcbench.registry import all_tasks  # noqa: E402

ap = argparse.ArgumentParser()
ap.add_argument("folder")
ap.add_argument("--label", required=True)
ap.add_argument("--mode", default="nosim", choices=["nosim", "sim"])
a = ap.parse_args()
tasks = all_tasks()
base = Path(a.folder)
lines = []
for prog in sorted(base.glob("*/trial*/program.st")):
    tid, trial = prog.parent.parent.name, prog.parent.name
    if tid not in tasks:
        print(f"skip {prog}: unknown task {tid}")
        continue
    t = tasks[tid]
    summ = run_task(prog.read_text(errors="replace"), t["plant"], t["hidden"])
    summ["task"] = tid
    rw = prog.parent / "reward.json"
    rw.write_text(json.dumps(summ, indent=1))
    lines.append(json.dumps({"model": a.label, "mode": a.mode, "task": tid, "difficulty": t["brief"]["difficulty"],
                             "trial": int(trial.replace("trial", "") or 0), "reward_json": str(rw), "cost_usd": None}))
    print(f"{tid} {trial}: {'PASS' if summ['reward'] == 1.0 else 'FAIL'} "
          f"({summ['conditions_passed']}/{summ['conditions_total']}, violation={summ['any_violation']})", flush=True)
    for r in summ["conditions"]:
        if not r["passed"]:
            why = r.get("error") or "; ".join(v["detail"] for v in r["violations"][:2]) or r.get("progress", "")
            print(f"    {r['condition']}: {why}")
(base / "results.jsonl").write_text("\n".join(lines) + "\n")
print(f"\nresults: {base / 'results.jsonl'}\nscore:   python3 scripts/score.py {base / 'results.jsonl'}")
