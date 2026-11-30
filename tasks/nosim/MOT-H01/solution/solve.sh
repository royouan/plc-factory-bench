#!/bin/bash
cat > /app/program.st <<'STEOF'
PROGRAM TwoHoists
VAR
  state : INT := 0;
  after : INT;                  (* state to continue with after a move *)
  tgt : INT;                    (* 0 HOME, 1 P1, 2 P2, 3 OUT *)
  lastPos : INT := 0;
  fwd : BOOL;
  atTgt : BOOL;
  hk : INT;                     (* hoist being served: 1 or 2 *)
  q : ARRAY[0..7] OF INT; qh, qt : INT;
  e1, e2 : R_TRIG;
  idleT : TON;
  gripT : TON;
  hoistsUp : BOOL;
END_VAR

(* where the shuttle last was *)
IF X0 THEN lastPos := 0; ELSIF X1 THEN lastPos := 1; ELSIF X2 THEN lastPos := 2; ELSIF X3 THEN lastPos := 3; END_IF;
(* queue requests in the order they come *)
e1(CLK := X7); e2(CLK := X10);
IF e1.Q THEN q[qt] := 1; qt := (qt + 1) MOD 8; END_IF;
IF e2.Q THEN q[qt] := 2; qt := (qt + 1) MOD 8; END_IF;
idleT(IN := NOT Y0 AND NOT Y1, PT := T#400ms);
hoistsUp := X5 AND X8;

CASE state OF
  0: (* idle: next request, or park at HOME when all work is done *)
    Y0 := FALSE; Y1 := FALSE;
    IF qh <> qt THEN
      hk := q[qh]; qh := (qh + 1) MOD 8;
      tgt := hk; after := 20; state := 100;
    ELSIF D1 = 0 AND D2 = 0 AND NOT X7 AND NOT X10 AND NOT X4 AND NOT X0 THEN
      tgt := 0; after := 0; state := 100;
    END_IF;

  20: (* lower the hoist onto the shuttle *)
    IF hk = 1 THEN Y2 := TRUE; IF X6 THEN Y2 := FALSE; state := 21; END_IF;
    ELSE Y4 := TRUE; IF X9 THEN Y4 := FALSE; state := 21; END_IF; END_IF;
  21: (* open the gripper until the part is on the shuttle *)
    IF hk = 1 THEN Y6 := TRUE; ELSE Y7 := TRUE; END_IF;
    IF X4 THEN state := 22; END_IF;
  22: (* close the gripper *)
    Y6 := FALSE; Y7 := FALSE;
    gripT(IN := TRUE, PT := T#300ms);
    IF gripT.Q THEN gripT(IN := FALSE); state := 23; END_IF;
  23: (* raise the hoist clear *)
    IF hk = 1 THEN Y3 := TRUE; IF X5 THEN Y3 := FALSE; state := 30; END_IF;
    ELSE Y5 := TRUE; IF X8 THEN Y5 := FALSE; state := 30; END_IF; END_IF;
  30: (* carry the part to OUT *)
    tgt := 3; after := 31; state := 100;
  31: (* wait for the unloader *)
    Y0 := FALSE; Y1 := FALSE;
    IF NOT X4 AND NOT X11 THEN state := 0; END_IF;

  100: (* move: start only with hoists up, unloader idle, drive settled *)
    atTgt := (tgt = 0 AND X0) OR (tgt = 1 AND X1) OR (tgt = 2 AND X2) OR (tgt = 3 AND X3);
    IF atTgt THEN
      state := 102;
    ELSIF hoistsUp AND NOT X11 AND idleT.Q THEN
      fwd := tgt > lastPos;
      state := 101;
    END_IF;
  101:
    atTgt := (tgt = 0 AND X0) OR (tgt = 1 AND X1) OR (tgt = 2 AND X2) OR (tgt = 3 AND X3);
    IF atTgt OR NOT hoistsUp THEN
      Y0 := FALSE; Y1 := FALSE; state := 102;
    ELSE
      Y0 := fwd; Y1 := NOT fwd;
    END_IF;
  102: (* wait for rest *)
    Y0 := FALSE; Y1 := FALSE;
    IF X12 THEN state := after; END_IF;
END_CASE;
END_PROGRAM
STEOF
