VAR
    // Slot tracking: time in slot (scans) and part type
    slotTime : ARRAY[1..4] OF DINT := [0,0,0,0];
    slotType : ARRAY[1..4] OF DINT := [0,0,0,0];
    
    // State
    prevBusy : BOOL := FALSE;
    bJobDone : BOOL := FALSE;
    
    // Helpers
    freeSlot : INT := 0;
    freePlace : INT := 0;
    unloadSlot : INT := 0;
    sendPlace : INT := 0;
    canUnload : BOOL := FALSE;
    canSend : BOOL := FALSE;
    canLoad : BOOL := FALSE;
    partType : DINT := 0;
    minBake : DINT := 0;
    maxBake : DINT := 0;
    i : INT := 0;
END_VAR

// Reset output each scan
Y1 := FALSE;

// Detect robot job completion (falling edge of X1)
bJobDone := prevBusy AND (NOT X1);

// Update slot times: increment if slot is occupied
IF X10 THEN
    slotTime[1] := slotTime[1] + 1;
END_IF;
IF X11 THEN
    slotTime[2] := slotTime[2] + 1;
END_IF;
IF X12 THEN
    slotTime[3] := slotTime[3] + 1;
END_IF;
IF X13 THEN
    slotTime[4] := slotTime[4] + 1;
END_IF;

// When job completes, handle side effects
IF bJobDone THEN
    IF D2 = 2 THEN
        // Unload finished: reset slot time and type for the unloaded slot
        IF D21 >= 1 AND D21 <= 4 THEN
            slotTime[D21] := 0;
            slotType[D21] := 0;
        END_IF;
    END_IF;
END_IF;

prevBusy := X1;

// Find first free slot
freeSlot := 0;
IF NOT X10 THEN
    freeSlot := 1;
ELSIF NOT X11 THEN
    freeSlot := 2;
ELSIF NOT X12 THEN
    freeSlot := 3;
ELSIF NOT X13 THEN
    freeSlot := 4;
END_IF;

// Find first free rack place
freePlace := 0;
IF NOT X20 THEN
    freePlace := 1;
ELSIF NOT X21 THEN
    freePlace := 2;
ELSIF NOT X22 THEN
    freePlace := 3;
ELSIF NOT X23 THEN
    freePlace := 4;
ELSIF NOT X24 THEN
    freePlace := 5;
ELSIF NOT X25 THEN
    freePlace := 6;
END_IF;

// Find slot that needs unloading
// We unload if the part has been in the slot long enough to meet the min bake time
// and not so long that it exceeds the max bake time (though exceeding max is a violation,
// we should unload as soon as min is met to stay safe and efficient).
unloadSlot := 0;
canUnload := FALSE;

i := 1;
WHILE i <= 4 AND unloadSlot = 0 DO
    IF i = 1 AND X10 THEN
        partType := slotType[1];
        IF partType = 1 THEN
            minBake := 1430; // 143.0 s
            maxBake := 2320; // 232.0 s
        ELSIF partType = 2 THEN
            minBake := 1580; // 158.0 s
            maxBake := 2470; // 247.0 s
        ELSIF partType = 3 THEN
            minBake := 1800; // 180.0 s
            maxBake := 2700; // 270.0 s
        ELSE
            minBake := 1430;
            maxBake := 2320;
        END_IF;
        IF slotTime[1] >= minBake AND slotTime[1] <= maxBake THEN
            unloadSlot := 1;
            canUnload := TRUE;
        ELSIF slotTime[1] > maxBake THEN
            // Overbaked - must unload immediately to minimize damage, though it's already a violation
            unloadSlot := 1;
            canUnload := TRUE;
        END_IF;
    ELSIF i = 2 AND X11 THEN
        partType := slotType[2];
        IF partType = 1 THEN
            minBake := 1430;
            maxBake := 2320;
        ELSIF partType = 2 THEN
            minBake := 1580;
            maxBake := 2470;
        ELSIF partType = 3 THEN
            minBake := 1800;
            maxBake := 2700;
        ELSE
            minBake := 1430;
            maxBake := 2320;
        END_IF;
        IF slotTime[2] >= minBake AND slotTime[2] <= maxBake THEN
            unloadSlot := 2;
            canUnload := TRUE;
        ELSIF slotTime[2] > maxBake THEN
            unloadSlot := 2;
            canUnload := TRUE;
        END_IF;
    ELSIF i = 3 AND X12 THEN
        partType := slotType[3];
        IF partType = 1 THEN
            minBake := 1430;
            maxBake := 2320;
        ELSIF partType = 2 THEN
            minBake := 1580;
            maxBake := 2470;
        ELSIF partType = 3 THEN
            minBake := 1800;
            maxBake := 2700;
        ELSE
            minBake := 1430;
            maxBake := 2320;
        END_IF;
        IF slotTime[3] >= minBake AND slotTime[3] <= maxBake THEN
            unloadSlot := 3;
            canUnload := TRUE;
        ELSIF slotTime[3] > maxBake THEN
            unloadSlot := 3;
            canUnload := TRUE;
        END_IF;
    ELSIF i = 4 AND X13 THEN
        partType := slotType[4];
        IF partType = 1 THEN
            minBake := 1430;
            maxBake := 2320;
        ELSIF partType = 2 THEN
            minBake := 1580;
            maxBake := 2470;
        ELSIF partType = 3 THEN
            minBake := 1800;
            maxBake := 2700;
        ELSE
            minBake := 1430;
            maxBake := 2320;
        END_IF;
        IF slotTime[4] >= minBake AND slotTime[4] <= maxBake THEN
            unloadSlot := 4;
            canUnload := TRUE;
        ELSIF slotTime[4] > maxBake THEN
            unloadSlot := 4;
            canUnload := TRUE;
        END_IF;
    END_IF;
    i := i + 1;
END_WHILE;

// Need a free place to unload
IF canUnload AND freePlace = 0 THEN
    canUnload := FALSE;
END_IF;

// Find rack place that can be sent (cooled to <= 50.0 C = 500 in 0.1 C)
sendPlace := 0;
canSend := FALSE;

IF X20 AND D40 <= 500 THEN
    sendPlace := 1;
    canSend := TRUE;
ELSIF X21 AND D41 <= 500 THEN
    sendPlace := 2;
    canSend := TRUE;
ELSIF X22 AND D42 <= 500 THEN
    sendPlace := 3;
    canSend := TRUE;
ELSIF X23 AND D43 <= 500 THEN
    sendPlace := 4;
    canSend := TRUE;
ELSIF X24 AND D44 <= 500 THEN
    sendPlace := 5;
    canSend := TRUE;
ELSIF X25 AND D45 <= 500 THEN
    sendPlace := 6;
    canSend := TRUE;
END_IF;

// Can load if: free slot, infeed has part, oven is hot enough (>= 200 C)
canLoad := (freeSlot > 0) AND X0 AND (D10 >= 2000);

// Issue job if robot is free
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
    ELSIF canLoad THEN
        Y1 := TRUE;
        D20 := 1;
        D21 := freeSlot;
        D22 := 0;
        // Record part type and reset time when we start loading
        slotType[freeSlot] := D0;
        slotTime[freeSlot] := 0;
    END_IF;
END_IF;
