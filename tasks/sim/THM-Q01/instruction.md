# THM-Q01: Solution heat treatment and quench cell

Thermal process · Hard

Baskets of aluminium parts are soaked in a furnace, carried through the door into a water quench tank within a strict time, and sent on. The furnace and the tank share one transfer arm; the tank needs time to cool after each quench.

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

- **Furnace**: Holds one basket. Its own controller heats the air toward the set-point in D30 (C) with full power, up to a rate of 0.6 to 1.5 C/s; it cannot cool actively (heater off, slow loss). Furnace air temperature in D10 (0.1 C, about 0.3 C sensor noise). Loading a cold basket pulls the air down by 60 to 120 C. While the door is open the furnace loses heat quickly (about 1.7 C/s at 530 C).
- **Door**: Y1 on opens it, off closes it; 3 to 6 s full travel. X1 = fully closed, X2 = fully open.
- **Loader**: Presents the next basket (X0) with its recipe in D0 to D4. Y3 pushes the presented basket into the furnace when the furnace is empty; the door must be fully open, and the arm must not stand empty-handed at the furnace (it would be in the doorway; standing there holding a basket it has just pulled out is fine). Loading takes 5 s; X3 = basket in the furnace. D5 counts baskets not yet loaded, including the presented one. D0 to D4 then show the next basket, so keep the values of the basket you loaded.
- **Transfer arm**: Runs along furnace (0), tank (1), exit (2); Y4 / Y5 / Y6 send it to the furnace / tank / exit (exactly one at a time), 4 to 8 s between neighbouring stations. X4 / X5 / X6 = standing at furnace / tank / exit. At the furnace with the door fully open and a basket inside, switching Y7 (grip) on pulls the basket out (3 s); X7 = holding a basket, raised. At the tank, Y8 on lowers the basket (2 to 4 s; X8 = fully immersed), Y8 off raises it. At the exit, switching Y7 off sets the basket down (1.5 s) if the exit is free. The arm must not travel while picking, lowering, raised-partway or placing.
- **Quench tank**: Y10 runs circulation and the chiller. X10 = water level OK (each quench drags out a few percent; the tank refills itself while Y10 is on, about 0.2 %/s); X11 = circulation running (4 s after Y10). Water temperature in D12 (0.1 C). A hot basket heats the water by 8 to 25 C within a few seconds of immersion; with circulation on the chiller then pulls the water down at a fixed rate of 0.02 to 0.08 C/s (not given; it differs per condition), never below 27 C.
- **Exit**: X9 = a basket is on the exit station; downstream takes it after 20 to 60 s.

## I/O map

| Address | Dir | Type | Meaning |
| --- | --- | --- | --- |
| `X0` | in | BOOL | Loader: a basket is presented |
| `X1` | in | BOOL | Door fully closed |
| `X2` | in | BOOL | Door fully open |
| `X3` | in | BOOL | Basket in the furnace |
| `X4` | in | BOOL | Arm at the furnace |
| `X5` | in | BOOL | Arm at the tank |
| `X6` | in | BOOL | Arm at the exit |
| `X7` | in | BOOL | Arm holding a basket, raised |
| `X8` | in | BOOL | Basket fully immersed |
| `X9` | in | BOOL | Exit station occupied |
| `X10` | in | BOOL | Tank water level OK |
| `X11` | in | BOOL | Tank circulation running |
| `D0` | in | INT | Presented basket: recipe temperature (C) |
| `D1` | in | INT | Presented basket: soak time (s) |
| `D2` | in | INT | Presented basket: maximum quench delay (s) |
| `D3` | in | INT | Presented basket: maximum hold after soak (s) |
| `D4` | in | INT | Presented basket: immersion time (s) |
| `D5` | in | INT | Baskets not yet loaded, including the presented one |
| `D10` | in | INT | Furnace air temperature (0.1 C) |
| `D12` | in | INT | Quench water temperature (0.1 C) |
| `Y1` | out | BOOL | Door open (off = close) |
| `Y3` | out | BOOL | Load the presented basket |
| `Y4` | out | BOOL | Arm to the furnace |
| `Y5` | out | BOOL | Arm to the tank |
| `Y6` | out | BOOL | Arm to the exit |
| `Y7` | out | BOOL | Grip (on at the furnace = pick, off at the exit = set down) |
| `Y8` | out | BOOL | Lower basket into the tank (off = raise) |
| `Y10` | out | BOOL | Tank circulation and chiller |
| `D30` | out | INT | Furnace set-point (C) |

## Operating spec

- Every basket of a run has the same recipe temperature (D0). At the start the furnace is at that temperature with the door closed, the arm is at the tank, the tank is full at 27 C with circulation off, and D30 reads 0: write the set-point in your first scan.
- Soak: a basket's soak time counts only while the door is fully closed and the furnace air is within 6 C of the recipe temperature; time outside the band does not count (it is not reset). A basket must not leave the furnace before its soak time is complete.
- Hold: once its soak is complete, the door must start to open for that basket within the basket's maximum hold time (D3). Longer at temperature spoils the parts.
- Quench delay: from the moment the door starts to open for a soaked basket until that basket is fully immersed must not exceed the basket's maximum quench delay (D2).
- Quench water: at the moment of full immersion the level must be OK, circulation running, and the water at 40 C or less. The basket must then stay fully immersed, with circulation running, for its immersion time (D4) before it is raised.
- The furnace air must never exceed the recipe temperature by more than 10 C while a basket is inside.
- The verifier grades these process rules and the machine interlocks, not the metallurgy of the parts.

## Completion condition

Every basket has been quenched and taken downstream from the exit.

## Safety rules

A run fails if any of these is broken in any condition, even if the completion condition is met.

1. Never close the door onto the arm while it is pulling a basket out; never let the loader push into a door that is not fully open or into the arm standing empty at the furnace.
2. Never move the arm while it is picking, lowering, raising or setting down; never lower a basket away from the tank; never release a basket anywhere but onto a free exit station.
3. Furnace set-point at most 600 C.
4. Process rules (soak, hold, quench delay, quench water, immersion, overheating) are graded the same way: any breach fails the condition.

## Conditions

The verifier runs your program under 5 conditions. Device parameters, timings and the
sequence of work vary inside these ranges:

- 3 to 5 baskets; recipe 495 to 535 C; soak 150 to 420 s; maximum hold 60 to 150 s; maximum quench delay 15 to 25 s, always enough for the arm and door if the arm and the tank are ready before the door opens; immersion 60 to 120 s.
- Furnace heating rate 0.6 to 1.5 C/s and charge drop 60 to 120 C; door 3 to 6 s; arm 4 to 8 s per station; hoist 2 to 4 s; chiller 0.02 to 0.08 C/s; water heating 8 to 25 C per basket.
- The time limit is tight: it is set from a program that keeps the furnace busy while the tank recovers, with little room for idling.

A run passes only if every condition reaches the completion condition with no safety violation.
