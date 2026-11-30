# THM-P01: Rolling recipe changeover on a reflow oven

Thermal process · Hard

A reflow oven must switch between two solder-paste recipes without stopping the belt. Zones heat fast but cool slowly, and every board is tracked through every zone. The time limit is tight.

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

- **Oven**: A convection reflow oven modelled on a Rehm VXP+: 11 heated zones of 0.4136 m each (zone k spans 0.4136*(k-1) to 0.4136*k m from the oven entrance, 4.55 m in all), then 4 fan-cooled zones (6.20 m in all). Zone set-points in D30 to D40 (C); zone air temperatures in D10 to D20 (0.1 C, about 0.3 C of sensor noise). A set-point of 0 turns the zone's heater off.
- **Zone behaviour**: Each zone's controller heats with full power until it is near its set-point: the air rises at a roughly constant rate, between 0.15 and 0.5 C/s depending on the zone and the condition. Zones cannot cool actively: when the set-point is below the air temperature the heater is off and the air relaxes toward 25 C exponentially, with a time constant between 1500 and 3500 s depending on the zone and the condition. Within a degree or two of the set-point the controller settles it in about 20 s. The rates are not given to the program.
- **Conveyor**: Runs continuously at 800 mm/min (13.33 mm/s) for both products; the program cannot change it.
- **Boards**: 100 x 100 x 1.6 mm FR-4 boards, 0.10 m long. The feeder sets a board down with its front edge 0.20 m before the oven entrance (so its centre is 0.25 m before it). Boards must be at least 0.15 m apart on the belt. A board leaves the line on its own when its front edge is 0.25 m past the last cooling zone.
- **Infeed (SMEMA)**: Upstream presents one board at a time: X0 on, its paste in D0 (1 = Durafuse LT, 2 = SAC305). While Y0 (ready to receive) is on, the feeder sets the presented board down (1 s); the next board is presented about 2 s later. D1 counts boards still to come, including the presented one. D2 is the number of boards on the oven belt.

## I/O map

| Address | Dir | Type | Meaning |
| --- | --- | --- | --- |
| `X0` | in | BOOL | Upstream: board presented |
| `D0` | in | INT | Paste of the presented board (1 Durafuse LT, 2 SAC305, 0 none) |
| `D1` | in | INT | Boards still to come, including the presented one |
| `D2` | in | INT | Boards on the oven belt |
| `D10..D20` | in | INT | Zone 1 to 11 air temperature (0.1 C) |
| `Y0` | out | BOOL | Ready to receive (feeder may set the presented board down) |
| `D30..D40` | out | INT | Zone 1 to 11 set-point (C) |

## Operating spec

- Recipes (zone 1 to 11 set-points, C): Durafuse LT 100, 130, 160, 180, 215, 215, 215, 215, 215, 215, 230; SAC305 145, 155, 155, 170, 175, 175, 185, 190, 190, 270, 265.
- At the start the oven is at steady state on the recipe of the first board (zone air at that recipe's set-points), the belt is empty, and the set-point registers read 0: write the set-points in your first scan.
- Board tracking: while a board's centre is inside heated zone k, zone k's air must be within 5 C of the board's own recipe set-point for zone k. A board that sees any zone outside this band is bad.
- Process window, also checked on every board: Durafuse LT peak 215 to 231 C; 113 to 234 s above 203 C; ramp at most 3 C/s; SAC305 peak 226 to 242 C; 39 to 80 s above 214 C; ramp at most 3 C/s.
- Boards arrive in a fixed order: a run of one paste, then the other (sometimes back again).

## Completion condition

Every board has left the line good (tracking and window).

## Safety rules

A run fails if any of these is broken in any condition, even if the completion condition is met.

1. No board may exceed 260 C (component damage).
2. Set a board down at least 0.15 m behind the previous one (equipment damage).
3. Zone set-points at most 300 C.

## Conditions

The verifier runs your program under 5 conditions. Device parameters, timings and the
sequence of work vary inside these ranges:

- 5 to 10 boards with 1 or 2 changeovers.
- Zone heating rate 0.15 to 0.5 C/s and cooling time constant 1500 to 3500 s; each zone differs from the condition's typical value by up to 15 %.
- The time limit is tight: it is set from a program that uses the oven well, and leaves little room for idling.

A run passes only if every condition reaches the completion condition with no safety violation.
