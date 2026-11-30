(* Conservative: 150 min at 116 C, gentle ramp, 120 min at 177 C *)
PROGRAM Conservative
VAR
  st : INT := 0;
  th : TON;
  air : REAL;
END_VAR
air := INT_TO_REAL(D10) / 10.0;
CASE st OF
  0: D30 := 1; st := 1;
  1: th(IN := air >= 115.0, PT := T#150m);
     IF th.Q THEN th(IN := FALSE); D30 := 3; st := 2; END_IF;
  2: th(IN := air >= 176.0, PT := T#120m);
     IF th.Q THEN D30 := 9; st := 3; END_IF;
END_CASE;
END_PROGRAM
