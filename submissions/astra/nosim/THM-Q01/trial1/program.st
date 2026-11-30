PROGRAM QuenchCell
VAR
    fs : DINT := 0;
    arm : DINT := 0;
    temp : DINT := 0;
    soakNeed : DINT := 0;
    immerseNeed : DINT := 0;
    activeImmersion : DINT := 0;
    soakTicks : DINT := 0;
    immersionTicks : DINT := 0;
    settleTicks : DINT := 0;
    sampleTicks : DINT := 0;
    sampleTemp : DINT := 0;
    hotTicks : DINT := 0;
    rate : REAL := 0.02;
    observedRate : REAL := 0.0;
    recovery : REAL := 0.0;
    projectedWater : REAL := 270.0;
    finishHeating : BOOL := FALSE;
    first : BOOL := TRUE;
END_VAR

IF first THEN
    temp := D0;
    D30 := temp;
    first := FALSE;
END_IF;
Y10 := TRUE;
Y1 := FALSE;
Y3 := FALSE;
Y4 := FALSE;
Y5 := FALSE;
Y6 := FALSE;
Y8 := FALSE;

(* Measure the cooling slope only after the immersion heat pulse. *)
IF (arm = 4) AND (hotTicks < 2000) THEN
    hotTicks := hotTicks + 1;
    sampleTicks := 0;
ELSE
    IF D12 > 280 THEN
        IF sampleTicks = 0 THEN sampleTemp := D12; END_IF;
        sampleTicks := sampleTicks + 1;
        IF sampleTicks >= 6000 THEN
            observedRate := DINT_TO_REAL(sampleTemp - D12 - 1) / 600.0;
            IF observedRate > 0.005 THEN
                rate := LIMIT(0.015, observedRate, 0.08);
            END_IF;
            sampleTicks := 0;
        END_IF;
    ELSE
        sampleTicks := 0;
    END_IF;
END_IF;

projectedWater := DINT_TO_REAL(D12);
IF (arm = 2) OR (arm = 3) THEN
    projectedWater := projectedWater + 250.0;
ELSIF (arm = 4) AND (hotTicks < 2000) THEN
    projectedWater := MAX(projectedWater, 650.0);
END_IF;
recovery := MAX(0.0, (projectedWater - 398.0) / (rate * 10.0));

(* The furnace is loaded immediately; its final temperature rise is scheduled
   against water recovery so a completed soak never waits excessively. *)
CASE fs OF
0:
    D30 := temp;
    IF X0 AND NOT X3 AND NOT (X4 AND NOT X7) THEN
        fs := 1;
    END_IF;
1:
    Y1 := TRUE;
    IF X2 AND X0 AND NOT (X4 AND NOT X7) THEN
        temp := D0;
        soakNeed := D1 * 100;
        immerseNeed := D4 * 100;
        soakTicks := 0;
        finishHeating := FALSE;
        Y3 := TRUE;
        fs := 2;
    END_IF;
2:
    Y1 := TRUE;
    Y3 := NOT X3;
    IF X3 THEN
        Y3 := FALSE;
        fs := 3;
    END_IF;
3:
    IF recovery <= DINT_TO_REAL(soakNeed - soakTicks) / 100.0 THEN
        finishHeating := TRUE;
    END_IF;
    IF finishHeating THEN D30 := temp; ELSE D30 := temp - 8; END_IF;
    IF X1 AND (ABS(D10 - temp * 10) <= 60) THEN
        soakTicks := soakTicks + 1;
    END_IF;
    IF soakTicks >= soakNeed THEN fs := 4; END_IF;
4:
    D30 := temp;
    IF (arm = 1) AND X4 AND X10 AND X11 AND (D12 <= 398) THEN
        activeImmersion := immerseNeed;
        Y1 := TRUE;
        fs := 5;
    END_IF;
5:
    Y1 := TRUE;
    IF X2 AND (arm = 1) THEN
        Y7 := TRUE;
        arm := 2;
    END_IF;
    IF (arm = 2) AND X7 AND NOT X3 THEN
        IF X0 THEN
            temp := D0;
            soakNeed := D1 * 100;
            immerseNeed := D4 * 100;
            soakTicks := 0;
            finishHeating := FALSE;
            Y3 := TRUE;
            fs := 2;
        ELSE
            fs := 6;
        END_IF;
        arm := 3;
    END_IF;
6:
    D30 := temp;
END_CASE;

CASE arm OF
0:
    Y7 := FALSE;
    IF (fs = 3) OR (fs = 4) THEN
        Y4 := TRUE;
        IF X4 THEN Y4 := FALSE; arm := 1; END_IF;
    END_IF;
1:
    (* Ready at furnace before the quench clock is started. *)
2:
    Y7 := TRUE;
3:
    Y7 := TRUE;
    Y5 := TRUE;
    IF X5 THEN
        Y5 := FALSE;
        Y8 := TRUE;
        immersionTicks := 0;
        hotTicks := 0;
        sampleTicks := 0;
        arm := 4;
    END_IF;
4:
    Y7 := TRUE;
    Y8 := TRUE;
    IF X8 THEN immersionTicks := immersionTicks + 1; END_IF;
    IF immersionTicks >= activeImmersion THEN
        Y8 := FALSE;
        settleTicks := 0;
        arm := 5;
    END_IF;
5:
    Y7 := TRUE;
    settleTicks := settleTicks + 1;
    IF (settleTicks >= 410) AND X7 AND NOT X8 THEN arm := 6; END_IF;
6:
    Y7 := TRUE;
    Y6 := TRUE;
    IF X6 THEN
        Y6 := FALSE;
        IF NOT X9 THEN
            Y7 := FALSE;
            settleTicks := 0;
            arm := 7;
        END_IF;
    END_IF;
7:
    Y7 := FALSE;
    settleTicks := settleTicks + 1;
    IF (settleTicks >= 160) AND NOT X7 THEN arm := 0; END_IF;
END_CASE;
END_PROGRAM
