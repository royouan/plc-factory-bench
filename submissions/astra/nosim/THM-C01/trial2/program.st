PROGRAM CureControl
VAR
    started : BOOL := FALSE;
    finished : BOOL := FALSE;
    requestState : INT := 0;
    requestAge : DINT := 0;
    intervalAge : DINT := 30;
    selectedStep : INT := 0;
    nextCandidate : INT := 2;
    requestedStep : INT := 2;
    validWentLow : BOOL := FALSE;
END_VAR

Y1 := FALSE;
IF NOT started THEN
    D30 := 0;
    IF X0 THEN
        started := TRUE;
        selectedStep := 1;
        D30 := 1;
        intervalAge := 30;
    END_IF;
END_IF;

IF started AND NOT finished THEN
    D30 := selectedStep;
    CASE requestState OF
        0:
            intervalAge := intervalAge + 1;
            IF intervalAge >= 30 THEN
                IF selectedStep = 2 THEN
                    nextCandidate := 2;
                END_IF;
                requestedStep := nextCandidate;
                D40 := requestedStep;
                Y1 := TRUE;
                requestAge := 0;
                validWentLow := FALSE;
                requestState := 1;
                intervalAge := 0;
            END_IF;
        1:
            requestAge := requestAge + 1;
            IF NOT X1 THEN
                validWentLow := TRUE;
            END_IF;
            IF X1 AND validWentLow AND (requestAge >= 10) THEN
                IF D43 >= 960 THEN
                    finished := TRUE;
                    selectedStep := 9;
                    D30 := 9;
                ELSE
                    IF selectedStep = 1 THEN
                        IF (D41 <= 1900) AND (D41 > 0) AND (D42 >= 0) THEN
                            selectedStep := requestedStep;
                            nextCandidate := 2;
                        ELSE
                            IF requestedStep = 2 THEN
                                nextCandidate := 3;
                            ELSE
                                nextCandidate := 2;
                            END_IF;
                        END_IF;
                    ELSIF selectedStep = 3 THEN
                        IF (requestedStep = 2) AND (D41 > 0) AND (D41 <= 1900) AND (D42 >= 0) THEN
                            selectedStep := 2;
                        END_IF;
                        nextCandidate := 2;
                    END_IF;
                    D30 := selectedStep;
                END_IF;
                requestState := 0;
            END_IF;
    END_CASE;
END_IF;
IF finished THEN
    D30 := 9;
    Y1 := FALSE;
END_IF;
END_PROGRAM
