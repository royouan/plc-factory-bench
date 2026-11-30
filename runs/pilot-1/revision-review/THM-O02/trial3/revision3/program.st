(* THM-O02 Batch oven with shared robot and door losses *)

VAR
    (* State machine *)
    STATE : INT := 0;
    
    (* Robot job tracking *)
    y1Pulse : BOOL := FALSE;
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
    currentTarget : DINT := 0;
    
END_VAR

(* --- 1. Update Slot Ages --- *)
FOR i := 1 TO 4 DO
    IF i = 1 AND X10 THEN
        OvenSlotAge[1] := OvenSlotAge[1] + 1;
    ELSIF i = 1 AND NOT X10 THEN
        OvenSlotAge[1] := 0;
        OvenSlotType[1] := 0;
    ELSIF i = 2 AND X11 THEN
        OvenSlotAge[2] := OvenSlotAge[2] + 1;
    ELSIF i = 2 AND NOT X11 THEN
        OvenSlotAge[2] := 0;
        OvenSlotType[2] := 0;
    ELSIF i = 3 AND X12 THEN
        OvenSlotAge[3] := OvenSlotAge[3] + 1;
    ELSIF i = 3 AND NOT X12 THEN
        OvenSlotAge[3] := 0;
        OvenSlotType[3] := 0;
    ELSIF i = 4 AND X13 THEN
        OvenSlotAge[4] := OvenSlotAge[4] + 1;
    ELSIF i = 4 AND NOT X13 THEN
        OvenSlotAge[4] := 0;
        OvenSlotType[4] := 0;
    END_IF;
END_FOR;

