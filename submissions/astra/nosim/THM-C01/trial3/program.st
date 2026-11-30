PROGRAM CureControl
VAR
    started : BOOL := FALSE;
    finished : BOOL := FALSE;
    phase : INT := 0;
    age : DINT := 0;
    candidate : INT := 2;
    command : INT := 0;
END_VAR

IF NOT started THEN
    D30 := 0;
    Y1 := FALSE;
    D40 := 2;
    IF X0 THEN
        started := TRUE;
        command := 1;
        D30 := 1;
        phase := 0;
    END_IF;
ELSIF finished THEN
    D30 := 9;
    Y1 := FALSE;
ELSE
    D30 := command;
    CASE phase OF
        0:
            Y1 := FALSE;
            D40 := candidate;
            age := 0;
            phase := 1;
        1:
            D40 := candidate;
            Y1 := TRUE;
            age := 0;
            phase := 2;
        2:
            Y1 := TRUE;
            age := age + 1;
            IF X1 AND (age >= 10) THEN
                IF D43 >= 950 THEN
                    command := 9;
                    finished := TRUE;
                    Y1 := FALSE;
                ELSE
                    IF (D41 > 0) AND (D41 <= 1880) THEN
                        IF command = 1 THEN
                            command := candidate;
                        ELSIF (command = 3) AND (candidate = 2) THEN
                            command := 2;
                        END_IF;
                    END_IF;
                    IF command = 2 THEN
                        candidate := 2;
                    ELSE
                        IF candidate = 2 THEN
                            candidate := 3;
                        ELSE
                            candidate := 2;
                        END_IF;
                    END_IF;
                    phase := 0;
                END_IF;
            END_IF;
    END_CASE;
    D30 := command;
END_IF;
END_PROGRAM
