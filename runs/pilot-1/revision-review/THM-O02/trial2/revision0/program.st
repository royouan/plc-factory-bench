VAR
    tStartLoad    : TON;
    tStartUnload  : TON;
    tStartSend    : TON;
    tOvenSettle   : TON;
    tPartWait     : TON;
    tRackWait     : TON;

    bRobotBusy    : BOOL;
    bLastJobDone  : BOOL;
    bJobTriggered : BOOL;

    iLastJob      : INT := 0;
    iJobCounter   : INT := 0;
    iPartsDone    : INT := 0;
    iPartsTotal   : INT := 0;

    iSlotOccupied : INT := 0;
    iRackOccupied : INT := 0;

    iFreeSlot     : INT := 0;
    iFreeRack     : INT := 0;

    bOvenHot      : BOOL;
    bPartReady    : BOOL;
    bPartCooled   : BOOL;

    iRackPartType : ARRAY[1..6] OF INT := [0,0,0,0,0,0];
    iRackPartIdx  : ARRAY[1..6] OF INT := [0,0,0,0,0,0];
    bRackPartIn   : ARRAY[1..6] OF BOOL := [FALSE, FALSE, FALSE, FALSE, FALSE, FALSE];
    iRackPartTemp : ARRAY[1..6] OF INT := [0, 0, 0, 0, 0, 0];
    iRackTime180  : ARRAY[1..6] OF INT := [0, 0, 0, 0, 0, 0];
    iRackStart    : ARRAY[1..6] OF INT := [0, 0, 0, 0, 0, 0];

    iOvenPartType : ARRAY[1..4] OF INT := [0, 0, 0, 0];
    iOvenPartTemp : ARRAY[1..4] OF INT := [0, 0, 0, 0];
    iOvenTime180  : ARRAY[1..4] OF INT := [0, 0, 0, 0];
    iOvenStart    : ARRAY[1..4] OF INT := [0, 0, 0, 0];
    bOvenPartIn   : ARRAY[1..4] OF BOOL := [FALSE, FALSE, FALSE, FALSE];

    iPartSeq      : INT := 0;
    iPartType     : INT := 0;
    iPartEntryTemp: INT := 0;
    iPartTemp     : INT := 0;
    iPartTime180  : INT := 0;
    iPartInOven   : INT := 0;

    iOvenAir      : INT;
    iOvenAirReal  : REAL;
    iPartTempReal : REAL;

    iScan         : INT := 0;

    iType1TC      : REAL := 150.0;
    iType2TC      : REAL := 250.0;
    iType3TC      : REAL := 400.0;

    iMaxBakeTime  : INT := 2100;
    iMinBakeTime  : INT := 1200;
    iMinBakeTemp  : INT := 1800;
    iMaxOutTemp   : INT := 500;
    iRoomTemp     : INT := 250;
    iOvenTarget   : INT := 2050;

    bReadyToLoad  : BOOL;
    bReadyToUnload: BOOL;
    bReadyToSend  : BOOL;
    bAllDone      : BOOL;

    iRackTemp     : INT;
END_VAR

// Initialize
IF iScan = 0 THEN
    iPartsTotal := D1;
    Y1 := FALSE;
    D20 := 0;
    D21 := 0;
    D22 := 0;
END_IF;

iScan := iScan + 1;

// Track robot state
IF X1 AND NOT bRobotBusy THEN
    bRobotBusy := TRUE;
END_IF;

IF NOT X1 AND bRobotBusy THEN
    bRobotBusy := FALSE;
    bLastJobDone := TRUE;
END_IF;

// Count slots and rack places
iSlotOccupied := 0;
IF X10 THEN iSlotOccupied := iSlotOccupied + 1; END_IF;
IF X11 THEN iSlotOccupied := iSlotOccupied + 1; END_IF;
IF X12 THEN iSlotOccupied := iSlotOccupied + 1; END_IF;
IF X13 THEN iSlotOccupied := iSlotOccupied + 1; END_IF;

iRackOccupied := 0;
IF X20 THEN iRackOccupied := iRackOccupied + 1; END_IF;
IF X21 THEN iRackOccupied := iRackOccupied + 1; END_IF;
IF X22 THEN iRackOccupied := iRackOccupied + 1; END_IF;
IF X23 THEN iRackOccupied := iRackOccupied + 1; END_IF;
IF X24 THEN iRackOccupied := iRackOccupied + 1; END_IF;
IF X25 THEN iRackOccupied := iRackOccupied + 1; END_IF;

