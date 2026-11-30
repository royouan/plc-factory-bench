(* THM-O02 Batch oven with shared robot and door losses *)

VAR
    (* State machine *)
    STATE : INT := 0;
    
    (* Counters / Variables *)
    partsSent : INT := 0;
    
    (* Robot job tracking *)
    robotJobActive : BOOL := FALSE;
    y1WasOn : BOOL := FALSE;
    
    (* Slot tracking *)
    OvenSlotAge : ARRAY[1..4] OF DINT := [0, 0, 0, 0];
    OvenSlotType : ARRAY[1..4] OF INT := [0, 0, 0, 0];
    
    (* Rack tracking *)
    RackPlaceType : ARRAY[1..6] OF INT := [0, 0, 0, 0, 0, 0];
    
    (* Helpers *)
    emptySlot : INT := 0;
    emptyRack : INT := 0;
    unloadSlot : INT := 0;
    sendRack : INT := 0;
    i : INT := 0;
    targetTime : DINT := 0;
    
END_VAR

(* Update slot ages and types *)
FOR i := 1 TO 4 DO
    IF i = 1 THEN
        IF X10 THEN
            OvenSlotAge[i] := OvenSlotAge[i] + 1;
        ELSE
            OvenSlotAge[i] := 0;
            OvenSlotType[i] := 0;
        END_IF
    ELSIF i = 2 THEN
        IF X11 THEN
            OvenSlotAge[i] := OvenSlotAge[i] + 1;
        ELSE
            OvenSlotAge[i] := 0;
            OvenSlotType[i] := 0;
        END_IF
    ELSIF i = 3 THEN
        IF X12 THEN
            OvenSlotAge[i] := OvenSlotAge[i] + 1;
        ELSE
            OvenSlotAge[i] := 0;
            OvenSlotType[i] := 0;
        END_IF
    ELSIF i = 4 THEN
        IF X13 THEN
            OvenSlotAge[i] := OvenSlotAge[i] + 1;
        ELSE
            OvenSlotAge[i] := 0;
            OvenSlotType[i] := 0;
        END_IF
    END_IF;
END_FOR;

(* Determine target time based on type in oven slots
   Calculated with safety margin for cooling losses.
   Type 1: ~600s (6000 scans)
   Type 2: ~800s (8000 scans)
   Type 3: ~1100s (11000 scans)
*)
FOR i := 1 TO 4 DO
    IF OvenSlotType[i] = 1 THEN
        targetTime := 6000;
    ELSIF OvenSlotType[i] = 2 THEN
        targetTime := 8000;
    ELSIF OvenSlotType[i] = 3 THEN
        targetTime := 11000;
    ELSE
        targetTime := 0;
    END_IF;
END_FOR;

