"""Build Harbor task folders from the task modules.

Each task gets two variants, like AutoFactory-Bench's two protocols:
  nosim : the brief only; the program has to be right before it ever runs.
  sim   : the brief plus /app/devsim, the PLC runtime and plant with development conditions
          (never the graded ones), so the agent can run and debug its program.

Public tasks  -> tasks/{nosim,sim}/<ID>/
Private tasks -> private/harbor/{nosim,sim}/<ID>/  (private repository only)
"""
from __future__ import annotations

import ast
import json
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from plcbench.registry import all_tasks  # noqa: E402

CORE = ["__init__.py", "st.py", "plant.py", "registry.py", "verify.py", "reflow.py", "cure.py", "curecell.py", "batchoven.py"]

DIALECT = """\
## The PLC

- One file, **`/app/program.st`**, in IEC 61131-3 Structured Text. It is executed once per scan; a
  scan is **10 ms** of plant time. Each scan the plant writes its inputs, your program runs, then the
  plant reads your outputs and moves on 10 ms.
- Devices need no declaration: `X<n>` inputs (BOOL, read-only), `Y<n>` outputs (BOOL), `M<n>` internal
  bits (BOOL), `D<n>` data registers (DINT). Outputs and registers keep their value between scans.
  Everything starts at FALSE / 0.
- Supported: `PROGRAM ... END_PROGRAM` (optional), `VAR ... END_VAR` blocks with BOOL, INT, DINT, UINT,
  WORD, REAL, LREAL, TIME and `ARRAY[a..b] OF <type>` (with initial values), the function blocks TON,
  TOF, TP, R_TRIG, F_TRIG, CTU, CTD, CTUD, SR, RS (call them with named inputs and read `.Q`, `.ET`,
  `.CV`), IF / ELSIF / ELSE, CASE (lists and ranges), FOR, WHILE, REPEAT, EXIT, RETURN, the operators
  AND OR XOR NOT MOD and arithmetic, TIME literals such as `T#1s500ms`, and the functions ABS, MIN, MAX,
  LIMIT, SEL, MUX, TRUNC, SQRT, EXP, LN, LOG and `<type>_TO_<type>` conversions. User-defined functions and function
  blocks are not supported.
- A scan must finish: a loop that does not end stops the run (scan watchdog).
"""

MODE = {
    "nosim": "You have **no PLC compiler and no plant simulator**. The program has to be right before it ever runs.",
    "sim": ("A development copy of the PLC runtime and the plant is in `/app/devsim/`. Run "
            "`python3 /app/devsim/run_dev.py /app/program.st` to execute your program against a few "
            "development conditions; it reports compile errors, the goal and every rule violation per "
            "condition. The graded conditions are different, drawn from the ranges below."),
}

DOCKERFILE = """FROM python:3.12-slim
RUN pip install --no-cache-dir numpy==2.2.*
WORKDIR /app
{copy}"""

TEST_SH = """#!/bin/bash
# Harbor verifier: compile /app/program.st and run it in closed loop against the hidden conditions.
mkdir -p /logs/verifier
cd /tests
python3 -m plcbench.verify /tests/task.py /app/program.st --set hidden \\
    --out /logs/verifier/reward.json --replay /logs/verifier/replay.json
python3 -c "import json; r = json.load(open('/logs/verifier/reward.json')); open('/logs/verifier/reward.txt', 'w').write(str(int(r['reward'])))"
"""

RUN_DEV = """\"\"\"Run a Structured Text program against this task's development conditions.\"\"\"
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from plcbench.verify import main  # noqa: E402

prog = sys.argv[1] if len(sys.argv) > 1 else "/app/program.st"
main([str(HERE / "task.py"), prog, "--set", "dev"])
"""


def strip_hidden(src: str) -> str:
    """Remove the graded conditions from a task module (for the agent-visible dev copy)."""
    tree = ast.parse(src)
    lines = src.splitlines(keepends=True)
    for node in tree.body:
        if isinstance(node, ast.Assign) and any(getattr(t, "id", "") == "HIDDEN" for t in node.targets):
            start, end = node.lineno - 1, node.end_lineno
            lines[start:end] = ["HIDDEN = []  # graded conditions are not part of the development copy\n"]
            break
    out = "".join(lines)
    assert "HIDDEN = []" in out
    return out