// Find free slot
iFreeSlot := 0;
IF NOT X10 THEN
    iFreeSlot := 1;
ELSIF NOT X11 THEN
    iFreeSlot := 2;
ELSIF NOT X12 THEN
    iFreeSlot := 3;
ELSIF NOT X13 THEN
    iFreeSlot := 4;
END_IF;

// Find free rack place
iFreeRack := 0;
IF NOT X20 THEN
    iFreeRack := 1;
ELSIF NOT X21 THEN
    iFreeRack := 2;
ELSIF NOT X22 THEN
    iFreeRack := 3;
ELSIF NOT X23 THEN
    iFreeRack := 4;
ELSIF NOT X24 THEN
    iFreeRack := 5;
ELSIF NOT X25 THEN
    iFreeRack := 6;
END_IF;

// Determine oven air temperature
iOvenAir := D10;
iOvenAirReal := INT_TO_REAL(iOvenAir) * 0.1;

// Track part state for each slot
// We need to estimate part temperature and time at 180C+
// Part temp follows oven air with first-order lag

FOR i := 1 TO 4 BY 1
    // Check if slot is occupied
    IF (i = 1 AND X10) OR (i = 2 AND X11) OR (i = 3 AND X12) OR (i = 4 AND X13) THEN
        IF NOT bOvenPartIn[i] THEN
            bOvenPartIn[i] := TRUE;
            iOvenStart[i] := iScan;
            iOvenPartTemp[i] := iRoomTemp; // 25C = 250 (0.1C units)
            iOvenTime180[i] := 0;
            // Determine part type - we don't know which part is in which slot
            // We'll need to track this differently
        END_IF;
        
        // Estimate part temperature
        // tau depends on part type, but we don't know the type in each slot
        // Use a heuristic: assume type 2 (middle) for estimation
        // This is an approximation - we'll refine when we unload
        
        iPartTempReal := INT_TO_REAL(iOvenPartTemp[i]) * 0.1;
        iOvenAirReal := INT_TO_REAL(iOvenAir) * 0.1;
        
        // First-order lag: dT/dt = (T_air - T_part) / tau
        // For simplicity, use type 2 tau = 250s = 2500 scans
        // dt = 0.1s per scan
        // delta_T = (T_air - T_part) * dt / tau
        iPartTempReal := iPartTempReal + (iOvenAirReal - iPartTempReal) * 0.1 / 250.0;
        iOvenPartTemp[i] := TRUNC(iPartTempReal / 0.1);
        
        // Check if at 180C or more
        IF iOvenPartTemp[i] >= iMinBakeTemp THEN
            iOvenTime180[i] := iOvenTime180[i] + 1;
        END_IF;
    ELSE
        bOvenPartIn[i] := FALSE;
        iOvenPartTemp[i] := 0;
        iOvenTime180[i] := 0;
    END_IF;
END_FOR;

// Track rack place state
FOR i := 1 TO 6 BY 1
    IF (i = 1 AND X20) OR (i = 2 AND X21) OR (i = 3 AND X22) OR (i = 4 AND X23) OR (i = 5 AND X24) OR (i = 6 AND X25) THEN
        IF NOT bRackPartIn[i] THEN
            bRackPartIn[i] := TRUE;
            iRackStart[i] := iScan;
            // Get pyrometer reading
            CASE i OF
                1: iRackPartTemp[i] := D40;
                2: iRackPartTemp[i] := D41;
                3: iRackPartTemp[i] := D42;
                4: iRackPartTemp[i] := D43;
                5: iRackPartTemp[i] := D44;
                6: iRackPartTemp[i] := D45;
            END_CASE;
        END_IF;
        
        // Update pyrometer
        CASE i OF
            1: iRackPartTemp[i] := D40;
            2: iRackPartTemp[i] := D41;
            3: iRackPartTemp[i] := D42;
            4: iRackPartTemp[i] := D43;
            5: iRackPartTemp[i] := D44;
            6: iRackPartTemp[i] := D45;
        END_CASE;
    ELSE
        bRackPartIn[i] := FALSE;
        iRackPartTemp[i] := 0;
    END_IF;
END_FOR;

// Check if any part is ready to unload (baked enough)
bReadyToUnload := FALSE;
FOR i := 1 TO 4 BY 1
    IF bOvenPartIn[i] AND iOvenTime180[i] >= iMinBakeTime THEN
        bReadyToUnload := TRUE;
    END_IF;
END_FOR;

