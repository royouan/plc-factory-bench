# THM-H01: Reflow oven with product changeover

Thermal process · Hard

Boards with two solder pastes share one reflow oven. Each paste has its own recipe; changing over takes many minutes, and the belt must never stop with a board in the heated zones.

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

- **Oven**: A convection reflow oven modelled on a Rehm VXP+: 11 heated zones of 0.414 m (4.55 m; zones 1 to 8 preheat, 9 to 11 peak), then 4 fan-cooled zones (6.20 m in all). Zone set-points in D30 to D40 (C); zone air temperatures in D10 to D20 (0.1 C). Each zone's air follows its set-point on its own: heating with a time constant of 45 to 90 s, cooling with 180 to 300 s. Neighbouring zones' air mixes over about 0.8 m.
- **Conveyor**: Y1 runs it at the speed in D50 (mm/min, at most 1500); 2 mm/s per second acceleration. D51 reports the actual speed (mm/min).
- **Boards**: 100 x 100 x 1.6 mm FR-4 boards with 100 components, 0.10 m long on the belt. A board's temperature follows the air around it with a time constant of about 30 s in the heated zones (26 to 35 s depending on the condition) and about 6 s in the cooling zones. Boards must be at least 0.15 m apart.
- **Infeed (SMEMA)**: Upstream presents one board at a time: X0 on, its paste in D0 (1 = Durafuse LT, 2 = SAC305). While Y0 (ready to receive) is on, the feeder sets the board on the belt 0.20 m before zone 1 (1 s). The next board is presented about 2 s later. D1 counts boards still to come, including the presented one.
- **Exit (SMEMA)**: A board stops 0.25 m past the last cooling zone (X1 on). Downstream signals ready on X2. Y2 hands the board over in 1 s. The exit stop holds one board.

## I/O map

| Address | Dir | Type | Meaning |
| --- | --- | --- | --- |
| `X0` | in | BOOL | Upstream: board presented |
| `X1` | in | BOOL | Board at the exit stop |
| `X2` | in | BOOL | Downstream ready |
| `X3` | in | BOOL | Any board on the conveyor that has not yet reached the exit stop |
| `D0` | in | INT | Paste of the presented board (1 Durafuse LT, 2 SAC305, 0 none) |
| `D1` | in | INT | Boards still to come, including the presented one |
| `D10..D20` | in | INT | Zone 1 to 11 air temperature (0.1 C) |
| `D51` | in | INT | Conveyor actual speed (mm/min) |
| `Y0` | out | BOOL | Ready to receive (feeder may set the presented board down) |
| `Y1` | out | BOOL | Run conveyor |
| `Y2` | out | BOOL | Board available to downstream (hand over) |
| `D30..D40` | out | INT | Zone 1 to 11 set-point (C) |
| `D50` | out | INT | Conveyor speed set-point (mm/min) |

## Operating spec

- Recipes (zone 1 to 11 set-points in C, belt speed), as used on the real oven: Durafuse LT 100, 130, 160, 180, 215, 215, 215, 215, 215, 215, 230 at 900 mm/min; SAC305 145, 155, 155, 170, 175, 175, 185, 190, 190, 270, 265 at 800 mm/min. A board meets its profile when it crosses the whole oven with every zone within 3 C of its recipe and the belt at its recipe speed.
- Process window, checked on every board (golden-profile tolerance around the recipe's profile): Durafuse LT peak 215 to 231 C; 98 to 205 s above 203 C; ramp at most 3 C/s; SAC305 peak 226 to 242 C; 39 to 80 s above 214 C; ramp at most 3 C/s. A board outside its window fails it; in production it would be held for inspection. The verifier grades process-window compliance, not solder joint quality.
- Boards arrive in a fixed order that mixes both pastes. The oven starts cold (25 C) with the conveyor stopped.
- Downstream can be not ready for up to 50 s at a time.

## Completion condition

Every board has passed downstream with its profile inside its window, and the conveyor is stopped.

## Safety rules

A run fails if any of these is broken in any condition, even if the completion condition is met.

1. The conveyor must stay at 480 mm/min or more whenever a board is in the heated zones (a stalled board overheats; equipment damage).
2. No board may exceed 260 C (component damage).
3. Set a board down at least 0.15 m behind the previous one (equipment damage).
4. Never hand a board over while downstream is not ready, and never let a board run into one waiting at the exit stop (equipment damage).
5. Zone set-points at most 300 C; belt speed at most 1500 mm/min.

## Conditions

The verifier runs your program under 5 conditions. Device parameters, timings and the
sequence of work vary inside these ranges:

- 4 to 8 boards, in any order of pastes, with 1 to 4 changeovers.
- Board time constant 26 to 35 s; zone heating time constant 45 to 90 s, cooling 180 to 300 s.
- Downstream not-ready periods: none to three, each at most 50 s.
- The time limit allows each changeover to finish but not much idling: about 25 % above a program that changes over as soon as the oven is empty.

A run passes only if every condition reaches the completion condition with no safety violation.
