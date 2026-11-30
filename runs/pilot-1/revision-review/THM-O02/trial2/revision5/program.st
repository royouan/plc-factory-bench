PROGRAM OvenCell
VAR
    // Robot edge detection
    bBusy         : BOOL := FALSE;
    bWasBusy      : BOOL := FALSE;
    bJobDone      : BOOL := FALSE;
    
    // Last commanded job details (for state tracking on completion)
    iLastCmdType  : INT := 0;
    iLastCmdSlot  : INT := 0;
    iLastCmdRack  : INT := 0;
    
    // Slot tracking: Type and Scan count when loaded
    iSlotType     : ARRAY[1..4] OF INT := [0, 0, 0, 0];
    iSlotLoadScan : ARRAY[1..4] OF INT := [0, 0, 0, 0];
    
    // Rack tracking (optional, for debugging/state)
    iRackType     : ARRAY[1..6] OF INT := [0, 0, 0, 0, 0, 0];
    
    // Counters
    iTotalParts   : INT := 0;
    iPartsSent    : INT := 0;
    iScanCount    : INT := 0;
    
    // Search variables
    iFreeSlot     : INT := 0;
    iFreeRack     : INT := 0;
    iReadySlot    : INT := 0;
    iReadyRack    : INT := 0;
    
    // Estimation variables
    rOvenTempC    : REAL;
    rPartTempC    : REAL;
    rTau          : REAL;
    rTimeSec      : REAL;
    rExpFactor    : REAL;
    iWaitScans    : INT;
    iType         : INT;
END_VAR

iScanCount := iScanCount + 1;

// Initialize total parts
IF iScanCount = 1 THEN
    iTotalParts := D1;
END_IF;

// Robot State Edge Detection
bBusy := X1;
IF NOT bBusy AND bWasBusy THEN
    bJobDone := TRUE;
END_IF;
bWasBusy := bBusy;

// Process Job Completion
IF bJobDone THEN
    bJobDone := FALSE;
    
    IF iLastCmdType = 1 THEN
        // Load Completed: Part is in Oven
        IF iLastCmdSlot >= 1 AND iLastCmdSlot <= 4 THEN
            iSlotType[iLastCmdSlot] := D0;
            iSlotLoadScan[iLastCmdSlot] := iScanCount;
        END_IF;
    ELSIF iLastCmdType = 2 THEN
        // Unload Completed: Part moved from Oven to Rack
        IF iLastCmdRack >= 1 AND iLastCmdRack <= 6 THEN
            iRackType[iLastCmdRack] := iSlotType[iLastCmdSlot];
        END_IF;
        IF iLastCmdSlot >= 1 AND iLastCmdSlot <= 4 THEN
            iSlotType[iLastCmdSlot] := 0;
            iSlotLoadScan[iLastCmdSlot] := 0;
        END_IF;
    ELSIF iLastCmdType = 3 THEN
        // Send Completed: Part left Rack
        IF iLastCmdRack >= 1 AND iLastCmdRack <= 6 THEN
            iRackType[iLastCmdRack] := 0;
        END_IF;
        iPartsSent := iPartsSent + 1;
    END_IF;
END_IF;

// Find Free Slot
iFreeSlot := 0;
IF NOT X10 THEN iFreeSlot := 1;
ELSIF NOT X11 THEN iFreeSlot := 2;
ELSIF NOT X12 THEN iFreeSlot := 3;
ELSIF NOT X13 THEN iFreeSlot := 4;
END_IF;

// Find Free Rack Place
iFreeRack := 0;
IF NOT X20 THEN iFreeRack := 1;
ELSIF NOT X21 THEN iFreeRack := 2;
ELSIF NOT X22 THEN iFreeRack := 3;
ELSIF NOT X23 THEN iFreeRack := 4;
ELSIF NOT X24 THEN iFreeRack := 5;
ELSIF NOT X25 THEN iFreeRack := 6;
END_IF;