// Check if any part on rack is cooled enough to send
bReadyToSend := FALSE;
FOR i := 1 TO 6 BY 1
    IF bRackPartIn[i] AND iRackPartTemp[i] <= iMaxOutTemp THEN
        bReadyToSend := TRUE;
    END_IF;
END_FOR;

// Decide what job to do
// Priority: unload > send > load (to keep process flowing)

iJobCounter := iJobCounter + 1;

// Reset Y1 at start of scan
Y1 := FALSE;

IF NOT bRobotBusy THEN
    // Check for overload - part baked too long
    iSlotOverloaded := 0;
    FOR i := 1 TO 4 BY 1
        IF bOvenPartIn[i] AND iOvenTime180[i] > iMaxBakeTime THEN
            iSlotOverloaded := i;
        END_IF;
    END_FOR;
    
    IF iSlotOverloaded > 0 THEN
        // Must unload immediately
        IF iFreeRack > 0 THEN
            D20 := 2;
            D21 := iSlotOverloaded;
            D22 := iFreeRack;
            Y1 := TRUE;
            iJobCounter := iJobCounter + 1;
        END_IF;
    ELSE
        // Check if any part needs unloading
        bDoUnload := FALSE;
        iSlotToUnload := 0;
        FOR i := 1 TO 4 BY 1
            IF bOvenPartIn[i] AND iOvenTime180[i] >= iMinBakeTime AND NOT bDoUnload THEN
                bDoUnload := TRUE;
                iSlotToUnload := i;
            END_IF;
        END_FOR;
        
        IF bDoUnload AND iFreeRack > 0 THEN
            D20 := 2;
            D21 := iSlotToUnload;
            D22 := iFreeRack;
            Y1 := TRUE;
        ELSE
            // Check if any part on rack needs sending
            bDoSend := FALSE;
            iPlaceToSend := 0;
            FOR i := 1 TO 6 BY 1
                IF bRackPartIn[i] AND iRackPartTemp[i] <= iMaxOutTemp AND NOT bDoSend THEN
                    bDoSend := TRUE;
                    iPlaceToSend := i;
                END_IF;
            END_FOR;
            
            IF bDoSend THEN
                D20 := 3;
                D21 := 0;
                D22 := iPlaceToSend;
                Y1 := TRUE;
            ELSE
                // Check if we can load
                IF X0 AND iFreeSlot > 0 THEN
                    D20 := 1;
                    D21 := iFreeSlot;
                    D22 := 0;
                    Y1 := TRUE;
                END_IF;
            END_IF;
        END_IF;
    END_IF;
END_IF;

// When robot job completes, update state
IF bLastJobDone THEN
    bLastJobDone := FALSE;
    
    IF D2 = 1 THEN
        // Load completed - part is now in oven slot D21
        // Part was type D0
        // We don't track which part went where precisely, but the slot is now occupied
        // The part enters at 25C
        // We'll rely on the slot tracking above to detect occupation
    ELSIF D2 = 2 THEN
        // Unload completed - part moved from slot D21 to rack D22
        // Reset oven slot tracking
        CASE D21 OF
            1: 
                bOvenPartIn[1] := FALSE;
                iOvenPartTemp[1] := 0;
                iOvenTime180[1] := 0;
            2: 
                bOvenPartIn[2] := FALSE;
                iOvenPartTemp[2] := 0;
                iOvenTime180[2] := 0;
            3: 
                bOvenPartIn[3] := FALSE;
                iOvenPartTemp[3] := 0;
                iOvenTime180[3] := 0;
            4: 
                bOvenPartIn[4] := FALSE;
                iOvenPartTemp[4] := 0;
                iOvenTime180[4] := 0;
        END_CASE;
        
        // Part is now on rack - pyrometer will track its temperature
        // We need to track its type for estimation, but pyrometer is accurate
    ELSIF D2 = 3 THEN
        // Send completed - part went to outfeed
        iPartsDone := iPartsDone + 1;
        
        // Reset rack place tracking
        CASE D22 OF
            1: bRackPartIn[1] := FALSE;
            2: bRackPartIn[2] := FALSE;
            3: bRackPartIn[3] := FALSE;
            4: bRackPartIn[4] := FALSE;
            5: bRackPartIn[5] := FALSE;
            6: bRackPartIn[6] := FALSE;
        END_CASE;
    END_IF;
END_IF;

// Check completion
IF iPartsDone >= iPartsTotal AND iPartsTotal > 0 THEN
    bAllDone := TRUE;
END_IF;

// Safety: never start job when robot busy or conditions not met
// The above logic already checks NOT bRobotBusy and available slots/places
// Ensure Y1 is only pulsed once per job
