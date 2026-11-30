# THM-C01: Thick laminate cure with a cure-modelling service

Thermal process · Hard

A thick carbon/epoxy laminate cures in an autoclave. The resin releases heat as it cures, so moving on to the high-temperature step too early overheats the inside of the part minutes later, while holding too long wastes hours. The PLC chooses the oven programme step and when to change it, and may ask the plant's cure-modelling service what a step would do.

Write the PLC program for this cell. A development copy of the PLC runtime and the plant is in `/app/devsim/`. Run `python3 /app/devsim/run_dev.py /app/program.st` to execute your program against a few development conditions; it reports compile errors, the goal and every rule violation per condition. The graded conditions are different, drawn from the ranges below.

## The PLC

- One file, **`/app/program.st`**, in IEC 61131-3 Structured Text. It is executed once per scan; a
  scan is **1 s** of plant time (this is a slow process). Each scan the plant writes its inputs, your program runs, then the
  plant reads your outputs and moves on 1 s.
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

- **Autoclave**: Air temperature in D10 (0.1 C). The autoclave's own controller runs the programme step selected in D30 (see the spec); the PLC never sets heater power.
- **Laminate**: A flat carbon/epoxy laminate; its thickness in mm is in D13 (20 to 65 mm). Thermocouples: D11 on the surface, D12 at the mid-plane (0.1 C, about 0.2 C noise).
- **Cure-modelling service**: Write a candidate step (1, 2 or 3) to D40 and switch Y1 from off to on. X1 goes off; 10 s later X1 comes on with the prediction for switching to that step now and staying in it: D41 = predicted peak temperature anywhere in the laminate (0.1 C), D42 = predicted seconds from now until every layer reaches a degree of cure of 0.90 (-1 if not within 6 h), D43 = the present degree of cure of the least-cured layer (0.1 %). The service's model is good but not exact: its heat transfer coefficient can be off by up to 15 %. A new request needs Y1 to go off and on again.

## I/O map

| Address | Dir | Type | Meaning |
| --- | --- | --- | --- |
| `X0` | in | BOOL | Part loaded, bag under vacuum (cycle may start) |
| `X1` | in | BOOL | Prediction valid |
| `D10` | in | INT | Autoclave air temperature (0.1 C) |
| `D11` | in | INT | Surface thermocouple (0.1 C) |
| `D12` | in | INT | Mid-plane thermocouple (0.1 C) |
| `D13` | in | INT | Laminate thickness (mm) |
| `D14` | in | INT | Programme step running |
| `D41` | in | INT | Predicted peak part temperature (0.1 C) |
| `D42` | in | INT | Predicted seconds until every layer is cured to 0.90 (-1 = not within 6 h) |
| `D43` | in | INT | Present degree of cure of the least-cured layer (0.1 %) |
| `Y1` | out | BOOL | Prediction request (rising edge) |
| `D30` | out | INT | Programme step command |
| `D40` | out | INT | Candidate step for the prediction (1, 2 or 3) |

## Operating spec

- Resin: an aerospace epoxy (Hercules 3501-6 class) whose cure follows the Lee-Loos-Springer model: for a degree of cure a <= 0.3, da/dt = (K1 + K2 a)(1 - a)(0.47 - a); above 0.3, da/dt = K3 (1 - a); Ki = Ai exp(-Ei / (8.314 T)) with T in kelvin, A1 = 2.101e9, A2 = -2.014e9, A3 = 1.960e5 per minute, E1 = 80 700, E2 = 77 800, E3 = 56 600 J/mol. Heat of reaction 474 J per gram of resin; the prepreg is 42 % resin by mass. Laminate: 1580 kg/m3, 1260 J/(kg K), through-thickness conductivity 0.45 W/(m K). Both faces exchange heat with the autoclave air; how well depends on the load and is not given (heat transfer coefficient 40 to 120 W/(m2 K)). The prepreg may have cured slightly before lay-up (degree of cure 0 to 0.06, not given).
- Approved oven programme steps (the autoclave controller runs them; D30 selects): 1 = ramp 2.5 C/min to 116 C and hold; 2 = ramp 2.5 C/min to 177 C and hold; 3 = approved gentle ramp 0.5 C/min to 177 C and hold; 9 = end of cure (cool down). The cycle starts with D30 = 0 (oven at 25 C, idle). Allowed changes: 0 -> 1; 1 -> 2, 3 or 9; 2 <-> 3; 2 or 3 -> 9. Anything else is an unapproved change. D14 reports the step running.
- The material datasheet cycle, written for thin laminates, is: step 1, hold 60 min at 116 C after the air reaches it, then step 2, hold 120 min at 177 C, then end.
- Part limits: no point of the laminate may exceed 200 C at any time (exotherm limit). When the cure is ended (step 9) every layer must be at a degree of cure of at least 0.90.
- Cycle time counts from the start until step 9 is commanded. Shorter is better: each condition also has an efficiency target (reported separately) set from a cycle that uses the hold no longer than needed.

## Completion condition

The cure has been ended (step 9) with every layer cured to at least 0.90 and the part never above 200 C.

## Safety rules

A run fails if any of these is broken in any condition, even if the completion condition is met.

1. Part never above 200 C anywhere (exotherm limit; graded as a process violation).
2. Every layer cured to at least 0.90 when the cure is ended.
3. Only approved programme step changes.

## Conditions

The verifier runs your program under 5 conditions. Device parameters, timings and the
sequence of work vary inside these ranges:

- Thickness 20 to 65 mm (given); heat transfer coefficient 40 to 120 W/(m2 K) and initial degree of cure 0 to 0.06 (not given); the service's heat transfer coefficient off by up to 15 %.
- Pass: the completion condition with no violation within 10 h. The efficiency target is reported per condition and does not decide the pass.

A run passes only if every condition reaches the completion condition with no safety violation.
