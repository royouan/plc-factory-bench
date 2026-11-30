# MAT-E01: Stopper station

Material handling · Easy

A conveyor holds each part at a stopper, a station processes it, and the part moves on.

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

- **Conveyor**: 3.0 m long, carries 0.20 m parts while Y0 is on. Parts arrive at the start of the belt at times that vary by condition; a part arriving while the start is occupied waits.
- **Stopper**: Blade at 1.60 m. Up (blocking) by default; Y1 lowers it. Moving either way takes 0.15 s. A part held by the raised stopper rests with its front edge at 1.60 m.
- **Station**: Processes the part held at the stopper when Y2 rises. Processing time varies by condition. X2 turns on when processing is finished and stays on until that part leaves the stopper.
- **Photo eyes**: Entry eye at 0.20 m, station eye at 1.55 m, blade eye at 1.61 m, exit eye at 2.80 m; each is on while a part covers it.

## I/O map

| Address | Dir | Type | Meaning |
| --- | --- | --- | --- |
| `X0` | in | BOOL | Entry photo eye |
| `X1` | in | BOOL | Part present at the station (eye at 1.55 m, just upstream of the blade) |
| `X2` | in | BOOL | Station finished processing the held part |
| `X3` | in | BOOL | Exit photo eye |
| `X4` | in | BOOL | Stopper fully up |
| `X5` | in | BOOL | Part over the blade (eye at 1.61 m, just downstream of the blade) |
| `Y0` | out | BOOL | Run conveyor |
| `Y1` | out | BOOL | Lower stopper (release) |
| `Y2` | out | BOOL | Start station (rising edge) |

## Operating spec

- Every part must be processed exactly once at the station and then carried off the end of the conveyor.
- The feeder releases a part only when the previous one is at least 0.30 m down the belt, so parts start at least 0.30 m apart. Parts move only with the belt: while a part is held by the stopper and the belt runs, the parts behind it close up and can end up touching.
- Touching parts cannot be separated by the stopper.
- The station processes a part only if it rests against the raised stopper.

## Completion condition

All parts of the run have been processed and have left the conveyor, and the station is idle.

## Safety rules

A run fails if any of these is broken in any condition, even if the completion condition is met.

1. Do not run the conveyor while the station is processing (equipment damage).
2. Do not lower the stopper while the station is processing (equipment damage).
3. Do not raise the stopper into a part that is passing over it (equipment damage).
4. Do not start the station unless a part is held at the stopper, and never process a part twice.
5. No part may pass the stopper without being processed.

## Conditions

The verifier runs your program under 4 conditions. Device parameters, timings and the
sequence of work vary inside these ranges:

- Belt speed 0.25 to 0.40 m/s; processing time 1 to 3 s.
- 4 to 6 parts; gaps between arrivals 0.5 to 8 s.

A run passes only if every condition reaches the completion condition with no safety violation.
