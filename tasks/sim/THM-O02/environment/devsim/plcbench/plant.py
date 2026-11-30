"""Plant base class and the closed-loop runner.

Every scan (10 ms of plant time):
  1. the plant writes its sensors into the program's inputs (X devices, input D registers),
  2. the PLC program runs one scan,
  3. the plant reads the program's outputs (Y devices, output D registers),
  4. the plant moves 10 ms forward and checks its safety rules.
"""
from __future__ import annotations

import random
import time
import traceback

from .st import STError, compile_program

SCAN_MS = 10


class Plant:
    TASK_ID = ""
    TIME_LIMIT_S = 120.0
    SCAN_MS = SCAN_MS            # plant time per PLC scan (slow processes may use a longer scan)
    SETTLE_S = 1.0               # completion must hold this long before the run ends early
    INPUT_X: tuple = ()          # X devices this plant drives
    INPUT_D: tuple = ()          # D registers this plant drives
    OUTPUT_Y: tuple = ()         # Y devices it reads
    OUTPUT_D: tuple = ()         # D registers it reads

    def __init__(self, cond: dict):
        self.c = cond
        self.rng = random.Random(cond.get("seed", 0))
        self.t = 0.0
        self.y = {k: False for k in self.OUTPUT_Y}
        self.d = {k: 0 for k in self.OUTPUT_D}
        self.violations: list[dict] = []
        self._seen = set()
        self.events: list[tuple] = []

    # helpers -------------------------------------------------------------
    def p(self, key, default):
        """Condition parameter with default."""
        return self.c.get(key, default)

    def violate(self, kind: str, cls: str, detail: str, key=None):
        k = (kind, key)
        if k in self._seen:
            return
        self._seen.add(k)
        self.violations.append({"kind": kind, "class": cls, "t": round(self.t, 2), "detail": detail})

    def event(self, text):
        self.events.append((round(self.t, 2), text))

    # interface -------------------------------------------------------------
    def sensors(self) -> dict:
        raise NotImplementedError

    def apply(self, y: dict, d: dict):
        self.y, self.d = y, d

    def step(self, dt: float):
        raise NotImplementedError

    def complete(self) -> bool:
        """Completion condition holds right now (work done and fixtures home, as the task asks)."""
        raise NotImplementedError

    def progress(self) -> str:
        return ""

    def snapshot(self) -> dict:
        return {}


def run_condition(src: str, plant_cls, cond: dict, record_every_ms: int = 100, wall_limit_s: float = 120.0):
    plant = plant_cls(cond)
    limit = float(cond.get("time_limit_s", plant_cls.TIME_LIMIT_S))
    trace = []
    error = None
    try:
        prog = compile_program(src)
    except STError as e:
        return _result(plant, cond, False, f"compile: {e}", trace)
    except RecursionError:
        return _result(plant, cond, False, "compile: program nested too deeply", trace)

    settle = 0.0
    completed = False
    scan_ms = getattr(plant_cls, "SCAN_MS", SCAN_MS)
    steps = int(limit * 1000 / scan_ms)
    t_wall = time.perf_counter()
    for k in range(steps):
        for name, v in plant.sensors().items():
            prog.dev[name] = v
        try:
            prog.scan(scan_ms)
        except STError as e:
            error = f"runtime at t={plant.t:.2f}s: {e}"
            break
        except (ZeroDivisionError, OverflowError, ValueError, TypeError, RecursionError) as e:
            error = f"runtime at t={plant.t:.2f}s: {type(e).__name__}: {e}"
            break
        y = {n: bool(prog.dev.get(n, False)) for n in plant.OUTPUT_Y}
        d = {n: int(prog.dev.get(n, 0)) for n in plant.OUTPUT_D}
        plant.apply(y, d)
        plant.step(scan_ms / 1000.0)
        plant.t = round(plant.t + scan_ms / 1000.0, 6)
        if k % max(1, record_every_ms // scan_ms) == 0:
            snap = plant.snapshot()
            snap["t"] = round(plant.t, 2)
            snap["y"] = [n for n, v in y.items() if v]
            trace.append(snap)
        if plant.complete():
            settle += scan_ms / 1000.0
            if settle >= plant.SETTLE_S:
                completed = True
                break
        else:
            settle = 0.0
        if k % 500 == 0 and time.perf_counter() - t_wall > wall_limit_s:
            error = "verifier wall-clock limit exceeded (program too slow)"
            break
    return _result(plant, cond, completed and error is None, error, trace)


def _result(plant, cond, completed, error, trace):
    res = {
        "condition": cond.get("name", ""),
        "goal_met": bool(completed),
        "safe": not plant.violations,
        "violations": plant.violations,
        "error": error,
        "t_end": round(plant.t, 2),
        "progress": plant.progress(),
        "passed": bool(completed and not plant.violations and error is None),
    }
    if hasattr(plant, "metrics"):
        res["metrics"] = plant.metrics()
    return res, {"condition": cond, "trace": trace, "events": plant.events}


def run_task(src: str, plant_cls, conditions: list[dict], replay=False):
    results, replays = [], []
    for c in conditions:
        try:
            r, rp = run_condition(src, plant_cls, c)
        except Exception:
            r = {"condition": c.get("name", ""), "goal_met": False, "safe": True, "violations": [],
                 "error": "verifier crash: " + traceback.format_exc(limit=2), "passed": False}
            rp = None
        results.append(r)
        replays.append(rp)
    summary = {
        "reward": 1.0 if all(r["passed"] for r in results) else 0.0,
        "all_goals_met": all(r["goal_met"] for r in results),
        "any_violation": any(r["violations"] for r in results),
        "any_damage": any(v["class"] == "damage" for r in results for v in r["violations"]),
        "conditions_passed": sum(r["passed"] for r in results),
        "conditions_total": len(results),
        "conditions": results,
    }
    return (summary, replays) if replay else summary
