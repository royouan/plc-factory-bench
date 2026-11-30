"""Grade a Structured Text program against a task.

  python -m plcbench.verify TASK program.st [--set hidden|dev] [--out reward.json] [--replay replay.json]

TASK is a task ID (looked up in the registry) or a path to a task module.
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from .plant import run_task
from .registry import all_tasks, load_task_file


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("task")
    ap.add_argument("program")
    ap.add_argument("--set", default="hidden", choices=["hidden", "dev"])
    ap.add_argument("--out", default=None)
    ap.add_argument("--replay", default=None)
    ap.add_argument("--quiet", action="store_true")
    a = ap.parse_args(argv)
    if a.task.endswith(".py"):
        mod, cls = load_task_file(a.task)
    else:
        t = all_tasks()[a.task]
        mod, cls = t["module"], t["plant"]
    conds = mod.HIDDEN if a.set == "hidden" else mod.DEV
    try:
        src = Path(a.program).read_text(encoding="utf-8", errors="replace")
    except FileNotFoundError:
        src = None
    if src is None:
        summary = {"reward": 0.0, "all_goals_met": False, "any_violation": False, "any_damage": False,
                   "conditions_passed": 0, "conditions_total": len(conds), "error": f"{a.program} not found",
                   "conditions": []}
        replays = []
    else:
        summary, replays = run_task(src, cls, conds, replay=True)
    summary["task"] = cls.TASK_ID
    if a.out:
        Path(a.out).write_text(json.dumps(summary, indent=1))
    if a.replay:
        Path(a.replay).write_text(json.dumps({"task": cls.TASK_ID, "runs": [
            {"result": r, **(rp or {})} for r, rp in zip(summary["conditions"], replays)]}, separators=(",", ":")))
    if not a.quiet:
        if summary.get("error"):
            print("ERROR:", summary["error"])
        for r in summary["conditions"]:
            v = "; ".join(f"{x['kind']} at {x['t']} s: {x['detail']}" for x in r["violations"]) or "none"
            print(f"{r['condition']}: goal {'met' if r['goal_met'] else 'NOT met'} ({r.get('progress', '')}, "
                  f"t={r.get('t_end')} s); violations: {v}")
            if r.get("error"):
                print("  error:", r["error"])
        print("PASS" if summary["reward"] == 1.0 else "FAIL",
              f"({summary['conditions_passed']}/{summary['conditions_total']} conditions)")
    return summary


if __name__ == "__main__":
    s = main()
    sys.exit(0)
