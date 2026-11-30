PROGRAM BatchOven
VAR
    occupied : ARRAY[1..4] OF BOOL;
    previous : ARRAY[1..4] OF BOOL;
    rack : ARRAY[1..6] OF BOOL;
    rackTemperature : ARRAY[1..6] OF DINT;
    kind : ARRAY[1..4] OF DINT;
    temperature : ARRAY[1..4] OF LREAL;
    exposure : ARRAY[1..4] OF LREAL;
    i : INT;
    emptySlot : INT;
    emptyRack : INT;
    coolRack : INT;
    readySlot : INT;
    greatest : LREAL;
    largestExposure : LREAL;
    air : LREAL;
    lastAir : LREAL;
    meanAir : LREAL;
    oldTemperature : LREAL;
    tau : LREAL;
    fraction : LREAL;
    initialized : BOOL;
    outstanding : BOOL;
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
rackTemperature[1] := D40;
rackTemperature[2] := D41;
rackTemperature[3] := D42;
rackTemperature[4] := D43;
rackTemperature[5] := D44;
rackTemperature[6] := D45;
air := DINT_TO_LREAL(D10) / 10.0;
IF NOT initialized THEN
    initialized := TRUE;
    lastAir := air;
END_IF;
meanAir := (lastAir + air) / 2.0;
lastAir := air;

emptySlot := 0;
readySlot := 0;
greatest := -1.0;
largestExposure := 0.0;
FOR i := 1 TO 4 DO
    IF occupied[i] THEN
        IF NOT previous[i] THEN
            temperature[i] := 25.0;
            exposure[i] := 0.0;
        ELSE
            CASE kind[i] OF
                1: tau := 150.0;
                2: tau := 250.0;
                ELSE tau := 400.0;
            END_CASE;
            oldTemperature := temperature[i];
            temperature[i] := meanAir + (oldTemperature - meanAir) * EXP(-0.1 / tau);
            IF oldTemperature >= 180.0 AND temperature[i] >= 180.0 THEN
                exposure[i] := exposure[i] + 0.1;
            ELSIF oldTemperature < 180.0 AND temperature[i] >= 180.0 THEN
                fraction := (temperature[i] - 180.0) / (temperature[i] - oldTemperature);
                exposure[i] := exposure[i] + 0.1 * fraction;
            ELSIF oldTemperature >= 180.0 AND temperature[i] < 180.0 THEN
                fraction := (oldTemperature - 180.0) / (oldTemperature - temperature[i]);
                exposure[i] := exposure[i] + 0.1 * fraction;
            END_IF;
        END_IF;
        largestExposure := MAX(largestExposure, exposure[i]);
        IF exposure[i] >= 123.0 AND exposure[i] > greatest THEN
            greatest := exposure[i];
            readySlot := i;
        END_IF;
    ELSE
        IF emptySlot = 0 THEN emptySlot := i; END_IF;
        exposure[i] := 0.0;
        temperature[i] := 25.0;
    END_IF;
    previous[i] := occupied[i];
END_FOR;

emptyRack := 0;
coolRack := 0;
FOR i := 1 TO 6 DO
    IF NOT rack[i] THEN
        IF emptyRack = 0 THEN emptyRack := i; END_IF;
    ELSIF rackTemperature[i] <= 490 THEN
        IF coolRack = 0 THEN coolRack := i; END_IF;
    END_IF;
END_FOR;

Y1 := FALSE;
IF outstanding THEN
    IF X1 THEN sawBusy := TRUE; END_IF;
    IF sawBusy AND NOT X1 THEN
        outstanding := FALSE;
        sawBusy := FALSE;
    END_IF;
END_IF;

IF NOT outstanding AND NOT X1 THEN
    IF readySlot <> 0 AND emptyRack <> 0 THEN
        D20 := 2;
        D21 := readySlot;
        D22 := emptyRack;
        Y1 := TRUE;
        outstanding := TRUE;
        sawBusy := FALSE;
    ELSIF coolRack <> 0 AND (largestExposure < 105.0 OR emptyRack = 0) THEN
        D20 := 3;
        D22 := coolRack;
        Y1 := TRUE;
        outstanding := TRUE;
        sawBusy := FALSE;
    ELSIF X0 AND emptySlot <> 0 AND largestExposure < 90.0 THEN
        D20 := 1;
        D21 := emptySlot;
        kind[emptySlot] := D0;
        Y1 := TRUE;
        outstanding := TRUE;
        sawBusy := FALSE;
    END_IF;
END_IF;
END_PROGRAM
