PROGRAM Reflow
VAR
    paste : DINT := 0;
    spacing : DINT := 6500;
    feeding : BOOL := FALSE;
    stable : BOOL;
    speed : DINT;
END_VAR

Y0 := FALSE;
Y2 := X1 AND X2;
IF spacing < 6500 THEN
    spacing := spacing + 1;
END_IF;
IF feeding AND NOT X0 THEN
    feeding := FALSE;
END_IF;

IF NOT X3 AND NOT feeding AND X0 THEN
    IF (D0 = 1) OR (D0 = 2) THEN
        paste := D0;
    END_IF;
END_IF;

stable := FALSE;
IF paste = 1 THEN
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
    speed := 900;
ELSIF paste = 2 THEN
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
    speed := 800;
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
    speed := 900;
END_IF;
D50 := speed;
Y1 := (D1 > 0) OR X0 OR X3 OR feeding;

IF paste <> 0 THEN
    stable := (ABS(D10 - 10 * D30) <= 15)
        AND (ABS(D11 - 10 * D31) <= 15)
        AND (ABS(D12 - 10 * D32) <= 15)
        AND (ABS(D13 - 10 * D33) <= 15)
        AND (ABS(D14 - 10 * D34) <= 15)
        AND (ABS(D15 - 10 * D35) <= 15)
        AND (ABS(D16 - 10 * D36) <= 15)
        AND (ABS(D17 - 10 * D37) <= 15)
        AND (ABS(D18 - 10 * D38) <= 15)
        AND (ABS(D19 - 10 * D39) <= 15)
        AND (ABS(D20 - 10 * D40) <= 15);
END_IF;

IF feeding THEN
    Y0 := TRUE;
ELSIF X0 AND (D0 = paste) AND stable
      AND (ABS(D51 - speed) <= 2) AND (spacing >= 6500) THEN
    feeding := TRUE;
    spacing := 0;
    Y0 := TRUE;
END_IF;
END_PROGRAM
