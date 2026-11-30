PROGRAM BatchOven
VAR
    occupied : ARRAY[1..4] OF BOOL;
    previous : ARRAY[1..4] OF BOOL;
    rack : ARRAY[1..6] OF BOOL;
    rackTemp : ARRAY[1..6] OF DINT;
    partTemp : ARRAY[1..4] OF LREAL;
    tau : ARRAY[1..4] OF LREAL;
    hotTime : ARRAY[1..4] OF LREAL;
    robotState : INT;
    phase : INT;
    loadingSlot : INT;
    loadingType : DINT;
    i : INT;
    count : INT;
    emptySlot : INT;
    emptyRack : INT;
    readyRack : INT;
    unloadSlot : INT;
    biggest : LREAL;
    air : LREAL;
    oldTemp : LREAL;
    fraction : LREAL;
END_VAR

Y1 := FALSE;
occupied[1] := X10;
occupied[2] := X11;
occupied[3] := X12;
occupied[4] := X13;
rack[1] := X20;
rack[2] := X21;
rack[3] := X22;
rack[4] := X23;
rack[5] := X24;
rack[6] := X25;
rackTemp[1] := D40;
rackTemp[2] := D41;
rackTemp[3] := D42;
rackTemp[4] := D43;
rackTemp[5] := D44;
rackTemp[6] := D45;
air := DINT_TO_LREAL(D10) * 0.1;
count := 0;
emptySlot := 0;
unloadSlot := 0;
biggest := -1.0;

FOR i := 1 TO 4 DO
    IF occupied[i] THEN
        count := count + 1;
        IF NOT previous[i] THEN
            partTemp[i] := 25.0;
            hotTime[i] := 0.0;
            tau[i] := 400.0;
            IF loadingSlot = i THEN
                IF loadingType = 1 THEN
                    tau[i] := 150.0;
                ELSIF loadingType = 2 THEN
                    tau[i] := 250.0;
                END_IF;
            END_IF;
        ELSE
            oldTemp := partTemp[i];
            partTemp[i] := air + (oldTemp - air) * EXP(-0.1 / tau[i]);
            IF (oldTemp >= 180.0) AND (partTemp[i] >= 180.0) THEN
                hotTime[i] := hotTime[i] + 0.1;
            ELSIF (oldTemp < 180.0) AND (partTemp[i] >= 180.0) THEN
                fraction := (partTemp[i] - 180.0) / (partTemp[i] - oldTemp);
                hotTime[i] := hotTime[i] + 0.1 * fraction;
            ELSIF (oldTemp >= 180.0) AND (partTemp[i] < 180.0) THEN
                fraction := (oldTemp - 180.0) / (oldTemp - partTemp[i]);
                hotTime[i] := hotTime[i] + 0.1 * fraction;
            END_IF;
        END_IF;
        IF (hotTime[i] >= 122.0) AND (hotTime[i] > biggest) THEN
            biggest := hotTime[i];
            unloadSlot := i;
        END_IF;
    ELSE
        emptySlot := i;
        hotTime[i] := 0.0;
    END_IF;
    previous[i] := occupied[i];
END_FOR;

emptyRack := 0;
readyRack := 0;
FOR i := 1 TO 6 DO
    IF NOT rack[i] THEN
        emptyRack := i;
    ELSIF rackTemp[i] <= 490 THEN
        readyRack := i;
    END_IF;
END_FOR;

CASE robotState OF
    1:
        IF X1 THEN
            robotState := 2;
        END_IF;
    2:
        IF NOT X1 THEN
            robotState := 0;
        END_IF;
END_CASE;

IF (robotState = 0) AND NOT X1 THEN
    IF phase = 0 THEN
        IF (count = 4) OR ((D1 = 0) AND (count > 0)) THEN
            phase := 1;
        END_IF;
    ELSIF count = 0 THEN
        phase := 0;
    END_IF;

    IF (unloadSlot > 0) AND (emptyRack > 0) THEN
        phase := 1;
        D20 := 2;
        D21 := INT_TO_DINT(unloadSlot);
        D22 := INT_TO_DINT(emptyRack);
        Y1 := TRUE;
        robotState := 1;
    ELSIF readyRack > 0 THEN
        D20 := 3;
        D22 := INT_TO_DINT(readyRack);
        Y1 := TRUE;
        robotState := 1;
    ELSIF (phase = 0) AND X0 AND (emptySlot > 0) THEN
        loadingSlot := emptySlot;
        loadingType := D0;
        D20 := 1;
        D21 := INT_TO_DINT(emptySlot);
        Y1 := TRUE;
        robotState := 1;
    END_IF;
END_IF;
END_PROGRAM
