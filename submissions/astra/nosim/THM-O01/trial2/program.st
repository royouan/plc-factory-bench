PROGRAM BatchOven
VAR
    occupied : ARRAY[1..4] OF BOOL;
    previous : ARRAY[1..4] OF BOOL;
    rack : ARRAY[1..6] OF BOOL;
    rackTemperature : ARRAY[1..6] OF DINT;
    partTemperature : ARRAY[1..4] OF REAL;
    hotTime : ARRAY[1..4] OF REAL;
    tau : ARRAY[1..4] OF REAL;
    assignedType : ARRAY[1..4] OF DINT;
    i : INT;
    countParts : INT;
    emptySlot : INT;
    emptyRack : INT;
    cooledRack : INT;
    unloadSlot : INT;
    maximumHot : REAL;
    air : REAL;
    imminent : BOOL;
    pending : BOOL := FALSE;
    sawBusy : BOOL := FALSE;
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
rackTemperature[1] := D40;
rackTemperature[2] := D41;
rackTemperature[3] := D42;
rackTemperature[4] := D43;
rackTemperature[5] := D44;
rackTemperature[6] := D45;
air := DINT_TO_REAL(D10) / 10.0;
countParts := 0;
emptySlot := 0;
emptyRack := 0;
cooledRack := 0;
unloadSlot := 0;
maximumHot := -1.0;
imminent := FALSE;

FOR i := 1 TO 4 DO
    IF occupied[i] THEN
        countParts := countParts + 1;
        IF NOT previous[i] THEN
            partTemperature[i] := 25.0;
            hotTime[i] := 0.0;
            CASE assignedType[i] OF
                1: tau[i] := 150.0;
                2: tau[i] := 250.0;
                ELSE tau[i] := 400.0;
            END_CASE;
        ELSE
            partTemperature[i] := air + (partTemperature[i] - air) * EXP(-0.1 / tau[i]);
            IF partTemperature[i] >= 180.0 THEN
                hotTime[i] := hotTime[i] + 0.1;
            END_IF;
        END_IF;
        IF hotTime[i] >= 95.0 THEN
            imminent := TRUE;
        END_IF;
        IF hotTime[i] >= 120.0 AND hotTime[i] > maximumHot THEN
            maximumHot := hotTime[i];
            unloadSlot := i;
        END_IF;
    ELSE
        IF emptySlot = 0 THEN emptySlot := i; END_IF;
        hotTime[i] := 0.0;
    END_IF;
    previous[i] := occupied[i];
END_FOR;

FOR i := 1 TO 6 DO
    IF rack[i] THEN
        countParts := countParts + 1;
        IF rackTemperature[i] <= 500 AND cooledRack = 0 THEN
            cooledRack := i;
        END_IF;
    ELSE
        IF emptyRack = 0 THEN emptyRack := i; END_IF;
    END_IF;
END_FOR;

Y1 := FALSE;
IF pending THEN
    IF X1 THEN sawBusy := TRUE; END_IF;
    IF sawBusy AND NOT X1 THEN
        pending := FALSE;
        sawBusy := FALSE;
    END_IF;
END_IF;

IF NOT X1 AND NOT pending THEN
    IF unloadSlot <> 0 AND emptyRack <> 0 THEN
        D20 := 2;
        D21 := unloadSlot;
        D22 := emptyRack;
        Y1 := TRUE;
    ELSIF NOT imminent THEN
        IF cooledRack <> 0 THEN
            D20 := 3;
            D22 := cooledRack;
            Y1 := TRUE;
        ELSIF X0 AND emptySlot <> 0 AND countParts < 6 THEN
            D20 := 1;
            D21 := emptySlot;
            assignedType[emptySlot] := D0;
            Y1 := TRUE;
        END_IF;
    END_IF;
    IF Y1 THEN
        pending := TRUE;
        sawBusy := FALSE;
    END_IF;
END_IF;
END_PROGRAM
