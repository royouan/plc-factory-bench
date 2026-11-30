PROGRAM OvenCell
VAR
    // State tracking
    bBusy             : BOOL := FALSE;
    bWasBusy          : BOOL := FALSE;
    bJobCompleted     : BOOL := FALSE;
    
    // Job parameters from previous command
    iLastJobCmd       : INT := 0;
    iLastJobSlot      : INT := 0;
    iLastJobRack      : INT := 0;
    
    // Slot tracking: type and scan when loaded
    iSlotType         : ARRAY[1..4] OF INT := [0, 0, 0, 0];
    iSlotLoadScan     : ARRAY[1..4] OF INT := [0, 0, 0, 0];
    
    // Rack tracking
    iRackType         : ARRAY[1..6] OF INT := [0, 0, 0, 0, 0, 0];
    
    iTotalParts       : INT := 0;
    iPartsSent        : INT := 0;
    iScanCount        : INT := 0;
    
    // Calculated states
    iFreeSlot         : INT := 0;
    iFreeRack         : INT := 0;
    iReadySlot        : INT := 0;
    iReadyRack        : INT := 0;
    
    // Temp calculation variables
    rOvenTempC        : REAL;
    rPartTempC        : REAL;
    rTau              : REAL;
    rTimeSec          : REAL;
    rExpFactor        : REAL;
    
    iWaitScans        : INT;
    iType             : INT;
END_VAR

iScanCount := iScanCount + 1;

// Initialize total parts on first scan
IF iScanCount = 1 THEN
    iTotalParts := D1;
END_IF;

// Detect robot state changes
bBusy := X1;

// Detect falling edge of robot busy (job completed)
IF NOT bBusy AND bWasBusy THEN
    bJobCompleted := TRUE;
END_IF;
bWasBusy := bBusy;

// Handle job completion
IF bJobCompleted THEN
    bJobCompleted := FALSE;
    
    // Use the job info we stored when we sent the command
    IF iLastJobCmd = 1 THEN
        // Load completed
        IF iLastJobSlot >= 1 AND iLastJobSlot <= 4 THEN
            iSlotType[iLastJobSlot] := D0;
            iSlotLoadScan[iLastJobSlot] := iScanCount;
        END_IF;
    ELSIF iLastJobCmd = 2 THEN
        // Unload completed
        IF iLastJobRack >= 1 AND iLastJobRack <= 6 THEN
            iRackType[iLastJobRack] := iSlotType[iLastJobSlot];
        END_IF;
        IF iLastJobSlot >= 1 AND iLastJobSlot <= 4 THEN
            iSlotType[iLastJobSlot] := 0;
            iSlotLoadScan[iLastJobSlot] := 0;
        END_IF;
    ELSIF iLastJobCmd = 3 THEN
        // Send completed
        IF iLastJobRack >= 1 AND iLastJobRack <= 6 THEN
            iRackType[iLastJobRack] := 0;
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
// Estimate temperature using first-order lag
iReadySlot := 0;
rOvenTempC := INT_TO_REAL(D10) * 0.1;

IF X10 AND iSlotType[1] > 0 THEN
    iWaitScans := iScanCount - iSlotLoadScan[1];
    iType := iSlotType[1];
    IF iType = 1 THEN rTau := 150.0;
    ELSIF iType = 2 THEN rTau := 250.0;
    ELSE rTau := 400.0; END_IF;
    
    rTimeSec := INT_TO_REAL(iWaitScans) * 0.1;
    rExpFactor := EXP(-rTimeSec / rTau);
    rPartTempC := 25.0 + (rOvenTempC - 25.0) * (1.0 - rExpFactor);
    IF rPartTempC >= 180.0 THEN
        iReadySlot := 1;
    END_IF;
END_IF;

