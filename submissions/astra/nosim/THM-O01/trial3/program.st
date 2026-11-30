PROGRAM BatchOven
VAR
    occupied : ARRAY[1..4] OF BOOL;
    wasOccupied : ARRAY[1..4] OF BOOL;
    partType : ARRAY[1..4] OF DINT;
    temperature : ARRAY[1..4] OF REAL;
    hotSeconds : ARRAY[1..4] OF REAL;
    rack : ARRAY[1..6] OF BOOL;
    rackTemp : ARRAY[1..6] OF DINT;
    i : DINT;
    totalParts : DINT;
    emptySlot : DINT;
    emptyRack : DINT;
    cooledRack : DINT;
    urgentSlot : DINT;
    hottestDuration : REAL;
    air : REAL;
    tau : REAL;
    priorTemperature : REAL;
    crossingFraction : REAL;
    holdoff : DINT;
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
air := DINT_TO_REAL(D10) * 0.1;
emptySlot := 0;
emptyRack := 0;
cooledRack := 0;
urgentSlot := 0;
totalParts := 0;
hottestDuration := -1.0;

FOR i := 1 TO 4 DO
    IF occupied[i] THEN
        totalParts := totalParts + 1;
        IF NOT wasOccupied[i] THEN
            temperature[i] := 25.0;
            hotSeconds[i] := 0.0;
        ELSE
            CASE partType[i] OF
                1: tau := 150.0;
                2: tau := 250.0;
                ELSE tau := 400.0;
            END_CASE;
            priorTemperature := temperature[i];
            temperature[i] := air + (priorTemperature - air) * EXP(-0.1 / tau);
            IF priorTemperature >= 180.0 AND temperature[i] >= 180.0 THEN
                hotSeconds[i] := hotSeconds[i] + 0.1;
            ELSIF priorTemperature < 180.0 AND temperature[i] >= 180.0 THEN
                crossingFraction := (temperature[i] - 180.0) / (temperature[i] - priorTemperature);
                hotSeconds[i] := hotSeconds[i] + 0.1 * crossingFraction;
            ELSIF priorTemperature >= 180.0 AND temperature[i] < 180.0 THEN
                crossingFraction := (priorTemperature - 180.0) / (priorTemperature - temperature[i]);
                hotSeconds[i] := hotSeconds[i] + 0.1 * crossingFraction;
            END_IF;
        END_IF;
        IF hotSeconds[i] > hottestDuration THEN
            hottestDuration := hotSeconds[i];
            urgentSlot := i;
        END_IF;
    ELSE
        temperature[i] := 25.0;
        hotSeconds[i] := 0.0;
        IF emptySlot = 0 THEN emptySlot := i; END_IF;
    END_IF;
    wasOccupied[i] := occupied[i];
END_FOR;
FOR i := 1 TO 6 DO
    IF rack[i] THEN
        totalParts := totalParts + 1;
        IF rackTemp[i] <= 490 AND cooledRack = 0 THEN cooledRack := i; END_IF;
    ELSIF emptyRack = 0 THEN
        emptyRack := i;
    END_IF;
END_FOR;

Y1 := FALSE;
IF holdoff > 0 THEN
    holdoff := holdoff - 1;
ELSIF NOT X1 THEN
    IF urgentSlot > 0 AND hottestDuration >= 115.0 AND emptyRack > 0 THEN
        D20 := 2;
        D21 := urgentSlot;
        D22 := emptyRack;
        Y1 := TRUE;
        holdoff := 2;
    ELSIF hottestDuration < 95.0 THEN
        IF cooledRack > 0 THEN
            D20 := 3;
            D22 := cooledRack;
            Y1 := TRUE;
            holdoff := 2;
        ELSIF X0 AND emptySlot > 0 AND totalParts < 6 THEN
            partType[emptySlot] := D0;
            D20 := 1;
            D21 := emptySlot;
            Y1 := TRUE;
            holdoff := 2;
        END_IF;
    END_IF;
END_IF;
END_PROGRAM