// Find Ready Slot (Part in Oven has reached 180C)
// We use a first-order lag model to estimate part temperature.
// To be safe against under-baking, we use a conservative estimate.
// The part temperature T(t) = T_oven + (T_initial - T_oven) * exp(-t/tau)
// Assuming T_initial = 25C.
// If we assume the oven is at setpoint (205C), we can solve for t when T=180C.
// However, the oven temp fluctuates.
// A safer, simpler heuristic that avoids complex integration of fluctuating temp:
// We track the time in the oven.
// For Type 1 (tau=150s), time to 180C from 25C at 205C oven is:
// 180 = 205 + (25-205)*exp(-t/150) => -25/180 = exp(-t/150) -> t ~ 235s
// For Type 3 (tau=400s), t ~ 610s.
// Given the door openings drop the oven temp, the effective heating is slower.
// The previous error showed parts being unloaded with 0s at 180C, which implies
// my previous logic might have failed to trigger at all or triggered way too late?
// Wait, the error said "0 s at 180 C". This usually means the part was unloaded before it ever reached 180C,
// OR the simulation tracks "time at 180C" and it was 0 because it never got there.
// But it also said "over-baked" for part 1.
// This suggests some parts were held too long (over-baked) while others were let go too early (under-baked) or the logic was inconsistent.
//
// Let's refine the readiness check.
// Instead of relying solely on the instantaneous oven temp D10 (which drops when door opens),
// we should estimate the *part* temperature more robustly.
//
// Strategy:
// We estimate the part temperature based on the current oven temperature and the time the part has been in the oven.
// To ensure we don't unload too early, we should require a margin.
// Let's calculate the estimated temp. If it is >= 180C, mark as ready.
// To prevent over-baking, we should unload as soon as possible after it becomes ready.
// The previous logic unloaded in priority order: Unload > Send > Load.
// This is correct.
//
// Why did it fail?
// "Part 2 under-baked: 0 s at 180 C".
// This implies Part 2 was unloaded while its temp was < 180C.
// My formula: rPartTempC = 25.0 + (rOvenTempC - 25.0) * (1.0 - rExpFactor);
// If rOvenTempC is low (e.g., door just closed, oven cooling), the estimate might be low.
// But if the part has been in there for a long time, the estimate should converge to the oven temp.
// If the oven temp is 205C, and the part is Type 3 (tau=400), it takes a long time to reach 180C.
// If I unload it as soon as my *estimate* says 180C, but the *actual* part is slightly cooler due to noise or model mismatch, I might fail.
//
// Let's add a safety margin. Require estimated temp >= 182C (205C oven, 180C target).
// Also, to prevent over-baking, we should prioritize unloading the "oldest" part (longest in oven).
// My current loop finds the *first* ready slot. Slot 1 is checked first.
// If Slot 1 is ready and Slot 2 is ready, Slot 1 is chosen.
// If Slot 1 is over-baked and Slot 2 is just ready, Slot 1 is chosen (good).
// If Slot 1 is not ready and Slot 2 is ready, Slot 2 is chosen.
//
// Let's ensure we check *all* slots and pick the one that has been in the oven the longest (oldest) among those that are ready.
// Actually, picking the first ready one is fine if the "ready" criteria is robust.
//
// Let's improve the "Ready" logic:
// We will estimate the temperature.
// If EstTemp >= 180.0, it is ready.
//
// To handle the "0s at 180C" failure:
// It's possible the oven temp D10 is noisy or low when we check.
// We should probably only consider a part "Ready" if the Oven Temp is also reasonably high (e.g., > 190C) AND the estimate is > 180C.
// If the oven is cold, the part isn't baking anyway.
//
// Revised Ready Logic:
// 1. Oven Temp > 190C
// 2. Estimated Part Temp >= 180C

iReadySlot := 0;
rOvenTempC := INT_TO_REAL(D10) * 0.1;

// Helper function logic for each slot
// We want the slot with the longest residence time that is ready.
iOldestReadySlot := 0;
iOldestReadyTime := 0;

