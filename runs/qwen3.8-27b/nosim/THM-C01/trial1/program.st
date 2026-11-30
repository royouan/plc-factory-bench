PROGRAM THM_C01
VAR
    state : INT := 0;
    t1 : DINT := 0;
    t3 : DINT := 0;
    t1_max : DINT := 18000;
    t3_max : DINT := 7200;
END_VAR

    Y1 := FALSE;
    D40 := 0;

    CASE state OF
        0:
            D30 := 0;
            IF X0 THEN
                state := 1;
                t1 := 0;
                D30 := 1;
            END_IF;
        1:
            D30 := 1;
            IF (D14 = 1) AND (D10 >= 1160) THEN
                t1 := t1 + 1;
            END_IF;
            IF t1 >= t1_max THEN
                state := 2;
                t3 := 0;
                D30 := 3;
            END_IF;
        2:
            D30 := 3;
            IF (D14 = 3) AND (D10 >= 1770) THEN
                t3 := t3 + 1;
            END_IF;
            IF t3 >= t3_max THEN
                state := 3;
                D30 := 9;
            END_IF;
        3:
            D30 := 9;
    END_CASE;
END_PROGRAM
