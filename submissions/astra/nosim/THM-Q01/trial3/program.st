PROGRAM QuenchCell
VAR
    initialized : BOOL;
    fs : DINT;
    arm : DINT;
    recipe : DINT;
    soakNeed : DINT;
    holdLimit : DINT;
    dipNeed : DINT;
    armDipNeed : DINT;
    chargeNumber : DINT;
    soakTicks : DINT;
    dipTicks : DINT;
    raiseTicks : DINT;
    quenchAge : DINT := 100000;
    sampleTicks : DINT;
    sampleTemp : DINT;
    cooling : REAL := 0.02;
    measured : REAL;
    coolSeconds : REAL;
    availableSeconds : REAL;
    heatedBefore : BOOL;
    heatEnabled : BOOL;
END_VAR

IF NOT initialized THEN
    recipe := D0;
    initialized := TRUE;
END_IF;
D30 := recipe;
Y10 := TRUE;
Y1 := FALSE;
Y3 := FALSE;
Y4 := FALSE;
Y5 := FALSE;
Y6 := FALSE;
Y8 := FALSE;

IF quenchAge < 1000000 THEN quenchAge := quenchAge + 1; END_IF;
IF heatedBefore AND quenchAge > 1500 THEN
    IF sampleTicks = 0 THEN sampleTemp := D12; END_IF;
    sampleTicks := sampleTicks + 1;
    IF sampleTicks >= 3000 THEN
        IF D12 > 275 AND sampleTemp > D12 THEN
            measured := DINT_TO_REAL(sampleTemp - D12) / 300.0;
            cooling := LIMIT(0.02, measured - 0.001, 0.08);
        END_IF;
        sampleTicks := 0;
    END_IF;
ELSE
    sampleTicks := 0;
END_IF;

CASE fs OF
0:
    IF X0 AND NOT X3 THEN
        chargeNumber := chargeNumber + 1;
        soakNeed := D1 * 100;
        holdLimit := D3;
        dipNeed := D4 * 100;
        soakTicks := 0;
        heatEnabled := FALSE;
        fs := 1;
    END_IF;
1:
    Y1 := TRUE;
    IF X2 AND NOT (X4 AND NOT X7) THEN
        Y3 := TRUE;
        fs := 2;
    END_IF;
2:
    Y1 := TRUE;
    IF NOT X3 THEN
        IF X2 AND NOT (X4 AND NOT X7) THEN Y3 := TRUE; END_IF;
    ELSE
        fs := 3;
    END_IF;
3:
    D30 := recipe - 8;
    coolSeconds := MAX(0.0, DINT_TO_REAL(D12 - 395) / 10.0 / cooling);
    availableSeconds := DINT_TO_REAL(soakNeed) / 100.0
                        + MAX(0.0, DINT_TO_REAL(recipe * 10 - 60 - D10) / 15.0)
                        + DINT_TO_REAL(holdLimit) - 15.0;
    IF (chargeNumber = 1) OR (heatedBefore AND (arm <> 2) AND (arm <> 3) AND (arm <> 4) AND (quenchAge > 1500) AND (coolSeconds <= availableSeconds)) THEN
        heatEnabled := TRUE;
        fs := 4;
    END_IF;
4:
    D30 := recipe;
    IF X1 AND ABS(D10 - recipe * 10) <= 60 THEN
        soakTicks := soakTicks + 1;
    END_IF;
    IF soakTicks >= soakNeed THEN fs := 5; END_IF;
5:
    IF arm = 1 AND X4 AND X10 AND X11 AND D12 <= 395 THEN
        Y1 := TRUE;
        fs := 6;
    END_IF;
6:
    Y1 := TRUE;
    IF X2 AND arm = 1 THEN
        armDipNeed := dipNeed;
        arm := 2;
    END_IF;
    IF X7 AND NOT X3 THEN
        (* Leave the door open for the following cold charge. *)
        fs := 0;
    END_IF;
END_CASE;

CASE arm OF
0:
    Y7 := FALSE;
    IF fs >= 3 AND X3 THEN
        Y4 := TRUE;
        IF X4 THEN arm := 1; END_IF;
    END_IF;
1:
    Y7 := FALSE;
2:
    Y7 := TRUE;
    Y1 := TRUE;
    IF X7 AND NOT X3 THEN arm := 3; END_IF;
3:
    Y7 := TRUE;
    Y5 := TRUE;
    IF X5 THEN
        Y5 := FALSE;
        arm := 4;
    END_IF;
4:
    Y7 := TRUE;
    Y8 := TRUE;
    IF X8 THEN
        dipTicks := 0;
        quenchAge := 0;
        heatedBefore := TRUE;
        sampleTicks := 0;
        arm := 5;
    END_IF;
5:
    Y7 := TRUE;
    Y8 := TRUE;
    IF X8 AND X11 THEN dipTicks := dipTicks + 1; END_IF;
    IF dipTicks >= armDipNeed THEN
        raiseTicks := 0;
        arm := 6;
    END_IF;
6:
    Y7 := TRUE;
    raiseTicks := raiseTicks + 1;
    IF X7 AND NOT X8 AND raiseTicks >= 401 THEN arm := 7; END_IF;
7:
    Y7 := TRUE;
    Y6 := TRUE;
    IF X6 THEN
        Y6 := FALSE;
        IF NOT X9 THEN arm := 8; END_IF;
    END_IF;
8:
    Y7 := FALSE;
    IF NOT X7 AND X9 THEN arm := 0; END_IF;
END_CASE;
END_PROGRAM
