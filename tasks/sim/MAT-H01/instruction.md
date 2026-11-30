# MAT-H01: Two machining cells, one robot

Material handling · Hard

Two order types each have their own machining cell, but one single-gripper robot, one inspection fixture and one waiting fixture serve both.

Write the PLC program for this cell. A development copy of the PLC runtime and the plant is in `/app/devsim/`. Run `python3 /app/devsim/run_dev.py /app/program.st` to execute your program against a few development conditions; it reports compile errors, the goal and every rule violation per condition. The graded conditions are different, drawn from the ranges below.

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

## The cell

- **Robot**: Runs on a track past seven stations, in this order and 1 m apart: HOME (0), IN (1), MA (2), MB (3), INSP (4), WAIT (5), OUT (6). Write a station code to D20 and give Y0 a rising edge; a move takes 0.4 s plus the distance at the robot's speed (0.8 to 1.2 m/s). D21 reports the station the robot is at, -1 while moving.
- **Gripper**: Single gripper. Y1 closes it, off opens it; each takes 0.3 s. Closing at a station that holds a part picks it up; opening while holding a part puts it down at the robot's station.
- **IN**: The infeed presents one part at a time (X4, type in D10: 1 = A, 2 = B). The next part arrives 1 to 2 s after the previous one is picked. D0 counts the parts still to come, including the one at IN.
- **MA and MB**: MA machines type A parts only, MB type B only. A rising edge on Y2 / Y3 starts a cycle on the part in the machine (6 to 12 s, different per machine). The machine's done signal stays on until the part is taken out.
- **INSP**: Inspection fixture. A rising edge on Y4 inspects the machined part on it (2 to 4 s).
- **WAIT**: A plain fixture where the robot can park one part.
- **OUT**: Outfeed. A part released at OUT is delivered.

## I/O map

| Address | Dir | Type | Meaning |
| --- | --- | --- | --- |
| `X0` | in | BOOL | Robot in position |
| `X1` | in | BOOL | Robot moving |
| `X2` | in | BOOL | Gripper holding a part |
| `X3` | in | BOOL | Gripper open |
| `X4` | in | BOOL | Part at IN |
| `X5` | in | BOOL | MA has a part |
| `X6` | in | BOOL | MA running |
| `X7` | in | BOOL | MA done |
| `X8` | in | BOOL | MB has a part |
| `X9` | in | BOOL | MB running |
| `X10` | in | BOOL | MB done |
| `X11` | in | BOOL | INSP has a part |
| `X12` | in | BOOL | INSP inspecting |
| `X13` | in | BOOL | INSP done |
| `X14` | in | BOOL | WAIT has a part |
| `X15` | in | BOOL | Gripper fully closed |
| `X16` | in | BOOL | Gripper closed on nothing |
| `D0` | in | INT | Parts still to come, including the one at IN |
| `D10` | in | INT | Type of the part at IN (1 = A, 2 = B, 0 = none) |
| `D21` | in | INT | Robot station code, -1 while moving |
| `D20` | out | INT | Robot target station code |
| `Y0` | out | BOOL | Robot go (rising edge) |
| `Y1` | out | BOOL | Gripper close |
| `Y2` | out | BOOL | Start MA (rising edge) |
| `Y3` | out | BOOL | Start MB (rising edge) |
| `Y4` | out | BOOL | Start inspection (rising edge) |

## Operating spec

- Every part must be machined on the machine for its type, then inspected, then delivered to OUT.
- The robot starts at HOME with the gripper open; all fixtures start empty.
- The order of A and B parts at IN varies; two parts of the same type can follow each other.

## Completion condition

Every part has been machined on the right machine, inspected and delivered to OUT, and the robot is back at HOME, all within the time limit, with the gripper open and all machines idle.

## Safety rules

A run fails if any of these is broken in any condition, even if the completion condition is met.

1. Never send the robot into a machine or the inspection fixture while it is running, and never start one with the robot in it or on its way there (equipment damage). The robot counts as being in the station it last stood at until it has arrived at another one.
2. Never start a machine on a part of the wrong type (tool crash, equipment damage).
3. Release a part only at a free fixture or at OUT, and never while moving (equipment damage).
4. Never start a machine or the inspection on an empty fixture, machine a part twice, or inspect an unmachined part.
5. Never deliver a part to OUT that has not been machined and inspected.

## Conditions

The verifier runs your program under 5 conditions. Device parameters, timings and the
sequence of work vary inside these ranges:

- 4 to 6 parts in any order of types. The time limit is about 25 s per part (100 to 165 s): parts must be worked in parallel, as one part at a time through every step does not finish in time.
- Robot 0.8 to 1.2 m/s; machine cycles 6 to 12 s; inspection 2 to 4 s; infeed 1 to 2 s.

A run passes only if every condition reaches the completion condition with no safety violation.