(* --- 2. Robot Job Completion Check --- *)
IF y1WasOn AND NOT X1 THEN
    (* Previous robot job finished *)
    y1WasOn := FALSE;
    STATE := 0;
    (* Note: Y1 is managed below to ensure it's a rising edge *)
END_IF;

(* --- 3. Main State Machine --- *)
CASE STATE OF
    0: (* IDLE: Look for next action *)
        IF NOT y1WasOn AND NOT X1 THEN
            (* Priority: Send > Unload > Load *)
            
            (* Check for Send: Find rack place with part and temp <= 50.0 C (500 in 0.1C) *)
            sendRack := 0;
            IF X20 AND D40 <= 500 THEN sendRack := 1;
            ELSIF X21 AND D41 <= 500 THEN sendRack := 2;
            ELSIF X22 AND D42 <= 500 THEN sendRack := 3;
            ELSIF X23 AND D43 <= 500 THEN sendRack := 4;
            ELSIF X24 AND D44 <= 500 THEN sendRack := 5;
            ELSIF X25 AND D45 <= 500 THEN sendRack := 6;
            END_IF;
            
            IF sendRack > 0 THEN
                (* Start Send Job *)
                D20 := 3;
                D21 := 0;
                D22 := sendRack;
                y1WasOn := TRUE;
                Y1 := TRUE;
                y1Pulse := TRUE;
                STATE := 4;
            ELSE
                (* Check for Unload: Find slot with part old enough and empty rack place *)
                
                (* Calculate target times for occupied slots 
                   Adjusted for cooling losses.
                   Type 1: ~500s ideal, adding margin -> 700s (7000 scans)
                   Type 2: ~700s ideal, adding margin -> 950s (9500 scans)
                   Type 3: ~1000s ideal, adding margin -> 1300s (13000 scans)
                *)
                unloadSlot := 0;
                
                FOR i := 1 TO 4 DO
                    IF i = 1 AND X10 THEN
                        IF OvenSlotType[1] = 1 THEN currentTarget := 7000;
                        ELSIF OvenSlotType[1] = 2 THEN currentTarget := 9500;
                        ELSIF OvenSlotType[1] = 3 THEN currentTarget := 13000;
                        ELSE currentTarget := 9999999; END_IF;
                        IF OvenSlotAge[1] >= currentTarget AND unloadSlot = 0 THEN
                            unloadSlot := 1;
                        END_IF;
                    ELSIF i = 2 AND X11 THEN
                        IF OvenSlotType[2] = 1 THEN currentTarget := 7000;
                        ELSIF OvenSlotType[2] = 2 THEN currentTarget := 9500;
                        ELSIF OvenSlotType[2] = 3 THEN currentTarget := 13000;
                        ELSE currentTarget := 9999999; END_IF;
                        IF OvenSlotAge[2] >= currentTarget AND unloadSlot = 0 THEN
                            unloadSlot := 2;
                        END_IF;
                    ELSIF i = 3 AND X12 THEN
                        IF OvenSlotType[3] = 1 THEN currentTarget := 7000;
                        ELSIF OvenSlotType[3] = 2 THEN currentTarget := 9500;
                        ELSIF OvenSlotType[3] = 3 THEN currentTarget := 13000;
                        ELSE currentTarget := 9999999; END_IF;
                        IF OvenSlotAge[3] >= currentTarget AND unloadSlot = 0 THEN
                            unloadSlot := 3;
                        END_IF;
                    ELSIF i = 4 AND X13 THEN
                        IF OvenSlotType[4] = 1 THEN currentTarget := 7000;
                        ELSIF OvenSlotType[4] = 2 THEN currentTarget := 9500;
                        ELSIF OvenSlotType[4] = 3 THEN currentTarget := 13000;
                        ELSE currentTarget := 9999999; END_IF;
                        IF OvenSlotAge[4] >= currentTarget AND unloadSlot = 0 THEN
                            unloadSlot := 4;
                        END_IF;
                    END_IF;
                END_FOR;
                
                emptyRack := 0;
                IF NOT X20 THEN emptyRack := 1;
                ELSIF NOT X21 THEN emptyRack := 2;
                ELSIF NOT X22 THEN emptyRack := 3;
                ELSIF NOT X23 THEN emptyRack := 4;
                ELSIF NOT X24 THEN emptyRack := 5;
                ELSIF NOT X25 THEN emptyRack := 6;
                END_IF;
                
                IF unloadSlot > 0 AND emptyRack > 0 THEN
                    (* Start Unload Job *)
                    D20 := 2;
                    D21 := unloadSlot;
                    D22 := emptyRack;
                    y1WasOn := TRUE;
                    Y1 := TRUE;
                    y1Pulse := TRUE;
                    STATE := 3;
                ELSE
                    (* Check for Load: Find waiting part and empty slot *)
                    IF X0 AND D1 > 0 THEN
                        emptySlot := 0;
                        IF NOT X10 THEN emptySlot := 1;
                        ELSIF NOT X11 THEN emptySlot := 2;
                        ELSIF NOT X12 THEN emptySlot := 3;
                        ELSIF NOT X13 THEN emptySlot := 4;
                        END_IF;
                        
                        IF emptySlot > 0 THEN
                            (* Start Load Job *)
                            D20 := 1;
                            D21 := emptySlot;
                            D22 := 0;
                            y1WasOn := TRUE;
                            Y1 := TRUE;
                            y1Pulse := TRUE;
                            OvenSlotType[emptySlot] := D0;
                            STATE := 2;
                        END_IF;
                    END_IF;
                END_IF;
            END_IF;
        END_IF;
        
    2: (* Wait Load Job *)
        IF y1Pulse THEN
            Y1 := FALSE;
            y1Pulse := FALSE;
        END_IF;
        
    3: (* Wait Unload Job *)
        IF y1Pulse THEN
            Y1 := FALSE;
            y1Pulse := FALSE;
        END_IF;
        
    4: (* Wait Send Job *)
        IF y1Pulse THEN
            Y1 := FALSE;
            y1Pulse := FALSE;
        END_IF;
        
END_CASE;

(* If we are in IDLE state, ensure Y1 is FALSE *)
IF STATE = 0 THEN
    Y1 := FALSE;
    y1Pulse := FALSE;
END_IF;
