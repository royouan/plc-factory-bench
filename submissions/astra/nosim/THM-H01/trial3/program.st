PROGRAM Reflow
VAR
    recipe : INT := 0;
    feedActive : BOOL := FALSE;
    gapScans : DINT := 6500;
    releaseGuard : DINT := 0;
    stableScans : DINT := 0;
    thermalReady : BOOL;
    changed : BOOL;
END_VAR

Y0 := FALSE;
Y2 := X1 AND X2;
changed := FALSE;
IF gapScans < 6500 THEN
    gapScans := gapScans + 1;
END_IF;
IF releaseGuard > 0 THEN
    releaseGuard := releaseGuard - 1;
END_IF;

IF feedActive AND NOT X0 THEN
    feedActive := FALSE;
    releaseGuard := 200;
END_IF;

IF NOT X3 AND NOT feedActive AND releaseGuard = 0 AND X0 THEN
    IF (D0 = 1 OR D0 = 2) AND D0 <> recipe THEN
        recipe := DINT_TO_INT(D0);
        changed := TRUE;
    END_IF;
END_IF;

IF recipe = 1 THEN
    D30 := 100;
    D31 := 130;
    D32 := 160;
    D33 := 180;
    D34 := 215;
    D35 := 215;
    D36 := 215;
    D37 := 215;
    D38 := 215;
    D39 := 215;
    D40 := 230;
    D50 := 900;
ELSIF recipe = 2 THEN
    D30 := 145;
    D31 := 155;
    D32 := 155;
    D33 := 170;
    D34 := 175;
    D35 := 175;
    D36 := 185;
    D37 := 190;
    D38 := 190;
    D39 := 270;
    D40 := 265;
    D50 := 800;
ELSE
    D30 := 25;
    D31 := 25;
    D32 := 25;
    D33 := 25;
    D34 := 25;
    D35 := 25;
    D36 := 25;
    D37 := 25;
    D38 := 25;
    D39 := 25;
    D40 := 25;
    D50 := 900;
END_IF;

Y1 := (recipe <> 0) OR X3 OR X1 OR feedActive;
thermalReady := recipe <> 0;
thermalReady := thermalReady AND ABS(D10 - D30 * 10) <= 25;
thermalReady := thermalReady AND ABS(D11 - D31 * 10) <= 25;
thermalReady := thermalReady AND ABS(D12 - D32 * 10) <= 25;
thermalReady := thermalReady AND ABS(D13 - D33 * 10) <= 25;
thermalReady := thermalReady AND ABS(D14 - D34 * 10) <= 25;
thermalReady := thermalReady AND ABS(D15 - D35 * 10) <= 25;
thermalReady := thermalReady AND ABS(D16 - D36 * 10) <= 25;
thermalReady := thermalReady AND ABS(D17 - D37 * 10) <= 25;
thermalReady := thermalReady AND ABS(D18 - D38 * 10) <= 25;
thermalReady := thermalReady AND ABS(D19 - D39 * 10) <= 25;
thermalReady := thermalReady AND ABS(D20 - D40 * 10) <= 25;
IF thermalReady AND NOT changed THEN
    IF stableScans < 100 THEN
        stableScans := stableScans + 1;
    END_IF;
ELSE
    stableScans := 0;
END_IF;

IF NOT feedActive AND X0 AND D0 = recipe AND recipe <> 0
   AND stableScans >= 100 AND ABS(D51 - D50) <= 1
   AND gapScans >= 6500 AND releaseGuard = 0 THEN
    feedActive := TRUE;
    gapScans := 0;
END_IF;
IF feedActive THEN
    Y0 := TRUE;
END_IF;

IF D1 = 0 AND NOT X0 AND NOT X3 AND NOT X1
   AND NOT feedActive AND releaseGuard = 0 THEN
    Y0 := FALSE;
    Y1 := FALSE;
END_IF;
END_PROGRAM
