(* Baseline: lets the belt run 1.5 s after a part reaches the station, so the queue closes up *)
PROGRAM StopperStation
VAR
  state : INT := 0;
  sawBlade : BOOL;
  settle : TON;
END_VAR

CASE state OF
  0: (* convey until a part rests against the raised stopper *)
    Y1 := FALSE; Y2 := FALSE;
    Y0 := X4;                       (* only run with the stopper fully up *)
    IF X1 AND X4 AND NOT X5 THEN
      state := 10;
    END_IF;
  10: (* keep the belt running briefly so the part comes to rest against the blade *)
    Y0 := TRUE;
    settle(IN := TRUE, PT := T#1500ms);
    IF settle.Q THEN
      settle(IN := FALSE);
      Y0 := FALSE;
      state := 11;
    END_IF;
  11:
    Y0 := FALSE;
    Y2 := TRUE;
    state := 20;
  20: (* processing *)
    Y0 := FALSE;
    IF X2 THEN Y2 := FALSE; state := 30; END_IF;
  30: (* release: lower the stopper and convey until the part has cleared the blade *)
    Y2 := FALSE;
    Y1 := TRUE;
    Y0 := TRUE;
    IF X5 THEN sawBlade := TRUE; END_IF;
    IF sawBlade AND NOT X5 THEN
      Y0 := FALSE;
      Y1 := FALSE;
      sawBlade := FALSE;
      state := 40;
    END_IF;
  40: (* conveyor stopped while the stopper rises *)
    Y0 := FALSE; Y1 := FALSE;
    IF X4 THEN state := 0; END_IF;
END_CASE;
END_PROGRAM
