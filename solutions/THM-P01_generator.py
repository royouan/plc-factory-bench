"""Generate THM-P01 reference / baselines from one template."""
import sys
TEMPLATE = r"""PROGRAM RollingChangeover
VAR
  rA : ARRAY[1..11] OF REAL := [100.0,130.0,160.0,180.0,215.0,215.0,215.0,215.0,215.0,215.0,230.0];
  rB : ARRAY[1..11] OF REAL := [145.0,155.0,155.0,170.0,175.0,175.0,185.0,190.0,190.0,270.0,265.0];
  sp : ARRAY[1..11] OF REAL;
  zr : ARRAY[1..11] OF DINT;
  tf : ARRAY[1..11] OF REAL;          (* filtered zone temperature *)
  t0 : ARRAY[1..11] OF REAL;          (* filtered temperature when the zone was switched *)
  tc : ARRAY[1..11] OF REAL;          (* time the zone was switched *)
  sw : ARRAY[1..11] OF BOOL;          (* zone already on the new recipe *)
  now : REAL := 0.0;
  cur : INT := 0;                     (* recipe now on the oven *)
  nxt : INT := 0;                     (* recipe being switched to, 0 = none *)
  tLast : REAL := -1000.0;            (* time the last board was set down *)
  tLastOld : REAL := 0.0;
  k : INT;
  v : REAL := 13.3333;                (* mm/s *)
  ok : BOOL;
  T : REAL; S : REAL; el : REAL; rate : REAL; tau : REAL; need : REAL; offs : REAL;
  init : BOOL := FALSE;
  prevX0 : BOOL;
END_VAR

now := now + 0.01;
  zr[1] := D10;
  zr[2] := D11;
  zr[3] := D12;
  zr[4] := D13;
  zr[5] := D14;
  zr[6] := D15;
  zr[7] := D16;
  zr[8] := D17;
  zr[9] := D18;
  zr[10] := D19;
  zr[11] := D20;
FOR k := 1 TO 11 DO
  T := DINT_TO_REAL(zr[k]) / 10.0;
  IF NOT init THEN tf[k] := T; ELSE tf[k] := tf[k] + (T - tf[k]) * 0.01 / 3.0; END_IF;
END_FOR;

IF NOT init THEN
  init := TRUE;
  (* recipe on the oven: the one whose set-points match the zone air *)
  IF ABS(tf[10] - rA[10]) < ABS(tf[10] - rB[10]) THEN cur := 1; ELSE cur := 2; END_IF;
  FOR k := 1 TO 11 DO
    IF cur = 1 THEN sp[k] := rA[k]; ELSE sp[k] := rB[k]; END_IF;
  END_FOR;
END_IF;

(* a board of the other paste is presented: start a changeover *)
IF X0 AND nxt = 0 AND D0 <> cur AND D0 > 0 THEN
  nxt := D0;
  tLastOld := tLast;
  FOR k := 1 TO 11 DO sw[k] := FALSE; END_FOR;
END_IF;

ok := FALSE;
IF nxt <> 0 THEN
  FOR k := 1 TO 11 DO
    IF NOT sw[k] THEN
      (* switch zone k once the last old board's centre has left it, plus SWITCH_MARGIN s *)
      IF now - tLastOld >= (250.0 + 413.6 * INT_TO_REAL(k)) / v + SWITCH_MARGIN THEN
        sw[k] := TRUE; tc[k] := now; t0[k] := tf[k];
        IF nxt = 1 THEN sp[k] := rA[k]; ELSE sp[k] := rB[k]; END_IF;
      END_IF;
    END_IF;
  END_FOR;
  ok := TRUE;
  FOR k := 1 TO 11 DO
    IF NOT sw[k] THEN ok := FALSE; END_IF;
  END_FOR;
  IF ok THEN
ADMIT_RULE
  END_IF;
  IF ok THEN cur := nxt; nxt := 0; END_IF;
END_IF;

D30 := REAL_TO_DINT(sp[1]);
D31 := REAL_TO_DINT(sp[2]);
D32 := REAL_TO_DINT(sp[3]);
D33 := REAL_TO_DINT(sp[4]);
D34 := REAL_TO_DINT(sp[5]);
D35 := REAL_TO_DINT(sp[6]);
D36 := REAL_TO_DINT(sp[7]);
D37 := REAL_TO_DINT(sp[8]);
D38 := REAL_TO_DINT(sp[9]);
D39 := REAL_TO_DINT(sp[10]);
D40 := REAL_TO_DINT(sp[11]);

(* admit the presented board if it is for the recipe on the oven and the gap is free *)
Y0 := X0 AND nxt = 0 AND D0 = cur AND (now - tLast) >= 19.5;
IF Y0 THEN tLast := now; END_IF;
END_PROGRAM
"""

PREDICT = r"""    (* predictive: each zone only has to be ready when a board entering now reaches it *)
    FOR k := 1 TO 11 DO
      S := sp[k]; T := tf[k]; el := now - tc[k];
      offs := (250.0 + 413.6 * INT_TO_REAL(k - 1)) / v;     (* s until the board's centre enters zone k *)
      IF ABS(T - S) > BAND THEN
        IF el < 40.0 THEN
          ok := FALSE;                                      (* not enough data to estimate the zone yet *)
        ELSIF T > S THEN
          tau := el / LN((t0[k] - 25.0) / (T - 25.0));     (* passive cooling toward 25 C *)
          need := tau * LN((T - 25.0) / (S + BAND - 25.0));
          IF need > offs THEN ok := FALSE; END_IF;
        ELSE
          rate := (T - t0[k]) / el;                         (* power-limited heating *)
          need := (S - BAND - T) / rate;
          IF need > offs THEN ok := FALSE; END_IF;
        END_IF;
      END_IF;
    END_FOR;"""

REACT = r"""    (* reactive: wait until every zone is in tolerance now *)
    FOR k := 1 TO 11 DO
      IF ABS(tf[k] - sp[k]) > BAND THEN ok := FALSE; END_IF;
    END_FOR;"""

FIXED = r"""    (* fixed timer: a fixed wait after the last old board went in *)
    IF now - tLastOld < FIXED_WAIT THEN ok := FALSE; END_IF;"""

def make(kind, band=3.0, margin=0.0, wait=600.0):
    rule = {"predict": PREDICT, "react": REACT, "fixed": FIXED}[kind]
    s = TEMPLATE.replace("ADMIT_RULE", rule).replace("SWITCH_MARGIN", f"{margin:.1f}")
    return s.replace("BAND", f"{band:.1f}").replace("FIXED_WAIT", f"{wait:.1f}")

if __name__ == "__main__":
    print(make(sys.argv[1], *(float(x) for x in sys.argv[2:])))
