PROGRAM QuenchCell
VAR
    fs : INT := 0;
    astate : INT := 0;
    recipe : DINT;
    soakNeed : DINT;
    holdNeed : DINT;
    immerseNeed : DINT;
    soakTicks : DINT := 0;
    immersionTicks : DINT := 0;
    armImmersion : DINT := 0;
    stableTicks : DINT := 0;
    sampleTicks : DINT := 0;
    sampleTemp : DINT := 0;
    cooling : REAL := 0.02;
    observed : REAL;
    waterWait : REAL;
    remaining : REAL;
    furnaceLoaded : BOOL := FALSE;
    requested : BOOL := FALSE;
    thermalKnown : BOOL := TRUE;
    first : BOOL := TRUE;
END_VAR

IF first THEN
    recipe := D0;
    first := FALSE;
END_IF;
Y10 := TRUE;
Y1 := FALSE;
Y3 := FALSE;
Y4 := FALSE;
Y5 := FALSE;
Y6 := FALSE;
Y8 := FALSE;
D30 := recipe;

(* Measure the actual cooling slope only after the quench heat pulse. *)
IF astate = 4 THEN
    stableTicks := stableTicks + 1;
ELSE
    IF astate < 4 THEN stableTicks := 0; END_IF;
END_IF;
IF (stableTicks >= 2000) AND (D12 > 280) THEN
    IF sampleTicks = 0 THEN sampleTemp := D12; END_IF;
    sampleTicks := sampleTicks + 1;
    IF (sampleTicks >= 3000) AND (sampleTemp > D12) THEN
        observed := DINT_TO_REAL(sampleTemp - D12) * 10.0 / DINT_TO_REAL(sampleTicks);
        cooling := LIMIT(0.02, observed, 0.08);
        IF sampleTicks >= 12000 THEN
            sampleTicks := 0;
        END_IF;
    END_IF;
ELSE
    sampleTicks := 0;
END_IF;
waterWait := MAX(0.0, (DINT_TO_REAL(D12) * 0.1 - 39.8) / cooling);

(* Furnace and transfer run independently so loading overlaps quenching. *)
CASE fs OF
0:
    IF X0 AND NOT X3 AND NOT (X4 AND NOT X7) THEN
        fs := 1;
    END_IF;
1:
    Y1 := TRUE;
    IF X2 AND X0 AND NOT X3 AND NOT (X4 AND NOT X7) THEN
        recipe := D0;
        soakNeed := D1;
        holdNeed := D3;
        immerseNeed := D4;
        Y3 := TRUE;
        fs := 2;
    END_IF;
2:
    Y1 := TRUE;
    IF NOT X3 THEN
        IF X2 AND NOT (X4 AND NOT X7) THEN Y3 := TRUE; END_IF;
    ELSE
        furnaceLoaded := TRUE;
        soakTicks := 0;
        fs := 3;
    END_IF;
3:
    remaining := DINT_TO_REAL(soakNeed) - DINT_TO_REAL(soakTicks) * 0.01;
    thermalKnown := (astate = 0) OR (astate >= 5) OR ((astate = 4) AND (immersionTicks >= 2000));
    IF (NOT thermalKnown) OR (waterWait > remaining + DINT_TO_REAL(holdNeed) - 30.0) THEN
        D30 := recipe - 9;
    END_IF;
    IF X1 AND (ABS(D10 - recipe * 10) <= 60) THEN
        soakTicks := soakTicks + 1;
    END_IF;
    IF soakTicks >= soakNeed * 100 THEN
        fs := 4;
    END_IF;
4:
    requested := TRUE;
    IF (astate = 1) AND X4 AND X10 AND X11 AND (D12 <= 398) THEN
        armImmersion := immerseNeed;
        fs := 5;
        astate := 2;
        requested := FALSE;
    END_IF;
5:
    Y1 := TRUE;
    IF X7 THEN
        furnaceLoaded := FALSE;
        IF X0 THEN
            fs := 1;
        ELSE
            fs := 6;
        END_IF;
    END_IF;
6:
    IF X0 THEN fs := 0; END_IF;
END_CASE;

CASE astate OF
0:
    Y7 := FALSE;
    IF requested OR (furnaceLoaded AND fs >= 3) THEN
        astate := 1;
    END_IF;
1:
    Y7 := FALSE;
    IF NOT X4 THEN Y4 := TRUE; END_IF;
2:
    Y1 := TRUE;
    IF X2 THEN Y7 := TRUE; END_IF;
    IF X7 THEN
        Y7 := TRUE;
        astate := 3;
    END_IF;
3:
    Y7 := TRUE;
    IF NOT X5 THEN
        Y5 := TRUE;
    ELSE
        Y8 := TRUE;
        IF X8 THEN
            immersionTicks := 0;
            stableTicks := 0;
            sampleTicks := 0;
            astate := 4;
        END_IF;
    END_IF;
4:
    Y7 := TRUE;
    Y8 := TRUE;
    IF X8 AND X11 THEN immersionTicks := immersionTicks + 1; END_IF;
    IF immersionTicks >= armImmersion * 100 THEN
        Y8 := FALSE;
        astate := 5;
    END_IF;
5:
    Y7 := TRUE;
    IF X7 AND NOT X8 THEN astate := 6; END_IF;
6:
    Y7 := TRUE;
    IF NOT X6 THEN
        Y6 := TRUE;
    ELSIF NOT X9 THEN
        Y7 := FALSE;
        astate := 7;
    END_IF;
7:
    Y7 := FALSE;
    IF X9 AND NOT X7 THEN astate := 0; END_IF;
END_CASE;
D30 := MIN(600, D30);
END_PROGRAM
