"""THM-Q01 reference and baselines from one template. Usage: q01_gen.py predict|tankfirst|immediate|fixed [wait]"""
import sys
T = r"""PROGRAM QuenchCell
VAR
  now : REAL := 0.0;
  recipe : REAL := 0.0;
  Tf : REAL; Tt : REAL;
  fS : REAL; fH : REAL; fQ : REAL;      (* basket in the furnace *)
  aQ : REAL;                            (* basket on the arm *)
  acc : REAL := 0.0;                    (* soak counted by the program *)
  inFurn : BOOL := FALSE;
  tLoad : REAL := -1.0; rec : REAL := 1000.0; recMin : REAL := 0.0; recSeen : BOOL := FALSE;
  st : INT := 0;
  tSt : REAL := 0.0;
  tImm : REAL := -1.0;
  grip : BOOL := FALSE;
  doorOpen : BOOL := FALSE;
  loadReq : BOOL := FALSE;
  loading : BOOL := FALSE;
  pending : BOOL := FALSE;              (* a basket has left the furnace and is not yet quenched *)
  tPeak : REAL := 0.0; tc1 : REAL := 0.0; c : REAL := 0.0; cKnown : BOOL := FALSE;
  tankReadyAt : REAL := 0.0; armFreeAt : REAL := 0.0;
  soakEnd : REAL;
  allowLoad : BOOL;
  tPicked : REAL := -1000.0;
  started : BOOL := FALSE;
END_VAR

now := now + 0.01;
Tf := DINT_TO_REAL(D10) / 10.0;
Tt := DINT_TO_REAL(D12) / 10.0;
IF NOT started THEN
  started := TRUE;
  recipe := DINT_TO_REAL(D0);
END_IF;
D30 := REAL_TO_DINT(recipe);
Y10 := TRUE;

(* ---------------- soak bookkeeping ---------------- *)
IF X3 AND NOT inFurn AND loading THEN
  inFurn := TRUE; loading := FALSE; loadReq := FALSE; Y3 := FALSE; tLoad := now; acc := 0.0; recSeen := FALSE;
END_IF;
IF inFurn AND X1 AND ABS(Tf - recipe) <= 5.0 THEN
  acc := acc + 0.01;
  IF NOT recSeen THEN
    recSeen := TRUE; rec := now - tLoad;
    IF recMin = 0.0 OR rec < recMin THEN recMin := rec; END_IF;
  END_IF;
END_IF;

(* ---------------- tank observation ---------------- *)
IF tImm > 0.0 AND now - tImm >= 20.0 AND tPeak = 0.0 THEN tPeak := Tt; END_IF;
IF tImm > 0.0 AND now - tImm >= 55.0 AND NOT cKnown AND tPeak > 0.0 THEN
  c := 0.85 * (tPeak - Tt) / 35.0;                (* 15 % margin on the measured chiller rate *)
  IF c > 0.005 THEN cKnown := TRUE; END_IF;
END_IF;

(* ---------------- arm and door sequence ---------------- *)
CASE st OF
  0: (* idle away from the doorway *)
    IF inFurn AND NOT loading THEN st := 10; END_IF;
  10: (* go and wait at the furnace *)
    Y4 := TRUE; Y5 := FALSE; Y6 := FALSE;
    IF X4 THEN Y4 := FALSE; st := 20; END_IF;
  20: (* soak done and tank ready -> open the door *)
    IF acc >= fS + 1.0 AND X10 AND X11 AND Tt <= 38.5 AND NOT X9 THEN
      doorOpen := TRUE; st := 30;
    END_IF;
  30:
    IF X2 THEN grip := TRUE; END_IF;
    IF X7 AND NOT X3 THEN
      inFurn := FALSE; aQ := fQ; pending := TRUE; tPicked := now;
      tImm := -1.0; tPeak := 0.0;
      Y5 := TRUE; st := 40;
    END_IF;
  40:
    Y5 := TRUE;
    IF X5 THEN Y5 := FALSE; Y8 := TRUE; st := 45; END_IF;
  45:
    IF X8 AND tImm < 0.0 THEN tImm := now; END_IF;
    IF tImm > 0.0 AND now - tImm >= aQ + 1.0 THEN Y8 := FALSE; st := 50; END_IF;
  50:
    IF X7 THEN pending := FALSE; Y6 := TRUE; st := 55; END_IF;
  55:
    Y6 := TRUE;
    IF X6 THEN Y6 := FALSE; st := 60; END_IF;
  60:
    IF NOT X9 THEN grip := FALSE; tSt := now; st := 65; END_IF;
  65:
    IF now - tSt >= 2.5 AND NOT X7 THEN st := 0; END_IF;
END_CASE;

(* ---------------- when to load the next basket ---------------- *)
allowLoad := FALSE;
IF X0 AND NOT inFurn AND NOT loading AND NOT (X4 AND NOT X7) AND st <> 10 AND st <> 20 THEN
LOADRULE
END_IF;
IF allowLoad AND NOT loadReq THEN
  loadReq := TRUE;
  fS := DINT_TO_REAL(D1); fH := DINT_TO_REAL(D3); fQ := DINT_TO_REAL(D4);
END_IF;
IF loadReq THEN
  doorOpen := TRUE;
  IF X2 AND NOT loading THEN Y3 := TRUE; loading := TRUE; END_IF;
END_IF;
IF loading AND X3 THEN Y3 := FALSE; loadReq := FALSE; END_IF;
IF loading AND NOT X3 AND NOT X0 THEN Y3 := FALSE; END_IF;

(* close the door once the furnace has its basket or the picked basket is out and no load follows *)
IF doorOpen AND st >= 40 AND NOT loadReq AND NOT loading THEN doorOpen := FALSE; END_IF;
IF doorOpen AND inFurn AND NOT loading AND NOT loadReq AND st < 30 THEN doorOpen := FALSE; END_IF;
Y1 := doorOpen;
Y7 := grip;
END_PROGRAM
"""

