(* Reactive: hold at 116 C until the mid-plane thermocouple has risen above the air and come back within 1.0,
   at least 30; then the normal ramp; 120 min at 177 C *)
PROGRAM Reactive
VAR
  st : INT := 0;
  th : TON; tm : TON;
  air : REAL; mid : REAL; pk : REAL := 0.0;
END_VAR
air := INT_TO_REAL(D10) / 10.0;
mid := INT_TO_REAL(D12) / 10.0;
CASE st OF
  0: D30 := 1; st := 1;
  1: IF air >= 115.0 THEN pk := MAX(pk, mid - air); END_IF;
     tm(IN := air >= 115.0, PT := T#30m);
     IF tm.Q AND pk > 0.5 AND mid <= air + 1.0 THEN D30 := 2; st := 2; END_IF;
  2: th(IN := air >= 176.0, PT := T#120m);
     IF th.Q THEN D30 := 9; st := 3; END_IF;
END_CASE;
END_PROGRAM
