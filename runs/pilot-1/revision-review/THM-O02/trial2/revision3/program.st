PROGRAM OvenCell
VAR
    // State variables
    bBusy             : BOOL := FALSE;
    bLastJobDone      : BOOL := FALSE;
    bJobPending       : BOOL := FALSE;
    
    iLastJobType      : INT := 0;
    iLastJobSlot      : INT := 0;
    iLastJobRack      : INT := 0;
    iPendingType      : INT := 0;
    
    // Slot tracking: type and scan when loaded
    iSlotType         : ARRAY[1..4] OF INT := [0, 0, 0, 0];
    iSlotLoadScan     : ARRAY[1..4] OF INT := [0, 0, 0, 0];
    
    // Rack tracking: type and scan when unloaded
    iRackType         : ARRAY[1..6] OF INT := [0, 0, 0, 0, 0, 0];
    iRackUnloadScan   : ARRAY[1..6] OF INT := [0, 0, 0, 0, 0, 0];
    
    iTotalParts       : INT := 0;
    iPartsSent        : INT := 0;
    iScanCount        : INT := 0;
    
    // Calculated states
    iFreeSlot         : INT := 0;
    iFreeRack         : INT := 0;
    iReadySlot        : INT := 0;
    iReadyRack        : INT := 0;
    
    rOvenTempC        : REAL;
    rPartTempC        : REAL;
    rTau              : REAL;
    rDelta            : REAL;
    
    iWait             : INT;
    iType             : INT;
    rExpFactor        : REAL;
END_VAR

iScanCount := iScanCount + 1;

// Initialize total parts on first scan
IF iScanCount = 1 THEN
    iTotalParts := D1;
END_IF;

// Detect robot completion (falling edge of X1)
IF NOT X1 AND bBusy THEN
    bBusy := FALSE;
    bLastJobDone := TRUE;
END_IF;

IF X1 AND NOT bBusy THEN
    bBusy := TRUE;
END_IF;

// Handle job completion
IF bLastJobDone THEN
    bLastJobDone := FALSE;
    
    iLastJobType := D2;
    
    // Determine slot/rack based on job type
    IF iLastJobType = 1 THEN
        // Load completed - part is now in oven
        IF iLastJobSlot >= 1 AND iLastJobSlot <= 4 THEN
            iSlotType[iLastJobSlot] := iPendingType;
            iSlotLoadScan[iLastJobSlot] := iScanCount;
        END_IF;
    ELSIF iLastJobType = 2 THEN
        // Unload completed - part is now on rack
        IF iLastJobRack >= 1 AND iLastJobRack <= 6 THEN
            iRackType[iLastJobRack] := iSlotType[iLastJobSlot];
            iRackUnloadScan[iLastJobRack] := iScanCount;
        END_IF;
        // Clear slot
        IF iLastJobSlot >= 1 AND iLastJobSlot <= 4 THEN
            iSlotType[iLastJobSlot] := 0;
            iSlotLoadScan[iLastJobSlot] := 0;
        END_IF;
    ELSIF iLastJobType = 3 THEN
        // Send completed
        IF iLastJobRack >= 1 AND iLastJobRack <= 6 THEN
            iRackType[iLastJobRack] := 0;
            iRackUnloadScan[iLastJobRack] := 0;
        END_IF;
        iPartsSent := iPartsSent + 1;
    END_IF;
END_IF;

// Find free slot
iFreeSlot := 0;
IF NOT X10 THEN iFreeSlot := 1;
ELSIF NOT X11 THEN iFreeSlot := 2;
ELSIF NOT X12 THEN iFreeSlot := 3;
ELSIF NOT X13 THEN iFreeSlot := 4;
END_IF;

// Find free rack
iFreeRack := 0;
IF NOT X20 THEN iFreeRack := 1;
ELSIF NOT X21 THEN iFreeRack := 2;
ELSIF NOT X22 THEN iFreeRack := 3;
ELSIF NOT X23 THEN iFreeRack := 4;
ELSIF NOT X24 THEN iFreeRack := 5;
ELSIF NOT X25 THEN iFreeRack := 6;
END_IF;

// Determine if a part in oven is ready to unload
// We estimate temperature using first-order lag.
// T_part = T_oven + (T_start - T_oven) * exp(-t / tau)
// Where t is time in oven.
// We want T_part >= 180.
// Since we don't know T_start (it's 25C), we can estimate.
// Actually, simpler: Track time in oven. 
// Part 1 (tau=150): reaches 180 quickly.
// Part 3 (tau=400): reaches 180 slowly.
//
// Let's calculate estimated temperature for each occupied slot.
iReadySlot := 0;

rOvenTempC := INT_TO_REAL(D10) * 0.1;

