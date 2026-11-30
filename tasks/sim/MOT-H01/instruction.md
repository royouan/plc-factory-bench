# MOT-H01: Two hoists, one shuttle

Motion control · Hard

Two hoist cells take parts on their own schedule but share one shuttle. Serve both, avoid every collision, and bring every moving fixture home.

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

- **Shuttle**: Runs on a rail with stops HOME (0.0 m), P1 (2.0 m, under hoist 1), P2 (5.0 m, under hoist 2) and OUT (8.0 m). Rail ends at -0.30 m and 8.30 m. Speed varies by condition; with both drive outputs off it brakes within 0.02 m. It carries one part.
- **Hoists**: Hoist 1 above P1, hoist 2 above P2. Each lowers and raises its gripper (2 to 3.5 s per stroke, different per hoist). Below 30 % of its stroke a hoist is inside the shuttle's clearance: within 0.6 m of its stop the shuttle may then be only at rest and exactly at that stop.
- **Grippers**: Closed by default; an output opens it (0.2 s). Each hoist's bay hands it a part at times that vary by condition, but only while the hoist is at the top with its gripper closed and empty. D1 / D2 count the parts each bay has still to hand over.
- **Unloader**: At OUT. When the shuttle rests at OUT with a part and no drive output on, the unloader lifts the part off (0.5 to 1.5 s, X11 on).

## I/O map

| Address | Dir | Type | Meaning |
| --- | --- | --- | --- |
| `X0` | in | BOOL | Shuttle at HOME (within 0.03 m) |
| `X1` | in | BOOL | Shuttle at P1 |
| `X2` | in | BOOL | Shuttle at P2 |
| `X3` | in | BOOL | Shuttle at OUT |
| `X4` | in | BOOL | Part on shuttle |
| `X5` | in | BOOL | Hoist 1 at top |
| `X6` | in | BOOL | Hoist 1 at bottom |
| `X7` | in | BOOL | Hoist 1 holding a part |
| `X8` | in | BOOL | Hoist 2 at top |
| `X9` | in | BOOL | Hoist 2 at bottom |
| `X10` | in | BOOL | Hoist 2 holding a part |
| `X11` | in | BOOL | Unloader busy |
| `X12` | in | BOOL | Shuttle at rest |
| `D1` | in | INT | Parts hoist 1's bay has still to hand over |
| `D2` | in | INT | Parts hoist 2's bay has still to hand over |
| `Y0` | out | BOOL | Shuttle forward (towards OUT) |
| `Y1` | out | BOOL | Shuttle reverse (towards HOME) |
| `Y2` | out | BOOL | Hoist 1 down |
| `Y3` | out | BOOL | Hoist 1 up |
| `Y4` | out | BOOL | Hoist 2 down |
| `Y5` | out | BOOL | Hoist 2 up |
| `Y6` | out | BOOL | Hoist 1 gripper open |
| `Y7` | out | BOOL | Hoist 2 gripper open |

## Operating spec

- A part on a hoist is delivered by bringing the shuttle under that hoist, lowering the hoist to the bottom, opening the gripper (the part transfers to the shuttle), closing the gripper, raising the hoist and taking the shuttle to OUT.
- Requests from the two hoists are independent; both may be waiting at once, and a new one may come while the shuttle is busy.
- The shuttle may start anywhere on the rail at a stop.

## Completion condition

Every part from both bays has been delivered, the shuttle is at rest at HOME, both hoists are at the top with grippers closed, and all outputs are off.

## Safety rules

A run fails if any of these is broken in any condition, even if the completion condition is met.

1. The shuttle must never move within 0.6 m of a hoist that is lowered past 30 % of its stroke, nor be anywhere in that zone except at rest exactly at the stop (equipment damage).
2. Open a gripper that holds a part only at the bottom, over the shuttle at rest, and only if the shuttle is empty (equipment damage).
3. Never move the shuttle while the unloader is lifting a part, and never let it reach a rail end (equipment damage).
4. Never command both directions of the shuttle or of a hoist at once; keep both shuttle outputs off for 0.3 s before reversing.

## Conditions

The verifier runs your program under 6 conditions. Device parameters, timings and the
sequence of work vary inside these ranges:

- Shuttle 0.4 to 0.8 m/s, braking 0.01 to 0.02 m; hoist stroke 1.5 to 3.5 s; unloader 0.5 to 1.5 s.
- 1 to 3 parts per hoist, handed over at any time in the first 60 s; the shuttle starts at HOME, P1, P2 or OUT.

A run passes only if every condition reaches the completion condition with no safety violation.
