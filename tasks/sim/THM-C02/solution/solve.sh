#!/bin/bash
cat > /app/program.st <<'STEOF'
(* Qualified recipe table: worst-case hold at 116 C per thickness (over the unknown coupling and prepreg
   state), gentle ramp, then 30m at 177 C *)
PROGRAM CureTable
VAR
  st : INT := 0;
  th : TON; tf : TON;
  air : REAL; thick : INT; holdS : DINT;
END_VAR
air := INT_TO_REAL(D10) / 10.0;
thick := D13;
IF thick <= 30 THEN holdS := 0;
ELSIF thick <= 35 THEN holdS := 1200;
ELSIF thick <= 40 THEN holdS := 2400;
ELSIF thick <= 45 THEN holdS := 3600;
ELSIF thick <= 50 THEN holdS := 4800;
ELSIF thick <= 55 THEN holdS := 6000;
ELSIF thick <= 60 THEN holdS := 6600;
ELSE holdS := 7800;
END_IF;
CASE st OF
  0: D30 := 1; st := 1;
  1: th(IN := air >= 115.0, PT := DINT_TO_TIME(holdS * 1000));
     IF th.Q THEN D30 := 3; st := 2; END_IF;
  2: tf(IN := air >= 176.0, PT := T#30m);
     IF tf.Q THEN D30 := 9; st := 3; END_IF;
END_CASE;
END_PROGRAM
STEOF
