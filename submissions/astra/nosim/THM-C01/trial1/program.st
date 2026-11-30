PROGRAM LaminateCure
VAR
    started : BOOL := FALSE;
    finished : BOOL := FALSE;
    requestState : INT := 0;
    requestAge : DINT := 0;
    candidate : INT := 2;
    selectedStep : INT := 0;
    curedConfirmations : INT := 0;
END_VAR

IF NOT started THEN
    D30 := 0;
    Y1 := FALSE;
    IF X0 THEN
        started := TRUE;
        selectedStep := 1;
        D30 := 1;
        candidate := 2;
        requestState := 0;
    END_IF;
ELSIF finished THEN
    D30 := 9;
    Y1 := FALSE;
ELSE
    D30 := selectedStep;
    CASE requestState OF
        0:
            Y1 := FALSE;
            D40 := candidate;
            requestAge := 0;
            requestState := 1;
        1:
            D40 := candidate;
            Y1 := TRUE;
            requestAge := 0;
            requestState := 2;
        2:
            Y1 := TRUE;
            requestAge := requestAge + 1;
            IF (requestAge >= 12) AND X1 THEN
                IF D43 >= 970 THEN
                    curedConfirmations := curedConfirmations + 1;
                ELSE
                    curedConfirmations := 0;
                END_IF;

                IF curedConfirmations >= 5 THEN
                    finished := TRUE;
                    selectedStep := 9;
                    D30 := 9;
                ELSIF selectedStep = 1 THEN
                    IF (D41 <= 1900) AND (D41 > 0) AND (D42 >= 0) THEN
                        selectedStep := candidate;
                        D30 := selectedStep;
                        candidate := selectedStep;
                    ELSE
                        IF candidate = 2 THEN
                            candidate := 3;
                        ELSE
                            candidate := 2;
                        END_IF;
                    END_IF;
                ELSIF selectedStep = 3 THEN
                    IF (candidate = 2) AND (D41 > 0) AND (D41 <= 1900) AND (D42 >= 0) THEN
                        selectedStep := 2;
                        D30 := 2;
                    END_IF;
                    candidate := 2;
                ELSE
                    candidate := 2;
                END_IF;
                Y1 := FALSE;
                requestState := 0;
            END_IF;
    END_CASE;
END_IF;
END_PROGRAM
