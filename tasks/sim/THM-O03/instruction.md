# THM-O03: Batch oven with door losses and unknown part lag

Thermal process · Hard

Parts bake in a 4-slot batch oven, then cool on a rack. One robot loads, unloads and sends them on. Every opening of the door cools the oven and the parts inside it, and how fast the parts follow the oven air depends on the day's load and fan setting, which the program is not told.

Write the PLC program for this cell. A development copy of the PLC runtime and the plant is in `/app/devsim/`. Run `python3 /app/devsim/run_dev.py /app/program.st` to execute your program against a few development conditions; it reports compile errors, the goal and every rule violation per condition. The graded conditions are different, drawn from the ranges below.

## The PLC

- One file, **`/app/program.st`**, in IEC 61131-3 Structured Text. It is executed once per scan; a
  scan is **0.1 s** of plant time (this is a slow process). Each scan the plant writes its inputs, your program runs, then the
  plant reads your outputs and moves on 0.1 s.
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

- **Oven**: A batch oven with 4 slots. Its own controller holds the air at 205 C and heats at most 0.6 C/s. Oven air temperature in D10 (0.1 C, about 0.5 C sensor noise). While the door is open the oven loses heat fast: the air falls toward room temperature with a time constant of about 60 s (roughly 3 C/s at 205 C) and the controller then heats it back at up to 0.6 C/s. X10 to X13: slot 1 to 4 holds a part.
- **Parts**: Three part types (D0 of the waiting part: 1, 2 or 3). A part enters at 25 C and its temperature follows the oven air as a first-order lag. The nominal time constants are 150 s (type 1), 250 s (type 2) and 400 s (type 3), but on a given run all of them, and the rack cooling too, are scaled by one common factor between 0.8 and 1.25 that is not given. The part temperature inside the oven is not measured, except as below.
- **First-article thermocouple**: The first part of every run carries a trailing thermocouple: while that part is in the oven, D11 shows its temperature (0.1 C, about 0.3 C noise); otherwise D11 reads 0.
- **Robot**: Runs one job at a time. Write the job to D20 (1 = take the waiting infeed part and put it into slot D21; 2 = take the part out of slot D21 and put it on rack place D22; 3 = take the part on rack place D22 to the outfeed), slots and places counted from 1, then switch Y1 from off to on. X1 is on while a job runs; D2 shows the last job finished. Oven jobs open the door: a load opens it from 6 s to 16 s after the start, an unload from 6 s to 16 s (the part leaves the slot at 13 s and reaches the rack at 22 s). A send takes 12 s. A job the cell cannot do (empty slot, occupied place, robot busy) is refused as unsafe.
- **Cooling rack**: 6 places. X20 to X25: place 1 to 6 holds a part; D40 to D45: its infrared pyrometer (0.1 C). Parts cool in still air.
- **Infeed and outfeed**: X0: a part is waiting at the infeed; D1: parts still to load, including the waiting one. The outfeed always accepts.

## I/O map

| Address | Dir | Type | Meaning |
| --- | --- | --- | --- |
| `X0` | in | BOOL | A part is waiting at the infeed |
| `X1` | in | BOOL | Robot busy |
| `X10..X13` | in | BOOL | Oven slot 1 to 4 occupied |
| `X20..X25` | in | BOOL | Rack place 1 to 6 occupied |
| `D0` | in | INT | Type of the waiting part (1, 2, 3; 0 = none) |
| `D1` | in | INT | Parts still to load, including the waiting one |
| `D2` | in | INT | Last robot job finished (1, 2, 3) |
| `D10` | in | INT | Oven air temperature (0.1 C) |
| `D11` | in | INT | First-article thermocouple (0.1 C; 0 when that part is not in the oven) |
| `D40..D45` | in | INT | Rack place 1 to 6 pyrometer (0.1 C) |
| `Y1` | out | BOOL | Start the robot job (rising edge) |
| `D20` | out | INT | Robot job (1 load, 2 unload, 3 send) |
| `D21` | out | INT | Oven slot for the job (1 to 4) |
| `D22` | out | INT | Rack place for the job (1 to 6) |

## Operating spec

- Bake: every part must spend at least 120 s at 180 C or more inside the oven, and at most 210 s (over-baked beyond that). Time counts while the part's own temperature is at 180 C or more; it is graded when the part leaves its slot.
- A part may go to the outfeed only at 50 C or less (by its pyrometer).
- Parts arrive in a fixed order; all of them must go through.

## Completion condition

Every part has been sent to the outfeed, baked inside its window and cooled.

## Safety rules

A run fails if any of these is broken in any condition, even if the completion condition is met.

1. Never start a robot job the cell cannot do: loading with no waiting part or into an occupied slot, unloading an empty slot or onto an occupied place, sending from an empty place, or starting while the robot is busy.
2. Process rules (bake window, outfeed temperature) are graded the same way: any breach fails the condition.

## Conditions

The verifier runs your program under 5 conditions. Device parameters, timings and the
sequence of work vary inside these ranges:

- 6 to 12 parts of the three types in any order.
- Common time-constant factor 0.8 to 1.25 (not given).
- Time limit 2 h, enough for any sensible schedule; the pass is decided by the process rules.

A run passes only if every condition reaches the completion condition with no safety violation.
