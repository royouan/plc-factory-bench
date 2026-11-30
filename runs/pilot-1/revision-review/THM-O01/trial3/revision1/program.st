PROGRAM BatchOven
VAR
    // Track time each slot has been occupied (in scans, 1 scan = 0.1s)
    slotTime : ARRAY[1..4] OF DINT := [0,0,0,0];
    slotType : ARRAY[1..4] OF DINT := [0,0,0,0];
    
    // Previous state for edge detection
    prevBusy : BOOL := FALSE;
    
    // Helper variables
    freeSlot : INT := 0;
    freePlace : INT := 0;
    unloadSlot : INT := 0;
    sendPlace : INT := 0;
    canLoad : BOOL := FALSE;
    canUnload : BOOL := FALSE;
    canSend : BOOL := FALSE;
    partType : DINT := 0;
    minBake : DINT := 0;
    maxBake : DINT := 0;
    i : INT := 0;
END_VAR

// Reset output
Y1 := FALSE;

// Update slot times for occupied slots
i := 1;
WHILE i <= 4 DO
    IF X10 AND i = 1 THEN slotTime[1] := slotTime[1] + 1
    ELSIF X11 AND i = 2 THEN slotTime[2] := slotTime[2] + 1
    ELSIF X12 AND i = 3 THEN slotTime[3] := slotTime[3] + 1
    ELSIF X13 AND i = 4 THEN slotTime[4] := slotTime[4] + 1
    END_IF;
    i := i + 1;
END_WHILE;

// When robot finishes a load, we need to know which slot. But D21 tells us.
// Actually, we should set slotType when we issue the load command.
// When robot finishes load, slot is now occupied. But we already incremented time.
// The issue: slot becomes occupied DURING the load job, not when it finishes.
// So we should start timing when we issue the load, and clear when unload finishes.

// Detect robot job completion
IF (NOT X1) AND prevBusy THEN
    // Job just finished
    IF D2 = 1 THEN
        // Load finished - but slot was already marked. We need to record type.
        // Actually, we should record the type when we issue the load.
    ELSIF D2 = 2 THEN
        // Unload finished - slot is now free
        // We need to know which slot. D21 has it from the job.
        // But we can check which slot just became free.
        // This is tricky. Let's use a different approach.
    END_IF;
END_IF;
prevBusy := X1;

// Find first free slot
freeSlot := 0;
IF NOT X10 THEN freeSlot := 1
ELSIF NOT X11 THEN freeSlot := 2
ELSIF NOT X12 THEN freeSlot := 3
ELSIF NOT X13 THEN freeSlot := 4
END_IF;

// Find first free rack place
freePlace := 0;
IF NOT X20 THEN freePlace := 1
ELSIF NOT X21 THEN freePlace := 2
ELSIF NOT X22 THEN freePlace := 3
ELSIF NOT X23 THEN freePlace := 4
ELSIF NOT X24 THEN freePlace := 5
ELSIF NOT X25 THEN freePlace := 6
END_IF;

