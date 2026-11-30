PROGRAM Reflow
VAR
    paste : DINT := 0;
    receiving : BOOL := FALSE;
    gap : DINT := 5500;
    settle : DINT := 0;
    ready : BOOL;
    done : BOOL;
END_VAR

Y0 := FALSE;
Y2 := X1 AND X2;
IF gap < 5500 THEN
    gap := gap + 1;
END_IF;

IF receiving AND NOT X0 THEN
    receiving := FALSE;
END_IF;

IF NOT receiving AND NOT X3 AND X0 AND ((D0 = 1) OR (D0 = 2)) AND (D0 <> paste) THEN
    paste := D0;
    settle := 0;
END_IF;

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
    D50 := 900;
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
    D50 := 800;
END_IF;

done := (D1 = 0) AND NOT X0 AND NOT X3 AND NOT X1 AND NOT receiving;
Y1 := NOT done;

ready := (paste <> 0)
    AND (ABS(D10 - D30 * 10) <= 25)
    AND (ABS(D11 - D31 * 10) <= 25)
    AND (ABS(D12 - D32 * 10) <= 25)
    AND (ABS(D13 - D33 * 10) <= 25)
    AND (ABS(D14 - D34 * 10) <= 25)
    AND (ABS(D15 - D35 * 10) <= 25)
    AND (ABS(D16 - D36 * 10) <= 25)
    AND (ABS(D17 - D37 * 10) <= 25)
    AND (ABS(D18 - D38 * 10) <= 25)
    AND (ABS(D19 - D39 * 10) <= 25)
    AND (ABS(D20 - D40 * 10) <= 25)
    AND (ABS(D51 - D50) <= 1);

IF ready THEN
    IF settle < 100 THEN
        settle := settle + 1;
    END_IF;
ELSE
    settle := 0;
END_IF;

IF NOT receiving AND X0 AND (D0 = paste) AND (settle >= 100) AND (gap >= 5500) THEN
    receiving := TRUE;
    gap := 0;
END_IF;
IF receiving THEN
    Y0 := X0;
END_IF;
END_PROGRAM
