IF cycleState = 0 THEN
  D30 := 0;
  IF X0 AND D14 = 0 THEN
     cycleState := 1;
     cycleStarted := TRUE;
     cycleTime := 0;
     D30 := 1;
  END_IF;
ELSIF cycleState = 1 THEN
  D30 := 1; // keep? If D14 maybe not 1 yet.
  // count hold if D14=1 and D10 >= 1160
  IF D14 = 1 THEN
     IF D10 >= 1160 THEN
        step1HoldTime := step1HoldTime + 1;
     ELSE
        step1HoldTime := 0; // maybe ramping
     END_IF;
  END_IF;
  // update prediction sequence if conditions
  IF step1HoldTime >= 3600 AND predStage = 0 AND NOT predActive? THEN
      IF NOT predBothReady THEN
         predStartFlag := TRUE;
      ELSE
         // re-evaluate interval
      END_IF;
  END_IF;
  // evaluate and transition
  IF predBothReady AND predStage = 0 AND step1HoldTime >= 3600 THEN
      IF (peak3 <= SAFE_PEAK AND cure3 >= MIN_CURE3? maybe) OR (peak2 <= SAFE_PEAK ...) THEN
          // choose step
          IF (peak2 <= SAFE_PEAK AND time2 >=0 AND time2 < time3 - 600 AND peak2 <= SAFE_PEAK) THEN
             highStep := 2;
          ELSE
             highStep := 3;
          END_IF;
          // ensure D14=1 before command (allowed 1->2/3)
          IF D14 = 1 THEN
             D30 := highStep;
             cycleState := 2;
             // maybe reset high timers
          END_IF;
      END_IF;
  END_IF;
  // optional safety if step1 peak? D12 > 200? not likely. If D12 > 1950? Could still stay 116? Actually if at 116, D12 >200 means exotherm? impossible maybe. If happens, maybe command 9? Not cured. But safety violation already. We can try D30=9? Only if D14=1 allowed. But if not cured fail. No better. Ignore.
ELSIF cycleState = 2 THEN
  // high step running, D30 should be highStep (2 or3). Keep.
  // monitor and maybe switch 2<->3 for safety? We choose safe initially. But we can if in step2 and prediction current unsafe, switch to 3.
  // request predictions periodically for cure time and peak.
  // when ready, end.
