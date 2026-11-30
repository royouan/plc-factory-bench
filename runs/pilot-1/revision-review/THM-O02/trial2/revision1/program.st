PROGRAM Main
VAR
    // Function Blocks
    tRobotBusy : TOF;
    
    // State machine states
    eState     : INT := 0;  // 0=IDLE, 1=LOADING, 2=BAKING, 3=UNLOADING, 4=COOLING, 5=SENDING, 6=DONE
    
    // Robot job memory
    iLastJob   : INT := 0;
    iJobSlot   : INT := 0;
    iJobRack   : INT := 0;
    
    // Timing
    iScanCount : INT := 0;
    
    // Tracking parts
    iPartsSent : INT := 0;
    iTotalParts: INT := 0;
    
    // Oven state estimation
    // Since we can't measure part temp in oven, we estimate based on time and oven temp
    // We need to track when each part entered to estimate its temperature
    
    // Part entry times (scan count when part was loaded into slot)
    iPartEntryScan : ARRAY[1..4] OF INT := [0, 0, 0, 0];
    
    // Part types in slots
    iPartType : ARRAY[1..4] OF INT := [0, 0, 0, 0];
    
    // Track which rack place holds which type for cooldown estimation
    iRackPartType : ARRAY[1..6] OF INT := [0, 0, 0, 0, 0, 0];
    iRackEntryScan: ARRAY[1..6] OF INT := [0, 0, 0, 0, 0, 0];
    
    // Flags
    bRobotWasBusy : BOOL := FALSE;
    bJobRequested : BOOL := FALSE;
    
    // Helpers
    iFreeSlot   : INT := 0;
    iFreeRack   : INT := 0;
    iReadySlot  : INT := 0;  // Slot with part ready to unload
    iReadyRack  : INT := 0;  // Rack place with part ready to send
    
    // Estimated temps
    rPartTemp : REAL;
    rOvenTemp : REAL;
    rTime180  : REAL; // seconds at 180C+
    iTime180  : INT;
    iEstTemp  : INT;
    
    // Cooling estimation
    rCoolTemp : REAL;
    iEstCoolTemp : INT;
    
    // Constants
    iOvenSetpoint : INT := 2050; // 205C in 0.1C units
    iMinBakeTemp  : INT := 1800; // 180C
    iMinBakeTime  : INT := 1200; // 120s in 0.1s units (scans)
    iMaxBakeTime  : INT := 2100; // 210s
    iMaxOutTemp   : INT := 500;  // 50C
    iRoomTemp     : INT := 250;  // 25C
END_VAR

iScanCount := iScanCount + 1;

// Initialize total parts
IF iScanCount = 1 THEN
    iTotalParts := D1;
END_IF;

// Detect robot job completion via falling edge of X1
IF X1 AND NOT bRobotWasBusy THEN
    // Robot started
    bJobRequested := FALSE;
    Y1 := FALSE;
END_IF;

IF NOT X1 AND bRobotWasBusy THEN
    // Robot finished
    iLastJob := D2;
    
    // Update state based on last job
    IF iLastJob = 1 THEN
        // Load completed - part is now in oven
        eState := 2; // BAKING
    ELSIF iLastJob = 2 THEN
        // Unload completed - part is now on rack
        eState := 4; // COOLING
    ELSIF iLastJob = 3 THEN
        // Send completed - part went to outfeed
        iPartsSent := iPartsSent + 1;
        
        // Check if all parts done
        IF iPartsSent >= iTotalParts THEN
            eState := 6; // DONE
        ELSE
            eState := 0; // IDLE
        END_IF;
    END_IF;
END_IF;

bRobotWasBusy := X1;

// Reset Y1 when not requesting
IF NOT bJobRequested THEN
    Y1 := FALSE;
END_IF;

// Find free slot
iFreeSlot := 0;
IF NOT X10 THEN iFreeSlot := 1;
ELSIF NOT X11 THEN iFreeSlot := 2;
ELSIF NOT X12 THEN iFreeSlot := 3;
ELSIF NOT X13 THEN iFreeSlot := 4;
END_IF;

// Find free rack place
iFreeRack := 0;
IF NOT X20 THEN iFreeRack := 1;
ELSIF NOT X21 THEN iFreeRack := 2;
ELSIF NOT X22 THEN iFreeRack := 3;
ELSIF NOT X23 THEN iFreeRack := 4;
ELSIF NOT X24 THEN iFreeRack := 5;
ELSIF NOT X25 THEN iFreeRack := 6;
END_IF;

// Estimate part temperatures in oven slots
// Part temp follows oven air with first-order lag: T_part = T_oven + (T_entry - T_oven) * exp(-t/tau)
// In discrete form for each scan (dt = 0.1s):
// T_part_new = T_oven + (T_part_old - T_oven) * exp(-dt/tau)
// We track estimated temp for each slot

rOvenTemp := INT_TO_REAL(D10) * 0.1;