// Find slot that needs unloading (has been there long enough)
unloadSlot := 0;
i := 1;
WHILE i <= 4 AND unloadSlot = 0 DO
    IF i = 1 AND X10 THEN
        partType := slotType[1];
        IF partType = 1 THEN
            minBake := 143; // 142.4 rounded up
            maxBake := 233;
        ELSIF partType = 2 THEN
            minBake := 158;
            maxBake := 248;
        ELSIF partType = 3 THEN
            minBake := 180;
            maxBake := 270;
        ELSE
            minBake := 143;
            maxBake := 233;
        END_IF;
        // Slot time is in scans (0.1s each), so multiply by 10 to get 0.1s units
        // Actually, slotTime counts scans, each scan is 0.1s. So slotTime IS in 0.1s units.
        IF slotTime[1] >= minBake AND slotTime[1] <= maxBake THEN
            unloadSlot := 1;
        ELSIF slotTime[1] > maxBake THEN
            // Overbaked - must unload immediately!
            unloadSlot := 1;
        END_IF;
    ELSIF i = 2 AND X11 THEN
        partType := slotType[2];
        IF partType = 1 THEN
            minBake := 143;
            maxBake := 233;
        ELSIF partType = 2 THEN
            minBake := 158;
            maxBake := 248;
        ELSIF partType = 3 THEN
            minBake := 180;
            maxBake := 270;
        ELSE
            minBake := 143;
            maxBake := 233;
        END_IF;
        IF slotTime[2] >= minBake AND slotTime[2] <= maxBake THEN
            unloadSlot := 2;
        ELSIF slotTime[2] > maxBake THEN
            unloadSlot := 2;
        END_IF;
    ELSIF i = 3 AND X12 THEN
        partType := slotType[3];
        IF partType = 1 THEN
            minBake := 143;
            maxBake := 233;
        ELSIF partType = 2 THEN
            minBake := 158;
            maxBake := 248;
        ELSIF partType = 3 THEN
            minBake := 180;
            maxBake := 270;
        ELSE
            minBake := 143;
            maxBake := 233;
        END_IF;
        IF slotTime[3] >= minBake AND slotTime[3] <= maxBake THEN
            unloadSlot := 3;
        ELSIF slotTime[3] > maxBake THEN
            unloadSlot := 3;
        END_IF;
    ELSIF i = 4 AND X13 THEN
        partType := slotType[4];
        IF partType = 1 THEN
            minBake := 143;
            maxBake := 233;
        ELSIF partType = 2 THEN
            minBake := 158;
            maxBake := 248;
        ELSIF partType = 3 THEN
            minBake := 180;
            maxBake := 270;
        ELSE
            minBake := 143;
            maxBake := 233;
        END_IF;
        IF slotTime[4] >= minBake AND slotTime[4] <= maxBake THEN
            unloadSlot := 4;
        ELSIF slotTime[4] > maxBake THEN
            unloadSlot := 4;
        END_IF;
    END_IF;
    i := i + 1;
END_WHILE;

canUnload := (unloadSlot > 0) AND (freePlace > 0);

// Find rack place that can be sent (cooled to <= 50C = 500 in 0.1C)
sendPlace := 0;
IF X20 AND D40 <= 500 THEN sendPlace := 1
ELSIF X21 AND D41 <= 500 THEN sendPlace := 2
ELSIF X22 AND D42 <= 500 THEN sendPlace := 3
ELSIF X23 AND D43 <= 500 THEN sendPlace := 4
ELSIF X24 AND D44 <= 500 THEN sendPlace := 5
ELSIF X25 AND D45 <= 500 THEN sendPlace := 6
END_IF;

canSend := (sendPlace > 0);

// Can load if: robot free, infeed has part, oven ready, free slot exists
canLoad := (freeSlot > 0) AND X0 AND (D10 >= 1990);

// Priority: Send > Unload > Load
// Safety: only if robot is not busy
IF NOT X1 THEN
    IF canSend THEN
        Y1 := TRUE;
        D20 := 3;
        D21 := 0;
        D22 := sendPlace;
    ELSIF canUnload THEN
        Y1 := TRUE;
        D20 := 2;
        D21 := unloadSlot;
        D22 := freePlace;
        // When we issue unload, we need to remember to clear the slot time
        // and when it's done, reset slotTime
    ELSIF canLoad THEN
        Y1 := TRUE;
        D20 := 1;
        D21 := freeSlot;
        D22 := 0;
        // Record part type and reset time
        slotType[freeSlot] := D0;
        slotTime[freeSlot] := 0;
    END_IF;
END_IF;

// When robot finishes unload, reset slot time
IF (NOT X1) AND prevBusy AND D2 = 2 THEN
    // D21 is the slot that was unloaded
    slotTime[D21] := 0;
    slotType[D21] := 0;
END_IF;
prevBusy := X1;
END_PROGRAM
