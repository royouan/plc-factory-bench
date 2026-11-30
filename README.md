# PLC-Factory Bench

**Can AI agents run a factory?** Agents write the PLC program for a factory cell in IEC 61131-3
Structured Text. A simulated plant runs every program scan by scan, in closed loop, and grades it on
task success and safety. No LLM judge, no human grading.

This is an open reproduction of the protocol of [AutoFactory-Bench](https://autofactorybench.com)
(Dongguk University and MOAI technologies). Their tasks are private; these tasks, plants, PLC runtime
and verifier are written from scratch to follow the same protocol.

Site: https://royouan.github.io/plc-factory-bench/ (served from `docs/`) · replay viewer: https://royouan.github.io/plc-factory-bench/viewer/

## Protocol

| | |
| --- | --- |
| What the agent leaves | One file, `/app/program.st`, in Structured Text |
| How it is run | A separate verifier compiles it and runs it every 10 ms of plant time against a simulated plant: sample inputs, run the program, write outputs, move the plant |
| Conditions | 4 to 6 per task; device parameters, timings and work sequences vary inside the published ranges |
| Pass | Every condition reaches the completion condition with no safety violation. Anything less scores 0 |
| Runs | 3 per task per model |
| Protocols | `nosim`: brief only, no compiler, no simulator. `sim`: the agent also gets the runtime and plant with development conditions (never the graded ones) |
| Metrics | Hard pass@1 (each task weighted equally), pass@3, pass^3, all-task pass rate, share of runs with a violation, with equipment damage, and that met every goal but failed only on safety; the PLC Factory Index (50 % Hard + 50 % Easy/Medium); full-bench cost; 95 % intervals by bootstrap over tasks |
| Task format | [Harbor](https://github.com/harbor-framework/harbor): `task.toml`, `instruction.md`, `environment/Dockerfile`, `tests/test.sh`, `solution/solve.sh` |

## Tasks

Three suites, three levels. Motion control and material handling follow AutoFactory-Bench; the
thermal process suite (furnaces and reflow ovens, where heat answers slowly) goes beyond it. Four tasks
are public (with briefs, conditions and replays); five are private so scores stay clean.

| ID | Suite | Level | Cell | Access |
| --- | --- | --- | --- | --- |
| MAT-E01 | Material handling | Easy | Stopper station | public |
| MOT-E01 | Motion control | Easy | | private |
| MAT-M01 | Material handling | Medium | | private |
| MOT-M01 | Motion control | Medium | | private |
| MOT-H01 | Motion control | Hard | Two hoists, one shuttle | public |
| MAT-H01 | Material handling | Hard | Two machining cells, one robot | public |
| THM-E01 | Thermal process | Easy | | private |
| THM-M01 | Thermal process | Medium | | private |
| THM-H01 | Thermal process | Hard | Reflow oven with product changeover (calibrated on measured profiles) | public |

Reference programs (hand-written) under the verifier, conditions passed:

| Program | MAT-E01 | MOT-E01 | THM-E01 | MAT-M01 | MOT-M01 | THM-M01 | MOT-H01 | MAT-H01 | THM-H01 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Empty program | 0/4 | 0/4 | 0/4 | 0/5 | 0/5 | 0/4 | 0/6 | 0/5 | 0/5 |
| Naive program (each task's tempting shortcut) | 1/4 | 3/4 | 0/4 | 2/5 | 0/5 | 3/4 | 0/6 | 0/5 | 0/5 |
| Reference | 4/4 | 4/4 | 4/4 | 5/5 | 5/5 | 4/4 | 6/6 | 5/5 | 5/5 |

No model has been evaluated yet.

## What the thermal tasks grade (and what they do not)

The PLC does not solder; the oven does. The PLC keeps the process inside its limits: recipes, zone
temperatures, belt speed, interlocks with the machines up- and downstream, and stopping and recovering when
something drifts. The verifier therefore grades:

- **Process-window compliance**: every board's simulated temperature profile against a SAC305-style window
  (ramp, soak, time above liquidus, peak, cooling), the way production lines qualify a profile.
- **Interlocks and safety**: belt never stalled with a board inside, no overheating, SMEMA handshakes.
- **Fault detection and recovery** (next release).
- **Throughput** within the time limit.

**Calibration.** THM-H01's oven is built on `plcbench/reflow.py`, fitted to 17 measured profiles of a Rehm
VXP+ reflow oven (FAU FAPS, Zenodo 24473325): zone layout (11 heated zones over 4.55 m, 4 cooling zones),
board time constant (30 s), air factor, zone mixing, cooling section, and two recipes as run on that oven
(Durafuse LT and SAC305, with their conveyor speeds). Fit error is 12.4 C RMSE over whole profiles. Each
paste's process window is a golden-profile tolerance around the profile its recipe gives (peak within 8 C,
time above peak-20 C within 35 %). Not calibrated: how fast zone air follows a set-point change (no such
data); THM-E01 and THM-M01 still use hand-set parameters.

It does **not** grade solder joint quality. A board outside the window is counted as failed, as a line would
hold it for inspection; whether its joints would actually be bad is not modelled. As partial support for the
window as a criterion, the FAU FAPS dataset pairs measured profiles with joint shear strength
(see `calib/`).

## Evaluate a model (pilot, no Docker)

- Through an API: `python3 eval/run_api.py --provider openai --model <model> --label <name> --mode nosim`
  (OpenAI-compatible endpoints including vLLM via `--base-url`, or `--provider anthropic`). `--mode sim`
  feeds development-condition reports back for up to 5 revisions.
- With a coding agent working in this repository: give it `eval/AGENT_RUN.md`; it writes programs to
  `submissions/<label>/<mode>/`, then `python3 eval/grade.py` grades them on the hidden conditions.
- Either way, `python3 scripts/score.py <results.jsonl>` prints the leaderboard row.

Note: an agent with access to this repository can read the reference programs and the graded
conditions. `eval/AGENT_RUN.md` forbids it; check its transcript. Scores on the private tasks need
the private repository.

## Run it

Python 3.10+, no dependencies.

```bash
python3 -m plcbench.verify MOT-H01 solutions/MOT-H01.st              # graded conditions (THM-H01 takes about a minute)
python3 -m plcbench.verify MOT-H01 my_program.st --set dev           # development conditions

python3 scripts/build_tasks.py                                       # rebuild Harbor folders
scripts/check_task.sh tasks/sim/MOT-H01                              # smoke test without Docker (root)

harbor run -p tasks/nosim/MOT-H01 -a <agent> -m <model> -k 3         # see Harbor's docs for flags
python3 scripts/collect_harbor.py jobs/<job> --model "<model>" --mode nosim >> results.jsonl
python3 scripts/score.py results.jsonl

python3 scripts/build_site_data.py                                   # refresh docs/data and task pages
```

## The PLC dialect

`plcbench/st.py` is a compact Structured Text interpreter: `VAR` blocks with BOOL, INT, DINT, REAL,
TIME and arrays; TON, TOF, TP, R_TRIG, F_TRIG, CTU, CTD, CTUD, SR, RS; IF, CASE, FOR, WHILE, REPEAT;
the usual operators and conversions. Devices need no declaration: `X<n>` inputs, `Y<n>` outputs,
`M<n>` bits, `D<n>` registers. A scan watchdog stops endless loops. Each brief carries the dialect
notes.

## Layout

```
plcbench/            ST interpreter, plant base class and closed-loop runner, verifier CLI, registry
plcbench/tasks/      public task modules: plant, brief, graded and development conditions
solutions/           reference programs for public tasks
baselines/           empty program and naive programs for public tasks
tasks/{nosim,sim}/   built Harbor tasks (public)
scripts/             build_tasks, check_task, collect_harbor, score, build_site_data
docs/                the site (GitHub Pages)
private/             git-ignored here; the private tasks live in a separate repository
```

## Adding a task

One Python module: a `Plant` subclass (sensors, physics in 10 ms steps, safety checks, completion
condition), a `BRIEF`, `HIDDEN` (graded) and `DEV` conditions, plus a reference program that passes
every condition. A task is accepted when the reference passes, an empty program fails, and at least
one plausible shortcut fails.

## License

Code: Apache-2.0. Task briefs and conditions: CC BY-NC 4.0.
