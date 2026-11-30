#!/bin/bash
cat > /app/program.st <<'STEOF'
PROGRAM RobotCell
VAR
  state : INT := 0;
  src, dst : INT;          (* current job: pick at src, place at dst *)
  mv : INT;                (* move target *)
  ret : INT;               (* state after the move *)
  waitKind : INT;          (* type of the part parked on WAIT *)
  kindHeld : INT;
  pendA, pendB, pendI : BOOL;
  leave : BOOL;            (* robot must move out of a machine it just loaded *)
  started : BOOL;
END_VAR

(* start machines / inspection once the robot has arrived somewhere else *)
IF pendA AND X0 AND D21 >= 0 AND D21 <> 2 AND NOT Y2 THEN Y2 := TRUE; pendA := FALSE;
ELSE Y2 := FALSE; END_IF;
IF pendB AND X0 AND D21 >= 0 AND D21 <> 3 AND NOT Y3 THEN Y3 := TRUE; pendB := FALSE;
ELSE Y3 := FALSE; END_IF;
IF pendI AND X0 AND D21 >= 0 AND D21 <> 4 AND NOT Y4 THEN Y4 := TRUE; pendI := FALSE;
ELSE Y4 := FALSE; END_IF;

CASE state OF
  0: (* choose the next job; robot empty, gripper open, at rest *)
    Y0 := FALSE; Y1 := FALSE;
    IF X0 AND X3 AND NOT X2 THEN
      src := 0;
      IF X13 AND NOT pendI THEN                                   (* inspected part out *)
        src := 4; dst := 6;
      ELSIF X7 AND NOT X11 AND NOT pendI THEN                     (* MA done -> INSP *)
        src := 2; dst := 4;
      ELSIF X10 AND NOT X11 AND NOT pendI THEN                    (* MB done -> INSP *)
        src := 3; dst := 4;
      ELSIF X14 AND ((waitKind = 1 AND NOT X5) OR (waitKind = 2 AND NOT X8)) THEN
        src := 5; dst := waitKind + 1;                            (* parked part -> its machine *)
      ELSIF X4 AND D10 = 1 AND NOT X5 AND NOT (X14 AND waitKind = 1) THEN
        src := 1; dst := 2;
      ELSIF X4 AND D10 = 2 AND NOT X8 AND NOT (X14 AND waitKind = 2) THEN
        src := 1; dst := 3;
      ELSIF X4 AND NOT X14 THEN                                   (* machine busy: park it *)
        src := 1; dst := 5; waitKind := D10;
      END_IF;
      IF src <> 0 THEN
        mv := src; ret := 10; state := 100;
      ELSIF D0 = 0 AND NOT X5 AND NOT X8 AND NOT X11 AND NOT X14 AND NOT pendA AND NOT pendB AND NOT pendI THEN
        IF D21 <> 0 THEN mv := 0; ret := 0; state := 100; END_IF;  (* all done: go home *)
      ELSIF D21 = 2 OR D21 = 3 THEN
        mv := 1; ret := 0; state := 100;                          (* nothing to do: step out to IN *)
      ELSIF D21 = 4 THEN
        mv := 5; ret := 0; state := 100;                          (* step out of INSP to WAIT *)
      END_IF;
    END_IF;

  10: (* pick *)
    Y1 := TRUE;
    IF X15 THEN
      IF X16 THEN state := 900; ELSE kindHeld := 0; mv := dst; ret := 20; state := 100; END_IF;
    END_IF;
  20: (* place *)
    Y1 := FALSE;
    IF X3 THEN
      IF dst = 2 THEN pendA := TRUE; ELSIF dst = 3 THEN pendB := TRUE; ELSIF dst = 4 THEN pendI := TRUE; END_IF;
      state := 0;
    END_IF;

  100: (* move to mv, then continue at ret *)
    IF D21 = mv THEN
      state := ret;
    ELSE
      D20 := mv; Y0 := TRUE; started := FALSE; state := 101;
    END_IF;
  101:
    Y0 := FALSE;
    IF X1 THEN started := TRUE; END_IF;
    IF started AND X0 AND D21 = mv THEN state := ret; END_IF;

  900: (* unexpected empty pick: open and stop *)
    Y1 := FALSE;
END_CASE;
END_PROGRAM
STEOF
