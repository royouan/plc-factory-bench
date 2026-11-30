PROGRAM BatchOven
VAR
    occupied : ARRAY[1..4] OF BOOL;
    previous : ARRAY[1..4] OF BOOL;
    rack : ARRAY[1..6] OF BOOL;
    pyrometer : ARRAY[1..6] OF DINT;
    kind : ARRAY[1..4] OF DINT;
    temperature : ARRAY[1..4] OF REAL;
    hotTime : ARRAY[1..4] OF REAL;
    tau : REAL;
    air : REAL;
    i : INT;
    ovenCount : INT;
    rackCount : INT;
    emptySlot : INT;
    emptyRack : INT;
    coolRack : INT;
    unloadSlot : INT;
    largestHot : REAL;
    waiting : BOOL;
    sawBusy : BOOL;
END_VAR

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
pyrometer[1] := D40;
pyrometer[2] := D41;
pyrometer[3] := D42;
pyrometer[4] := D43;
pyrometer[5] := D44;
pyrometer[6] := D45;
air := DINT_TO_REAL(D10) / 10.0;
ovenCount := 0;
rackCount := 0;
emptySlot := 0;
emptyRack := 0;
coolRack := 0;
unloadSlot := 0;
largestHot := -1.0;

FOR i := 1 TO 4 DO
    IF occupied[i] THEN
        ovenCount := ovenCount + 1;
        IF NOT previous[i] THEN
            temperature[i] := 25.0;
            hotTime[i] := 0.0;
        ELSE
            IF kind[i] = 1 THEN
                tau := 150.0;
            ELSIF kind[i] = 2 THEN
                tau := 250.0;
            ELSE
                tau := 400.0;
            END_IF;
            temperature[i] := air + (temperature[i] - air) * EXP(-0.1 / tau);
            IF temperature[i] >= 180.0 THEN
                hotTime[i] := hotTime[i] + 0.1;
            END_IF;
        END_IF;
        IF hotTime[i] >= 114.0 AND hotTime[i] > largestHot THEN
            largestHot := hotTime[i];
            unloadSlot := i;
        END_IF;
    ELSE
        temperature[i] := 25.0;
        hotTime[i] := 0.0;
        IF emptySlot = 0 THEN
            emptySlot := i;
        END_IF;
    END_IF;
    previous[i] := occupied[i];
END_FOR;

FOR i := 1 TO 6 DO
    IF rack[i] THEN
        rackCount := rackCount + 1;
        IF pyrometer[i] <= 495 AND coolRack = 0 THEN
            coolRack := i;
        END_IF;
    ELSIF emptyRack = 0 THEN
        emptyRack := i;
    END_IF;
END_FOR;

Y1 := FALSE;
IF waiting THEN
    IF X1 THEN
        sawBusy := TRUE;
    ELSIF sawBusy THEN
        waiting := FALSE;
        sawBusy := FALSE;
    END_IF;
END_IF;

IF NOT waiting AND NOT X1 THEN
    IF unloadSlot > 0 AND emptyRack > 0 THEN
        D20 := 2;
        D21 := unloadSlot;
        D22 := emptyRack;
        Y1 := TRUE;
        waiting := TRUE;
        sawBusy := FALSE;
    ELSIF coolRack > 0 THEN
        D20 := 3;
        D22 := coolRack;
        Y1 := TRUE;
        waiting := TRUE;
        sawBusy := FALSE;
    ELSIF X0 AND emptySlot > 0 AND ovenCount < 3 AND (ovenCount + rackCount) < 6 THEN
        kind[emptySlot] := D0;
        D20 := 1;
        D21 := emptySlot;
        Y1 := TRUE;
        waiting := TRUE;
        sawBusy := FALSE;
    END_IF;
END_IF;
END_PROGRAM
