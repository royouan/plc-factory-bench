PROGRAM BatchOven
VAR
    occupied : ARRAY[1..4] OF BOOL;
    wasOccupied : ARRAY[1..4] OF BOOL;
    kind : ARRAY[1..4] OF DINT;
    temperature : ARRAY[1..4] OF REAL;
    exposure : ARRAY[1..4] OF REAL;
    rack : ARRAY[1..6] OF BOOL;
    rackTemp : ARRAY[1..6] OF DINT;
    i : DINT;
    emptySlot : DINT;
    emptyRack : DINT;
    coolRack : DINT;
    readySlot : DINT;
    hottestExposure : REAL;
    air : REAL;
    tau : REAL;
    nearDeadline : BOOL;
    pending : BOOL;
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
rackTemp[1] := D40;
rackTemp[2] := D41;
rackTemp[3] := D42;
rackTemp[4] := D43;
rackTemp[5] := D44;
rackTemp[6] := D45;
air := DINT_TO_REAL(D10) / 10.0;
emptySlot := 0;
emptyRack := 0;
coolRack := 0;
readySlot := 0;
hottestExposure := -1.0;
nearDeadline := FALSE;

FOR i := 1 TO 4 DO
    IF occupied[i] THEN
        IF NOT wasOccupied[i] THEN
            temperature[i] := 25.0;
            exposure[i] := 0.0;
        ELSE
            CASE kind[i] OF
                1: tau := 150.0;
                2: tau := 250.0;
                ELSE tau := 400.0;
            END_CASE;
            temperature[i] := air + (temperature[i] - air) * EXP(-0.1 / tau);
            IF temperature[i] >= 180.0 THEN
                exposure[i] := exposure[i] + 0.1;
            END_IF;
        END_IF;
        IF exposure[i] >= 80.0 THEN
            nearDeadline := TRUE;
        END_IF;
        IF (exposure[i] >= 125.0) AND (exposure[i] > hottestExposure) THEN
            hottestExposure := exposure[i];
            readySlot := i;
        END_IF;
    ELSE
        temperature[i] := 25.0;
        exposure[i] := 0.0;
        IF emptySlot = 0 THEN emptySlot := i; END_IF;
    END_IF;
    wasOccupied[i] := occupied[i];
END_FOR;

FOR i := 1 TO 6 DO
    IF NOT rack[i] THEN
        IF emptyRack = 0 THEN emptyRack := i; END_IF;
    ELSIF rackTemp[i] <= 490 THEN
        IF coolRack = 0 THEN coolRack := i; END_IF;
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

IF NOT pending AND NOT X1 THEN
    IF (readySlot > 0) AND (emptyRack > 0) THEN
        D20 := 2;
        D21 := readySlot;
        D22 := emptyRack;
        Y1 := TRUE;
    ELSIF coolRack > 0 THEN
        D20 := 3;
        D22 := coolRack;
        Y1 := TRUE;
    ELSIF (emptySlot > 0) AND X0 AND NOT nearDeadline THEN
        D20 := 1;
        D21 := emptySlot;
        kind[emptySlot] := D0;
        Y1 := TRUE;
    END_IF;
    IF Y1 THEN
        pending := TRUE;
        sawBusy := FALSE;
    END_IF;
END_IF;
END_PROGRAM
