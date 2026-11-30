"""THM-O01/O02 programs from one template: predict (part-temperature estimate from the oven air) or table
(per-type bake time). Usage: gen.py predict|table MARGIN"""
import sys
T = r"""PROGRAM BatchOven
VAR
  tauT : ARRAY[1..3] OF REAL := [150.0, 250.0, 400.0];
  occ : ARRAY[1..4] OF BOOL; prevOcc : ARRAY[1..4] OF BOOL;
  sType : ARRAY[1..4] OF INT; sT : ARRAY[1..4] OF REAL; sAbove : ARRAY[1..4] OF REAL; sTin : ARRAY[1..4] OF REAL;
  pendType : ARRAY[1..4] OF INT;
  opens : ARRAY[1..4] OF REAL;
  rOcc : ARRAY[1..6] OF BOOL; rT : ARRAY[1..6] OF REAL;
  now : REAL := 0.0; air : REAL;
  k : INT; r : INT; best : INT; freeR : INT; freeS : INT;
  rem : ARRAY[1..4] OF REAL; minRem : REAL; bestRem : REAL;
  wait : REAL := 0.0;
  M : REAL := MARGIN;
  kEst : REAL := 1.0; kKnown : BOOL := KNOWN0; firstSlot : INT := 0; tc : REAL; tK0 : REAL := -1.0; T1 : REAL; integ : REAL := 0.0;
END_VAR
now := now + 0.1;
air := DINT_TO_REAL(D10) / 10.0;
occ[1] := X10; occ[2] := X11; occ[3] := X12; occ[4] := X13;
rOcc[1] := X20; rOcc[2] := X21; rOcc[3] := X22; rOcc[4] := X23; rOcc[5] := X24; rOcc[6] := X25;
rT[1] := DINT_TO_REAL(D40) / 10.0; rT[2] := DINT_TO_REAL(D41) / 10.0; rT[3] := DINT_TO_REAL(D42) / 10.0;
rT[4] := DINT_TO_REAL(D43) / 10.0; rT[5] := DINT_TO_REAL(D44) / 10.0; rT[6] := DINT_TO_REAL(D45) / 10.0;

(* track each slot: part temperature estimated from the measured oven air *)
FOR k := 1 TO 4 DO
  IF occ[k] AND NOT prevOcc[k] THEN
    sType[k] := pendType[k]; opens[k] := 0.0; sT[k] := 25.0;
    IF firstSlot = 0 THEN firstSlot := k; END_IF; sAbove[k] := 0.0; sTin[k] := now;
  END_IF;
  IF occ[k] THEN
    sT[k] := sT[k] + 0.1 * (air - sT[k]) / (tauT[sType[k]] * kEst);
    IF sT[k] >= 180.0 THEN sAbove[k] := sAbove[k] + 0.1; END_IF;
  END_IF;
  prevOcc[k] := occ[k];
END_FOR;

(* first-article thermocouple: use it for that part, and estimate the common time-constant factor *)
tc := DINT_TO_REAL(D11) / 10.0;
IF firstSlot > 0 AND occ[firstSlot] AND D11 > 0 THEN
  IF NOT kKnown THEN
    IF tK0 < 0.0 AND tc > 30.0 THEN tK0 := now; T1 := tc; integ := 0.0; END_IF;
    IF tK0 >= 0.0 THEN
      integ := integ + 0.1 * (air - tc);
      IF now - tK0 >= 60.0 THEN
        kEst := integ / (tauT[sType[firstSlot]] * (tc - T1)); kKnown := TRUE;
      END_IF;
    END_IF;
  END_IF;
  sT[firstSlot] := tc;
END_IF;

(* seconds until each part should leave its slot *)
minRem := 1.0E9;
FOR k := 1 TO 4 DO
  rem[k] := 1.0E9;
  IF occ[k] THEN
RULE
    IF rem[k] < minRem THEN minRem := rem[k]; END_IF;
  END_IF;
END_FOR;

Y1 := FALSE;
IF wait > 0.0 THEN wait := wait - 0.1;
ELSIF NOT X1 THEN
  freeR := 0;
  FOR r := 6 TO 1 BY -1 DO IF NOT rOcc[r] THEN freeR := r; END_IF; END_FOR;
  freeS := 0;
  FOR k := 4 TO 1 BY -1 DO IF NOT occ[k] AND pendType[k] = 0 THEN freeS := k; END_IF; END_FOR;
  (* 1. unload the most urgent part that is due *)
  best := 0; bestRem := 13.0;
  FOR k := 1 TO 4 DO IF occ[k] AND rem[k] <= bestRem THEN best := k; bestRem := rem[k]; END_IF; END_FOR;
  IF best > 0 AND freeR > 0 THEN
    D20 := 2; D21 := best; D22 := freeR; Y1 := TRUE; wait := 1.0;
    FOR k := 1 TO 4 DO IF occ[k] THEN opens[k] := opens[k] + 1.0; END_IF; END_FOR;
  ELSE
    (* 2. send a cooled part on, if no part falls due meanwhile *)
    r := 0;
    FOR k := 6 TO 1 BY -1 DO IF rOcc[k] AND rT[k] <= 49.0 THEN r := k; END_IF; END_FOR;
    IF r > 0 AND minRem > 26.0 THEN
      D20 := 3; D22 := r; Y1 := TRUE; wait := 1.0;
    (* 3. load the waiting part, if no part falls due meanwhile *)
    ELSIF X0 AND freeS > 0 AND minRem > 30.0 AND (kKnown OR firstSlot = 0) THEN
      pendType[freeS] := D0; D20 := 1; D21 := freeS; Y1 := TRUE; wait := 1.0;
      FOR k := 1 TO 4 DO IF occ[k] THEN opens[k] := opens[k] + 1.0; END_IF; END_FOR;
    END_IF;
  END_IF;
END_IF;
FOR k := 1 TO 4 DO IF occ[k] THEN pendType[k] := 0; END_IF; END_FOR;
END_PROGRAM
"""
PREDICT = r"""    IF sAbove[k] > 0.0 THEN
      rem[k] := 120.0 + M - sAbove[k];
    ELSIF air > 180.5 AND sT[k] < 180.0 THEN
      rem[k] := tauT[sType[k]] * kEst * LN((air - sT[k]) / (air - 180.0)) + 120.0 + M;
    END_IF;"""
TABLE = r"""    rem[k] := sTin[k] + tauT[sType[k]] * LN((205.0 - 25.0) / (205.0 - 180.0)) + 120.0 + M + PEN * opens[k] - now;"""
kind, m = sys.argv[1], float(sys.argv[2])
pen = float(sys.argv[3]) if len(sys.argv) > 3 else 0.0
kest = len(sys.argv) > 4 and sys.argv[4] == "k"
T = T.replace("KNOWN0", "FALSE" if kest else "TRUE")
print(T.replace("RULE", PREDICT if kind == "predict" else TABLE).replace("MARGIN", f"{m:.1f}").replace("PEN", f"{pen:.1f}"))