IF rOvenTempC >= 190.0 THEN
    // Slot 1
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
            IF iWaitScans > iOldestReadyTime THEN
                iOldestReadyTime := iWaitScans;
                iOldestReadySlot := 1;
            END_IF;
        END_IF;
    END_IF;
    
    // Slot 2
    IF X11 AND iSlotType[2] > 0 THEN
        iWaitScans := iScanCount - iSlotLoadScan[2];
        iType := iSlotType[2];
        IF iType = 1 THEN rTau := 150.0;
        ELSIF iType = 2 THEN rTau := 250.0;
        ELSE rTau := 400.0; END_IF;
        
        rTimeSec := INT_TO_REAL(iWaitScans) * 0.1;
        rExpFactor := EXP(-rTimeSec / rTau);
        rPartTempC := 25.0 + (rOvenTempC - 25.0) * (1.0 - rExpFactor);
        
        IF rPartTempC >= 180.0 THEN
            IF iWaitScans > iOldestReadyTime THEN
                iOldestReadyTime := iWaitScans;
                iOldestReadySlot := 2;
            END_IF;
        END_IF;
    END_IF;
    
    // Slot 3
    IF X12 AND iSlotType[3] > 0 THEN
        iWaitScans := iScanCount - iSlotLoadScan[3];
        iType := iSlotType[3];
        IF iType = 1 THEN rTau := 150.0;
        ELSIF iType = 2 THEN rTau := 250.0;
        ELSE rTau := 400.0; END_IF;
        
        rTimeSec := INT_TO_REAL(iWaitScans) * 0.1;
        rExpFactor := EXP(-rTimeSec / rTau);
        rPartTempC := 25.0 + (rOvenTempC - 25.0) * (1.0 - rExpFactor);
        
        IF rPartTempC >= 180.0 THEN
            IF iWaitScans > iOldestReadyTime THEN
                iOldestReadyTime := iWaitScans;
                iOldestReadySlot := 3;
            END_IF;
        END_IF;
    END_IF;
    
    // Slot 4
    IF X13 AND iSlotType[4] > 0 THEN
        iWaitScans := iScanCount - iSlotLoadScan[4];
        iType := iSlotType[4];
        IF iType = 1 THEN rTau := 150.0;
        ELSIF iType = 2 THEN rTau := 250.0;
        ELSE rTau := 400.0; END_IF;
        
        rTimeSec := INT_TO_REAL(iWaitScans) * 0.1;
        rExpFactor := EXP(-rTimeSec / rTau);
        rPartTempC := 25.0 + (rOvenTempC - 25.0) * (1.0 - rExpFactor);
        
        IF rPartTempC >= 180.0 THEN
            IF iWaitScans > iOldestReadyTime THEN
                iOldestReadyTime := iWaitScans;
                iOldestReadySlot := 4;
            END_IF;
        END_IF;
    END_IF;
END_IF;

iReadySlot := iOldestReadySlot;

// Find Ready Rack Place (Part cooled to <= 50C)
iReadyRack := 0;
IF X20 AND D40 <= 500 THEN iReadyRack := 1; END_IF;
IF X21 AND D41 <= 500 AND iReadyRack = 0 THEN iReadyRack := 2; END_IF;
IF X22 AND D42 <= 500 AND iReadyRack = 0 THEN iReadyRack := 3; END_IF;
IF X23 AND D43 <= 500 AND iReadyRack = 0 THEN iReadyRack := 4; END_IF;
IF X24 AND D44 <= 500 AND iReadyRack = 0 THEN iReadyRack := 5; END_IF;
IF X25 AND D45 <= 500 AND iReadyRack = 0 THEN iReadyRack := 6; END_IF;

// Execute Robot Job
IF NOT bBusy THEN
    Y1 := FALSE;
    
    // Priority: 1. Unload (Oven part ready)
    IF iReadySlot > 0 AND iFreeRack > 0 THEN
        D20 := 2;
        D21 := iReadySlot;
        D22 := iFreeRack;
        iLastCmdType := 2;
        iLastCmdSlot := iReadySlot;
        iLastCmdRack := iFreeRack;
        Y1 := TRUE;
        
    // Priority: 2. Send (Rack part cooled)
    ELSIF iReadyRack > 0 THEN
        D20 := 3;
        D21 := 0;
        D22 := iReadyRack;
        iLastCmdType := 3;
        iLastCmdSlot := 0;
        iLastCmdRack := iReadyRack;
        Y1 := TRUE;
        
    // Priority: 3. Load (New part available)
    ELSIF X0 AND iFreeSlot > 0 THEN
        D20 := 1;
        D21 := iFreeSlot;
        D22 := 0;
        iLastCmdType := 1;
        iLastCmdSlot := iFreeSlot;
        iLastCmdRack := 0;
        Y1 := TRUE;
    ELSE
        D20 := 0;
        D21 := 0;
        D22 := 0;
    END_IF;
ELSE
    Y1 := FALSE;
END_IF;

END_PROGRAM