IF X10 AND iSlotType[1] > 0 THEN
    iWait := iScanCount - iSlotLoadScan[1];
    iType := iSlotType[1];
    IF iType = 1 THEN rTau := 150.0;
    ELSIF iType = 2 THEN rTau := 250.0;
    ELSE rTau := 400.0; END_IF;
    
    rExpFactor := EXP(-REAL_TO_INT(iWait) * 0.1 / rTau);
    rPartTempC := 25.0 + (rOvenTempC - 25.0) * (1.0 - rExpFactor);
    IF rPartTempC >= 180.0 THEN
        iReadySlot := 1;
    END_IF;
END_IF;

IF X11 AND iSlotType[2] > 0 AND iReadySlot = 0 THEN
    iWait := iScanCount - iSlotLoadScan[2];
    iType := iSlotType[2];
    IF iType = 1 THEN rTau := 150.0;
    ELSIF iType = 2 THEN rTau := 250.0;
    ELSE rTau := 400.0; END_IF;
    
    rExpFactor := EXP(-REAL_TO_INT(iWait) * 0.1 / rTau);
    rPartTempC := 25.0 + (rOvenTempC - 25.0) * (1.0 - rExpFactor);
    IF rPartTempC >= 180.0 THEN
        iReadySlot := 2;
    END_IF;
END_IF;

IF X12 AND iSlotType[3] > 0 AND iReadySlot = 0 THEN
    iWait := iScanCount - iSlotLoadScan[3];
    iType := iSlotType[3];
    IF iType = 1 THEN rTau := 150.0;
    ELSIF iType = 2 THEN rTau := 250.0;
    ELSE rTau := 400.0; END_IF;
    
    rExpFactor := EXP(-REAL_TO_INT(iWait) * 0.1 / rTau);
    rPartTempC := 25.0 + (rOvenTempC - 25.0) * (1.0 - rExpFactor);
    IF rPartTempC >= 180.0 THEN
        iReadySlot := 3;
    END_IF;
END_IF;

IF X13 AND iSlotType[4] > 0 AND iReadySlot = 0 THEN
    iWait := iScanCount - iSlotLoadScan[4];
    iType := iSlotType[4];
    IF iType = 1 THEN rTau := 150.0;
    ELSIF iType = 2 THEN rTau := 250.0;
    ELSE rTau := 400.0; END_IF;
    
    rExpFactor := EXP(-REAL_TO_INT(iWait) * 0.1 / rTau);
    rPartTempC := 25.0 + (rOvenTempC - 25.0) * (1.0 - rExpFactor);
    IF rPartTempC >= 180.0 THEN
        iReadySlot := 4;
    END_IF;
END_IF;

// Determine if a part on rack is ready to send (cooled to <= 50C)
// We use the pyrometer inputs D40-D45 for this.
iReadyRack := 0;
IF X20 AND D40 <= 500 THEN iReadyRack := 1; END_IF;
IF X21 AND D41 <= 500 AND iReadyRack = 0 THEN iReadyRack := 2; END_IF;
IF X22 AND D42 <= 500 AND iReadyRack = 0 THEN iReadyRack := 3; END_IF;
IF X23 AND D43 <= 500 AND iReadyRack = 0 THEN iReadyRack := 4; END_IF;
IF X24 AND D44 <= 500 AND iReadyRack = 0 THEN iReadyRack := 5; END_IF;
IF X25 AND D45 <= 500 AND iReadyRack = 0 THEN iReadyRack := 6; END_IF;

// Robot Job Logic
// Priority: 1. Unload (if ready), 2. Send (if cooled), 3. Load (if available)
// Constraint: Robot must not be busy.

IF NOT X1 THEN
    Y1 := FALSE;
    
    IF iReadySlot > 0 AND iFreeRack > 0 THEN
        // Unload
        D20 := 2;
        D21 := iReadySlot;
        D22 := iFreeRack;
        
        iLastJobSlot := iReadySlot;
        iLastJobRack := iFreeRack;
        
        Y1 := TRUE;
        
    ELSIF iReadyRack > 0 THEN
        // Send
        D20 := 3;
        D21 := 0;
        D22 := iReadyRack;
        
        iLastJobSlot := 0;
        iLastJobRack := iReadyRack;
        
        Y1 := TRUE;
        
    ELSIF X0 AND iFreeSlot > 0 THEN
        // Load
        D20 := 1;
        D21 := iFreeSlot;
        D22 := 0;
        
        iLastJobSlot := iFreeSlot;
        iLastJobRack := 0;
        iPendingType := D0;
        
        Y1 := TRUE;
        
    END_IF;
END_IF;

END_PROGRAM