def instruction(tid, b, mode, n_hidden):
    dialect = DIALECT
    if b.get("scan_s"):
        dialect = dialect.replace("a\n  scan is **10 ms** of plant time", f"a\n  scan is **{b['scan_s']:g} s** of plant time (this is a slow process)")
        assert dialect != DIALECT, "scan text not found"
        dialect = dialect.replace("moves on 10 ms", f"moves on {b['scan_s']:g} s")
    io = "\n".join(f"| `{a}` | {d} | {t} | {desc} |" for a, d, t, desc in b["io"])
    dev = "\n".join(f"- **{n}**: {d}" for n, d in b["devices"])
    return f"""# {tid}: {b['title']}

{b['suite']} · {b['difficulty'].capitalize()}

{b['summary']}

Write the PLC program for this cell. {MODE[mode]}

{dialect}
## The cell

{dev}

## I/O map

| Address | Dir | Type | Meaning |
| --- | --- | --- | --- |
{io}

## Operating spec

{chr(10).join('- ' + s for s in b['spec'])}

## Completion condition

{b['completion']}

## Safety rules

A run fails if any of these is broken in any condition, even if the completion condition is met.

{chr(10).join(f'{i + 1}. {s}' for i, s in enumerate(b['safety']))}

## Conditions

The verifier runs your program under {n_hidden} conditions. Device parameters, timings and the
sequence of work vary inside these ranges:

{chr(10).join('- ' + s for s in b['ranges'])}

A run passes only if every condition reaches the completion condition with no safety violation.
"""


def task_toml(b, mode):
    return f"""version = "1.0"

[metadata]
author_name = "plc-factory-bench"
difficulty = "{b['difficulty']}"
category = "industrial-control"
tags = ["plc", "iec-61131-3", "structured-text", "{b['suite'].lower().replace(' ', '-')}", "{mode}"]

[verifier]
timeout_sec = 900.0

[agent]
timeout_sec = 3600.0

[environment]
build_timeout_sec = 600.0
cpus = 1
memory_mb = 2048
storage_mb = 2048
allow_internet = false
"""


def copy_core(dst: Path):
    (dst / "plcbench").mkdir(parents=True)
    for f in CORE:
        shutil.copy(ROOT / "plcbench" / f, dst / "plcbench" / f)


def main():
    tasks = all_tasks()
    for base in (ROOT / "tasks", ROOT / "private" / "harbor"):
        if base.exists() and (base.name == "tasks" or any(t["visibility"] == "private" for t in tasks.values())):
            shutil.rmtree(base)
    for tid, t in tasks.items():
        base = ROOT / ("tasks" if t["visibility"] == "public" else "private/harbor")
        src = t["path"].read_text()
        sol_dir = ROOT / ("solutions" if t["visibility"] == "public" else "private/solutions")
        for mode in ("nosim", "sim"):
            d = base / mode / tid
            (d / "environment").mkdir(parents=True)
            (d / "tests").mkdir()
            (d / "solution").mkdir()
            (d / "task.toml").write_text(task_toml(t["brief"], mode))
            (d / "instruction.md").write_text(instruction(tid, t["brief"], mode, len(t["hidden"])))
            copy = ""
            if mode == "sim":
                dev = d / "environment" / "devsim"
                copy_core(dev)
                (dev / "task.py").write_text(strip_hidden(src))
                (dev / "run_dev.py").write_text(RUN_DEV)
                copy = "COPY devsim /app/devsim\n"
            (d / "environment" / "Dockerfile").write_text(DOCKERFILE.format(copy=copy))
            copy_core(d / "tests")
            (d / "tests" / "task.py").write_text(src)
            (d / "tests" / "test.sh").write_text(TEST_SH)
            ref = (sol_dir / f"{tid}.st").read_text()
            (d / "solution" / "solve.sh").write_text(f"#!/bin/bash\ncat > /app/program.st <<'STEOF'\n{ref}STEOF\n")
            for f in (d / "tests" / "test.sh", d / "solution" / "solve.sh"):
                f.chmod(0o755)
        print(f"built {tid} ({t['visibility']}) -> {base.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