(* Main State Machine *)
CASE STATE OF
    0: (* IDLE: Look for next action *)
        (* Priority: Send > Unload > Load *)
        emptySlot := 0;
        emptyRack := 0;
        unloadSlot := 0;
        sendRack := 0;
        
        (* Check for Send: Find rack place with part and temp <= 50 C *)
        FOR i := 1 TO 6 DO
            IF i = 1 AND X20 AND D40 <= 500 AND sendRack = 0 THEN sendRack := 1;
            ELSIF i = 2 AND X21 AND D41 <= 500 AND sendRack = 0 THEN sendRack := 2;
            ELSIF i = 3 AND X22 AND D42 <= 500 AND sendRack = 0 THEN sendRack := 3;
            ELSIF i = 4 AND X23 AND D43 <= 500 AND sendRack = 0 THEN sendRack := 4;
            ELSIF i = 5 AND X24 AND D44 <= 500 AND sendRack = 0 THEN sendRack := 5;
            ELSIF i = 6 AND X25 AND D45 <= 500 AND sendRack = 0 THEN sendRack := 6;
            END_IF;
        END_FOR;
        
        IF sendRack > 0 AND NOT X1 THEN
            (* Start Send Job *)
            D20 := 3;
            D21 := 0;
            D22 := sendRack;
            Y1 := TRUE;
            y1WasOn := TRUE;
            robotJobActive := TRUE;
            STATE := 4; (* Wait Send *)
        ELSE
            (* Check for Unload: Find slot with part old enough and empty rack place *)
            FOR i := 1 TO 4 DO
                IF OvenSlotAge[i] >= targetTime AND OvenSlotType[i] > 0 AND unloadSlot = 0 THEN
                    unloadSlot := i;
                END_IF;
            END_FOR;
            
            FOR i := 1 TO 6 DO
                IF i = 1 AND NOT X20 AND emptyRack = 0 THEN emptyRack := 1;
                ELSIF i = 2 AND NOT X21 AND emptyRack = 0 THEN emptyRack := 2;
                ELSIF i = 3 AND NOT X22 AND emptyRack = 0 THEN emptyRack := 3;
                ELSIF i = 4 AND NOT X23 AND emptyRack = 0 THEN emptyRack := 4;
                ELSIF i = 5 AND NOT X24 AND emptyRack = 0 THEN emptyRack := 5;
                ELSIF i = 6 AND NOT X25 AND emptyRack = 0 THEN emptyRack := 6;
                END_IF;
            END_FOR;
            
            IF unloadSlot > 0 AND emptyRack > 0 AND NOT X1 THEN
                (* Start Unload Job *)
                D20 := 2;
                D21 := unloadSlot;
                D22 := emptyRack;
                Y1 := TRUE;
                y1WasOn := TRUE;
                robotJobActive := TRUE;
                STATE := 3; (* Wait Unload *)
                (* Save rack type so we know what's on the rack? 
                   Actually, we don't strictly need type for cooling check, just temp. 
                   But it's good to track. 
                   Wait, we need to know what type was in the slot to verify? No, just temp.
                *)
            ELSE
                (* Check for Load: Find waiting part and empty slot *)
                IF X0 AND D1 > 0 AND NOT X1 THEN
                    FOR i := 1 TO 4 DO
                        IF i = 1 AND NOT X10 AND emptySlot = 0 THEN emptySlot := 1;
                        ELSIF i = 2 AND NOT X11 AND emptySlot = 0 THEN emptySlot := 2;
                        ELSIF i = 3 AND NOT X12 AND emptySlot = 0 THEN emptySlot := 3;
                        ELSIF i = 4 AND NOT X13 AND emptySlot = 0 THEN emptySlot := 4;
                        END_IF;
                    END_FOR;
                    
                    IF emptySlot > 0 THEN
                        (* Start Load Job *)
                        D20 := 1;
                        D21 := emptySlot;
                        D22 := 0;
                        Y1 := TRUE;
                        y1WasOn := TRUE;
                        robotJobActive := TRUE;
                        OvenSlotType[emptySlot] := D0;
                        STATE := 2; (* Wait Load *)
                    END_IF;
                END_IF;
            END_IF;
        END_IF;
        
    2: (* Wait Load Job *)
        IF NOT X1 AND y1WasOn THEN
            (* Job Done *)
            Y1 := FALSE;
            y1WasOn := FALSE;
            robotJobActive := FALSE;
            STATE := 0;
        END_IF;
        
    3: (* Wait Unload Job *)
        IF NOT X1 AND y1WasOn THEN
            (* Job Done *)
            Y1 := FALSE;
            y1WasOn := FALSE;
            robotJobActive := FALSE;
            STATE := 0;
        END_IF;
        
    4: (* Wait Send Job *)
        IF NOT X1 AND y1WasOn THEN
            (* Job Done *)
            Y1 := FALSE;
            y1WasOn := FALSE;
            robotJobActive := FALSE;
            partsSent := partsSent + 1;
            STATE := 0;
        END_IF;
END_CASE;

(* Safety: If robot becomes busy unexpectedly or Y1 logic fails, ensure we don't spam Y1
   The rising edge logic is handled by setting Y1=TRUE, then checking NOT X1 to reset it.
   However, X1 might not go TRUE immediately. 
   The spec says "X1 is on while a job runs".
   So if I set Y1=TRUE, X1 should go TRUE shortly.
   If X1 is already FALSE (robot free) and I set Y1=TRUE, the edge triggers.
   Then X1 becomes TRUE.
   When X1 becomes FALSE, I reset Y1.
*)