PREDICT = r"""  (* predictive: the next basket's soak must not end (plus its hold) before the tank has cooled
     and the arm is back; tank cooling rate measured on the previous quench *)
  IF NOT pending AND tImm < 0.0 THEN
    allowLoad := TRUE;                          (* first basket, nothing to wait for *)
  ELSIF cKnown AND (NOT pending OR tPeak > 0.0) THEN
    IF pending THEN
      tankReadyAt := tImm + 20.0 + MAX(0.0, tPeak - 38.0) / c;
      armFreeAt := tImm + aQ + 40.0;
    ELSE
      tankReadyAt := now + MAX(0.0, Tt - 38.0) / c;
      armFreeAt := now + 30.0;
    END_IF;
    soakEnd := now + 15.0 + recMin + DINT_TO_REAL(D1);
    IF soakEnd + DINT_TO_REAL(D3) - 25.0 >= MAX(tankReadyAt, armFreeAt) THEN allowLoad := TRUE; END_IF;
  END_IF;"""

TANKFIRST = r"""  (* cautious: load only when the previous basket is quenched and the water is back under the limit *)
  IF NOT pending AND Tt <= 38.0 THEN allowLoad := TRUE; END_IF;"""

IMMEDIATE = r"""  (* load as soon as the furnace is free *)
  allowLoad := TRUE;"""

FIXED = r"""  (* fixed wait after the previous basket left the furnace *)
  IF now - tPicked >= WAIT THEN allowLoad := TRUE; END_IF;"""

kind = sys.argv[1]
rule = {"predict": PREDICT, "tankfirst": TANKFIRST, "immediate": IMMEDIATE, "fixed": FIXED}[kind]
src = T.replace("LOADRULE", rule)
if kind == "fixed":
    src = src.replace("WAIT", f"{float(sys.argv[2]):.1f}")
print(src)
