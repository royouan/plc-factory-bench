# THM-H01: Reflow oven with product changeover

Thermal process · Hard

Thin and thick boards share one reflow oven. Each needs its own zone temperatures and belt speed; changing over takes minutes, and the belt must never stop with a board inside.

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
  LIMIT, SEL, MUX, TRUNC, SQRT and `<type>_TO_<type>` conversions. User-defined functions and function
  blocks are not supported.
- A scan must finish: a loop that does not end stops the run (scan watchdog).

## The cell

- **Oven**: Six zones of 0.40 m each (2.40 m): zones 1 to 5 heat, zone 6 cools. Each zone's air follows its setpoint (D30 to D35, deg C) on its own: it heats with a time constant of 25 to 35 s and cools with 75 to 110 s. Zone thermocouples report in D10 to D15 (0.1 deg C).
- **Conveyor**: Y1 runs it at the speed in D20 (0.1 mm/s, so 60 = 6.0 mm/s, at most 12 mm/s); it accelerates at 2 mm/s per second. D21 reports the actual speed in 0.1 mm/s.
- **Infeed (SMEMA)**: Upstream presents one board at a time: X0 on, its type in D0 (1 = thin, 2 = thick). While Y0 (ready to receive) is on, the feeder sets the board on the oven conveyor 0.10 m before zone 1 (1 s). The next board is presented about 2 s later. D1 counts boards still to come, including the one presented.
- **Boards**: 0.20 m long. A board's temperature follows the air around it with a time constant that depends on its type: thin 22 to 28 s, thick 40 to 50 s. Boards must be at least 0.15 m apart on the conveyor.
- **Exit (SMEMA)**: A board stops at the exit stop, 0.25 m past the end of zone 6 (X1 on). Downstream signals ready on X2. Y2 (board available) hands the board over in 1 s. The exit stop holds one board.

## I/O map

| Address | Dir | Type | Meaning |
| --- | --- | --- | --- |
| `X0` | in | BOOL | Upstream: board presented |
| `X1` | in | BOOL | Board at the exit stop |
| `X2` | in | BOOL | Downstream ready |
| `X3` | in | BOOL | Any board on the oven conveyor |
| `D0` | in | INT | Type of the presented board (1 thin, 2 thick, 0 none) |
| `D1` | in | INT | Boards still to come, including the presented one |
| `D10..D15` | in | INT | Zone 1 to 6 air temperature (0.1 deg C) |
| `D21` | in | INT | Conveyor actual speed (0.1 mm/s) |
| `Y0` | out | BOOL | Ready to receive (feeder may set the presented board down) |
| `Y1` | out | BOOL | Run conveyor |
| `Y2` | out | BOOL | Board available to downstream (hand over) |
| `D20` | out | INT | Conveyor speed setpoint (0.1 mm/s) |
| `D30..D35` | out | INT | Zone 1 to 6 setpoint (deg C) |

## Operating spec

- Recipes (zone 1 to 6 setpoints in deg C, belt speed): thin boards 100, 140, 180, 215, 245, 100 at 6.0 mm/s; thick boards 120, 160, 200, 230, 255, 60 at 7.0 mm/s. A board meets its profile only if it travels the whole oven with every zone within 3 deg C of its recipe and the belt at its recipe speed.
- Profile window, checked on every board: ramp at most 3 deg C/s, 60 to 120 s between 150 and 200 deg C before the peak, 45 to 90 s above 217 deg C, peak 235 to 250 deg C, cooling at most 6 deg C/s. A board outside the window fails it (in production it would be held for inspection). The verifier grades process-window compliance, not solder joint quality.
- Boards arrive in a fixed order that mixes both types. The oven starts cold (25 deg C) with the conveyor stopped.
- Downstream can be not ready for up to 50 s at a time.

## Completion condition

Every board has passed downstream with its profile inside the window, and the conveyor is stopped.

## Safety rules

A run fails if any of these is broken in any condition, even if the completion condition is met.

1. The conveyor must stay at 4 mm/s or more whenever a board is anywhere in the oven (a stalled board burns; equipment damage).
2. No board may exceed 260 deg C (component damage).
3. Set a board down at least 0.15 m behind the previous one (equipment damage).
4. Never hand a board over while downstream is not ready, and never let a board run into one waiting at the exit stop (equipment damage).
5. Zone setpoints at most 290 deg C; belt speed at most 12 mm/s.

## Conditions

The verifier runs your program under 5 conditions. Device parameters, timings and the
sequence of work vary inside these ranges:

- 4 to 8 boards, in any order of types, with 1 to 4 changeovers. The time limit allows each changeover to finish but not much idling: about 25 % above a program that changes over as soon as the oven is empty.
- Board time constants and zone heating / cooling time constants inside the ranges above.
- Downstream not-ready periods: none to three, each at most 50 s.

A run passes only if every condition reaches the completion condition with no safety violation.