IF X10 THEN
    // Estimate slot 1
    IF iPartType[1] = 1 THEN
        rTime180 := 150.0;
    ELSIF iPartType[1] = 2 THEN
        rTime180 := 250.0;
    ELSIF iPartType[1] = 3 THEN
        rTime180 := 400.0;
    ELSE
        rTime180 := 250.0; // Default
    END_IF;
    
    // For estimation, we need to track actual part temp
    // Since we don't have a memory of previous part temp in the oven,
    // we'll use the fact that parts enter at 25C and follow oven temp
    // After enough time, part temp approaches oven temp
    // Simple heuristic: if oven has been near setpoint for enough time, assume part is at 180C+
    // More accurate: estimate based on time in oven
    
    // For now, use a simplified model:
    // Part reaches 180C after approximately tau * ln((205-25)/(205-180)) = tau * ln(180/25) = tau * 1.979
    // Type 1: 150 * 1.979 ≈ 297s
    // Type 2: 250 * 1.979 ≈ 495s  
    // Type 3: 400 * 1.979 ≈ 792s
    
    // But door openings slow this down significantly.
    // Safer approach: only unload when oven temp has been high for a conservative time
    // Use 600s (6000 scans) as a conservative minimum bake time for any part type
    
    IF iPartEntryScan[1] > 0 THEN
        iTime180 := iScanCount - iPartEntryScan[1];
        IF iTime180 >= 6000 THEN
            iReadySlot := 1;
        END_IF;
    END_IF;
END_IF;

IF X11 THEN
    IF iPartEntryScan[2] > 0 THEN
        iTime180 := iScanCount - iPartEntryScan[2];
        IF iTime180 >= 6000 AND iReadySlot = 0 THEN
            iReadySlot := 2;
        END_IF;
    END_IF;
END_IF;

IF X12 THEN
    IF iPartEntryScan[3] > 0 THEN
        iTime180 := iScanCount - iPartEntryScan[3];
        IF iTime180 >= 6000 AND iReadySlot = 0 THEN
            iReadySlot := 3;
        END_IF;
    END_IF;
END_IF;

IF X13 THEN
    IF iPartEntryScan[4] > 0 THEN
        iTime180 := iScanCount - iPartEntryScan[4];
        IF iTime180 >= 6000 AND iReadySlot = 0 THEN
            iReadySlot := 4;
        END_IF;
    END_IF;
END_IF;

// Check rack places for parts that have cooled to <= 50C
iReadyRack := 0;
IF X20 AND D40 <= iMaxOutTemp THEN iReadyRack := 1; END_IF;
IF X21 AND D41 <= iMaxOutTemp AND iReadyRack = 0 THEN iReadyRack := 2; END_IF;
IF X22 AND D42 <= iMaxOutTemp AND iReadyRack = 0 THEN iReadyRack := 3; END_IF;
IF X23 AND D43 <= iMaxOutTemp AND iReadyRack = 0 THEN iReadyRack := 4; END_IF;
IF X24 AND D44 <= iMaxOutTemp AND iReadyRack = 0 THEN iReadyRack := 5; END_IF;
IF X25 AND D45 <= iMaxOutTemp AND iReadyRack = 0 THEN iReadyRack := 6; END_IF;

// State machine for robot job selection
// Priority: Unload (if part ready) > Send (if part cooled) > Load (if part available)

IF NOT X1 THEN
    // Robot is free
    
    // Check if all parts done
    IF iPartsSent >= iTotalParts AND iTotalParts > 0 THEN
        eState := 6;
    END_IF;
    
    IF eState <> 6 THEN
        // Priority 1: Unload if a part is ready
        IF iReadySlot > 0 AND iFreeRack > 0 THEN
            D20 := 2;
            D21 := iReadySlot;
            D22 := iFreeRack;
            bJobRequested := TRUE;
            Y1 := TRUE;
            iJobSlot := iReadySlot;
            iJobRack := iFreeRack;
            eState := 3; // UNLOADING
        ELSIF iReadyRack > 0 THEN
            // Priority 2: Send if a part is cooled
            D20 := 3;
            D21 := 0;
            D22 := iReadyRack;
            bJobRequested := TRUE;
            Y1 := TRUE;
            iJobRack := iReadyRack;
            eState := 5; // SENDING
        ELSIF X0 AND iFreeSlot > 0 THEN
            // Priority 3: Load if part available and slot free
            D20 := 1;
            D21 := iFreeSlot;
            D22 := 0;
            bJobRequested := TRUE;
            Y1 := TRUE;
            iJobSlot := iFreeSlot;
            eState := 1; // LOADING
        END_IF;
    END_IF;
END_IF;

// When load completes, record entry time and type
IF iLastJob = 1 AND X1 = FALSE THEN
    CASE iJobSlot OF
        1:
            iPartEntryScan[1] := iScanCount;
            iPartType[1] := D0;
        2:
            iPartEntryScan[2] := iScanCount;
            iPartType[2] := D0;
        3:
            iPartEntryScan[3] := iScanCount;
            iPartType[3] := D0;
        4:
            iPartEntryScan[4] := iScanCount;
            iPartType[4] := D0;
    END_CASE;
END_IF;

// When unload completes, record rack entry for tracking
IF iLastJob = 2 AND X1 = FALSE THEN
    // Determine what type was in the slot
    iRackPartType[iJobRack] := iPartType[iJobSlot];
    iRackEntryScan[iJobRack] := iScanCount;
    
    // Clear slot tracking
    CASE iJobSlot OF
        1:
            iPartEntryScan[1] := 0;
            iPartType[1] := 0;
        2:
            iPartEntryScan[2] := 0;
            iPartType[2] := 0;
        3:
            iPartEntryScan[3] := 0;
            iPartType[3] := 0;
        4:
            iPartEntryScan[4] := 0;
            iPartType[4] := 0;
    END_CASE;
END_IF;

// When send completes, clear rack tracking
IF iLastJob = 3 AND X1 = FALSE THEN
    iRackPartType[iJobRack] := 0;
    iRackEntryScan[iJobRack] := 0;
END_IF;
END_PROGRAM
