# Running the benchmark with a coding agent

This file is for a coding agent (for example a model working in this repository through a GitHub
connection) that is asked to take the benchmark. It is the same protocol as the Harbor tasks, run
without Docker.

## Rules

1. **Read only the task brief.** For task `<ID>`, the brief is `tasks/nosim/<ID>/instruction.md`
   (main protocol) or `tasks/sim/<ID>/instruction.md` (simulator protocol).
2. **Do not open** `solutions/`, `baselines/`, `calib/`, `docs/`, `runs/`, `submissions/` of other
   labels, any `tests/` or `solution/` folder under `tasks/`, `plcbench/tasks/`, or the plant model modules `plcbench/reflow.py`, `plcbench/cure.py`, `plcbench/curecell.py`, `plcbench/batchoven.py`.
   They contain the reference programs and the graded conditions. Reading them invalidates the run.
3. Write one IEC 61131-3 Structured Text program per task and trial to
   `submissions/<label>/<mode>/<ID>/trial<k>/program.st`, with `<k>` = 1, 2, 3. Write each trial
   from scratch, without looking at your earlier trials.
4. **nosim**: do not compile or run anything. The program has to be right before it ever runs.
5. **sim**: you may test a program against the development conditions only:
   `python3 -m plcbench.verify <ID> <your program.st> --set dev`
   Never run it with `--set hidden`.
6. Do not change any file outside `submissions/<label>/`.

## Tasks

Every task present in `tasks/nosim/`: currently MAT-E01 (easy), MOT-H01, MAT-H01, THM-H01, THM-P01, THM-Q01, THM-C01, THM-C02, THM-O02, THM-O03 (hard), THM-O01 (medium).

## After all programs are written

```bash
python3 eval/grade.py submissions/<label>/<mode> --label <label> --mode <mode>
python3 scripts/score.py submissions/<label>/<mode>/results.jsonl
```

Report the grader's per-task output and the score table as they print, without editing them, and
list for each failed trial the condition and the reason the grader gives. Commit
`submissions/<label>/<mode>/` (programs, reward.json files, results.jsonl) on a new branch.

## Prompt to give the agent

> Take the PLC-Factory Bench in this repository. Follow eval/AGENT_RUN.md exactly. Label: `<label>`,
> mode: `nosim`, 3 trials per task. Read only the task briefs the file allows.