IF X11 AND iSlotType[2] > 0 AND iReadySlot = 0 THEN
    iWaitScans := iScanCount - iSlotLoadScan[2];
    iType := iSlotType[2];
    IF iType = 1 THEN rTau := 150.0;
    ELSIF iType = 2 THEN rTau := 250.0;
    ELSE rTau := 400.0; END_IF;
    
    rTimeSec := INT_TO_REAL(iWaitScans) * 0.1;
    rExpFactor := EXP(-rTimeSec / rTau);
    rPartTempC := 25.0 + (rOvenTempC - 25.0) * (1.0 - rExpFactor);
    IF rPartTempC >= 180.0 THEN
        iReadySlot := 2;
    END_IF;
END_IF;

IF X12 AND iSlotType[3] > 0 AND iReadySlot = 0 THEN
    iWaitScans := iScanCount - iSlotLoadScan[3];
    iType := iSlotType[3];
    IF iType = 1 THEN rTau := 150.0;
    ELSIF iType = 2 THEN rTau := 250.0;
    ELSE rTau := 400.0; END_IF;
    
    rTimeSec := INT_TO_REAL(iWaitScans) * 0.1;
    rExpFactor := EXP(-rTimeSec / rTau);
    rPartTempC := 25.0 + (rOvenTempC - 25.0) * (1.0 - rExpFactor);
    IF rPartTempC >= 180.0 THEN
        iReadySlot := 3;
    END_IF;
END_IF;

IF X13 AND iSlotType[4] > 0 AND iReadySlot = 0 THEN
    iWaitScans := iScanCount - iSlotLoadScan[4];
    iType := iSlotType[4];
    IF iType = 1 THEN rTau := 150.0;
    ELSIF iType = 2 THEN rTau := 250.0;
    ELSE rTau := 400.0; END_IF;
    
    rTimeSec := INT_TO_REAL(iWaitScans) * 0.1;
    rExpFactor := EXP(-rTimeSec / rTau);
    rPartTempC := 25.0 + (rOvenTempC - 25.0) * (1.0 - rExpFactor);
    IF rPartTempC >= 180.0 THEN
        iReadySlot := 4;
    END_IF;
END_IF;

// Determine if a part on rack is ready to send (cooled to <= 50C)
// Use pyrometer inputs D40-D45 (0.1 C units, so 50C = 500)
iReadyRack := 0;
IF X20 AND D40 <= 500 THEN iReadyRack := 1; END_IF;
IF X21 AND D41 <= 500 AND iReadyRack = 0 THEN iReadyRack := 2; END_IF;
IF X22 AND D42 <= 500 AND iReadyRack = 0 THEN iReadyRack := 3; END_IF;
IF X23 AND D43 <= 500 AND iReadyRack = 0 THEN iReadyRack := 4; END_IF;
IF X24 AND D44 <= 500 AND iReadyRack = 0 THEN iReadyRack := 5; END_IF;
IF X25 AND D45 <= 500 AND iReadyRack = 0 THEN iReadyRack := 6; END_IF;

// Robot Job Logic
// Only request job when robot is not busy
IF NOT bBusy THEN
    Y1 := FALSE;
    
    // Priority 1: Unload if part is ready and there's a free rack
    IF iReadySlot > 0 AND iFreeRack > 0 THEN
        D20 := 2;
        D21 := iReadySlot;
        D22 := iFreeRack;
        iLastJobCmd := 2;
        iLastJobSlot := iReadySlot;
        iLastJobRack := iFreeRack;
        Y1 := TRUE;
        
    // Priority 2: Send if part is cooled
    ELSIF iReadyRack > 0 THEN
        D20 := 3;
        D21 := 0;
        D22 := iReadyRack;
        iLastJobCmd := 3;
        iLastJobSlot := 0;
        iLastJobRack := iReadyRack;
        Y1 := TRUE;
        
    // Priority 3: Load if part available and slot free
    ELSIF X0 AND iFreeSlot > 0 THEN
        D20 := 1;
        D21 := iFreeSlot;
        D22 := 0;
        iLastJobCmd := 1;
        iLastJobSlot := iFreeSlot;
        iLastJobRack := 0;
        Y1 := TRUE;
        
    ELSE
        // No job to do
        D20 := 0;
        D21 := 0;
        D22 := 0;
    END_IF;
ELSE
    // Robot is busy, don't change outputs
    Y1 := FALSE;
END_IF;

END_PROGRAM
