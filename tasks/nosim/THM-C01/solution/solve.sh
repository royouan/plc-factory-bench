#!/bin/bash
cat > /app/program.st <<'STEOF'
(* Reference: ask the cure-modelling service, move on as soon as a step is predicted to stay under the limit *)
PROGRAM CureRef
VAR
  st : INT := 0;
  air : REAL;
  q : INT := 0;          (* 0 idle, 1 request sent, 2 waiting for result *)
  cand : INT := 2;
  tw : TON;
  pk : REAL; acur : REAL;
  MARGIN : REAL := 8.0;
END_VAR
air := INT_TO_REAL(D10) / 10.0;

(* query helper: wait 2 min between queries *)
CASE st OF
  0: D30 := 1; st := 1;
  1: (* intermediate hold: query step 2, then step 3 *)
     tw(IN := air >= 115.0 AND q = 0, PT := T#1m);
     IF tw.Q AND q = 0 THEN D40 := cand; Y1 := TRUE; q := 1; tw(IN := FALSE); END_IF;
     IF q = 1 AND NOT X1 THEN q := 2; END_IF;
     IF q = 2 AND X1 THEN
       Y1 := FALSE; q := 0;
       pk := INT_TO_REAL(D41) / 10.0;
       IF pk <= 200.0 - MARGIN THEN
         D30 := cand; st := 2;
       ELSIF cand = 2 THEN cand := 3;
       ELSE cand := 2;
       END_IF;
     END_IF;
  2: (* final hold: end once every layer is cured *)
     tw(IN := q = 0, PT := T#1m);
     IF tw.Q AND q = 0 THEN D40 := D30; Y1 := TRUE; q := 1; tw(IN := FALSE); END_IF;
     IF q = 1 AND NOT X1 THEN q := 2; END_IF;
     IF q = 2 AND X1 THEN
       Y1 := FALSE; q := 0;
       acur := INT_TO_REAL(D43) / 1000.0;
       IF acur >= 0.905 AND air >= 176.0 THEN D30 := 9; st := 3; END_IF;
     END_IF;
END_CASE;
END_PROGRAM
STEOF
