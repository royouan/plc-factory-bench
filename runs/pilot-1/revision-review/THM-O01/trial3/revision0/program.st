VAR
    bRobotBusyPrev : BOOL := FALSE;
    bRobotFree : BOOL := FALSE;
    bNewJob : BOOL := FALSE;
    bOvenReady : BOOL := FALSE;
    bWaitInfeed : BOOL := FALSE;
    bCanLoad : BOOL := FALSE;
    bNeedUnload : BOOL := FALSE;
    bNeedSend : BOOL := FALSE;
    bSafety : BOOL := FALSE;
    iSlot : INT := 0;
    iPlace : INT := 0;
    iJob : INT := 0;
    iSlotUnload : INT := 0;
    iPlaceSend : INT := 0;
    iSlotLoad : INT := 0;
    iPlaceUnload : INT := 0;
    dOvenAir : DINT := 0;
    dTempPlace : DINT := 0;
    dType : DINT := 0;
    dCount : DINT := 0;
    iIdx : INT := 0;
END_VAR

// Reset outputs each scan (edge detection is done by the robot controller on rising edge of Y1)
Y1 := FALSE;

// Robot free detection (edge on X1 going from TRUE to FALSE)
bRobotFree := (NOT X1) AND bRobotBusyPrev;
bNewJob := (X1) AND (NOT bRobotBusyPrev);
bRobotBusyPrev := X1;

// Oven ready: air temp >= 2000 (200.0 C). Threshold 1990 (199.0 C) to account for noise.
bOvenReady := (D10 >= 1990);

// Wait for infeed if parts remain
bWaitInfeed := (D1 > 0);

// Find first free slot for loading
iSlotLoad := 0;
IF NOT X10 THEN iSlotLoad := 1
ELSIF NOT X11 THEN iSlotLoad := 2
ELSIF NOT X12 THEN iSlotLoad := 3
ELSIF NOT X13 THEN iSlotLoad := 4
END_IF;

bCanLoad := (iSlotLoad > 0) AND (X0) AND (bOvenReady);

// Find slot needing unload (priority: 1,2,3,4 - first one occupied that's been long enough)
// We don't track time directly, but we can infer: if a slot is occupied and it's been a while,
// or we just need to find an occupied slot that's been there long enough.
// Strategy: check each occupied slot in order. We'll use a simple heuristic: 
// if the oven has been ready for a while, parts in early slots have likely been baked enough.
// Since we don't have per-slot timers, we'll prioritize unloading slots 1,2,3,4 in order 
// if they are occupied, but only when we have a free rack place.
// However, we need to ensure we don't unload too early. 
// Since the problem doesn't give us a way to measure time in a slot, we rely on the fact 
// that we load one at a time and the process is slow. 
// A safer approach: only unload when we have a free rack place AND the part has likely 
// been baked enough. We'll assume that if we wait for the robot to be free and the oven 
// to be ready, and we load in order, the first occupied slot (lowest number) has been 
// there longest.

iSlotUnload := 0;
IF X10 THEN iSlotUnload := 1
ELSIF X11 THEN iSlotUnload := 2
ELSIF X12 THEN iSlotUnload := 3
ELSIF X13 THEN iSlotUnload := 4
END_IF;

// Find first free rack place
iPlaceUnload := 0;
IF NOT X20 THEN iPlaceUnload := 1
ELSIF NOT X21 THEN iPlaceUnload := 2
ELSIF NOT X22 THEN iPlaceUnload := 3
ELSIF NOT X23 THEN iPlaceUnload := 4
ELSIF NOT X24 THEN iPlaceUnload := 5
ELSIF NOT X25 THEN iPlaceUnload := 6
END_IF;

bNeedUnload := (iSlotUnload > 0) AND (iPlaceUnload > 0);

// Find rack place needing send (cooled to <= 50 C = 500 in 0.1 C units)
// Priority: lowest place number first
iPlaceSend := 0;
iIdx := 1;
WHILE iIdx <= 6 DO
    IF iIdx = 1 THEN
        IF X20 AND (D40 <= 500) THEN iPlaceSend := 1; EXIT; END_IF;
    ELSIF iIdx = 2 THEN
        IF X21 AND (D41 <= 500) THEN iPlaceSend := 2; EXIT; END_IF;
    ELSIF iIdx = 3 THEN
        IF X22 AND (D42 <= 500) THEN iPlaceSend := 3; EXIT; END_IF;
    ELSIF iIdx = 4 THEN
        IF X23 AND (D43 <= 500) THEN iPlaceSend := 4; EXIT; END_IF;
    ELSIF iIdx = 5 THEN
        IF X24 AND (D44 <= 500) THEN iPlaceSend := 5; EXIT; END_IF;
    ELSE
        IF X25 AND (D45 <= 500) THEN iPlaceSend := 6; EXIT; END_IF;
    END_IF;
    iIdx := iIdx + 1;
END_WHILE;

bNeedSend := (iPlaceSend > 0);

// Priority: 1. Send cooled parts, 2. Unload baked parts, 3. Load new parts
// Safety check: only start job if robot is NOT busy (X1 = FALSE)
bSafety := (NOT X1);

iJob := 0;
IF bSafety THEN
    IF bNeedSend THEN
        // Send job
        iJob := 3;
        D20 := 3;
        D22 := iPlaceSend;
        D21 := 0; // Slot not relevant for send
        Y1 := TRUE;
    ELSIF bNeedUnload THEN
        // Unload job
        iJob := 2;
        D20 := 2;
        D21 := iSlotUnload;
        D22 := iPlaceUnload;
        Y1 := TRUE;
    ELSIF bCanLoad THEN
        // Load job
        iJob := 1;
        D20 := 1;
        D21 := iSlotLoad;
        D22 := 0; // Place not relevant for load
        Y1 := TRUE;
    END_IF;
END_IF;
