PROGRAM THM_O02
VAR
    JobPending : BOOL;
    
    SlotType : ARRAY[1..4] OF INT := [0, 0, 0, 0];
    SlotTime : ARRAY[1..4] OF DINT := [0, 0, 0, 0];
    
    EmptySlot : INT;
    EmptyRack : INT;
    DoneSlot : INT;
    CooledRack : INT;
    i : INT;
    
    (* Targets in 0.1s units *)
    (* Assuming oven >= 180C, these are times to ensure >=120s at >=180C part temp *)
    (* Type 1 (fast): 300s total in hot oven should be enough *)
    (* Type 2 (med): 500s *)
    (* Type 3 (slow): 800s *)
    TargetTime1 : DINT := 3000;
    TargetTime2 : DINT := 5000;
    TargetTime3 : DINT := 8000;
    
    TargetTime : DINT;
    Occupied : BOOL;

END_VAR

(* Update Slot Times *)
(* Count time when Oven is at least 180C (1800) *)

Occupied := X10;
IF Occupied THEN
    IF SlotType[1] <> 0 THEN
        IF D10 > 1800 THEN
            SlotTime[1] := SlotTime[1] + 1;
        END_IF
    ELSE
        (* Slot occupied but type unknown? Reset to be safe *)
        SlotTime[1] := 0;
    END_IF
ELSE
    SlotTime[1] := 0;
    SlotType[1] := 0;
END_IF

Occupied := X11;
IF Occupied THEN
    IF SlotType[2] <> 0 THEN
        IF D10 > 1800 THEN
            SlotTime[2] := SlotTime[2] + 1;
        END_IF
    ELSE
        SlotTime[2] := 0;
    END_IF
ELSE
    SlotTime[2] := 0;
    SlotType[2] := 0;
END_IF

Occupied := X12;
IF Occupied THEN
    IF SlotType[3] <> 0 THEN
        IF D10 > 1800 THEN
            SlotTime[3] := SlotTime[3] + 1;
        END_IF
    ELSE
        SlotTime[3] := 0;
    END_IF
ELSE
    SlotTime[3] := 0;
    SlotType[3] := 0;
END_IF

Occupied := X13;
IF Occupied THEN
    IF SlotType[4] <> 0 THEN
        IF D10 > 1800 THEN
            SlotTime[4] := SlotTime[4] + 1;
        END_IF
    ELSE
        SlotTime[4] := 0;
    END_IF
ELSE
    SlotTime[4] := 0;
    SlotType[4] := 0;
END_IF

(* Determine Action *)
EmptySlot := 0;
EmptyRack := 0;
DoneSlot := 0;
CooledRack := 0;

IF NOT X1 THEN
    (* Priority 1: Load *)
    IF D1 > 0 AND X0 THEN
        IF NOT X10 THEN
            EmptySlot := 1;
        ELSIF NOT X11 THEN
            EmptySlot := 2;
        ELSIF NOT X12 THEN
            EmptySlot := 3;
        ELSIF NOT X13 THEN
            EmptySlot := 4;
        END_IF
        
        IF EmptySlot <> 0 THEN
            D20 := 1;
            D21 := EmptySlot;
            JobPending := TRUE;
            
            IF EmptySlot = 1 THEN 
                SlotType[1] := D0; 
                SlotTime[1] := 0;
            END_IF
            IF EmptySlot = 2 THEN 
                SlotType[2] := D0; 
                SlotTime[2] := 0;
            END_IF
            IF EmptySlot = 3 THEN 
                SlotType[3] := D0; 
                SlotTime[3] := 0;
            END_IF
            IF EmptySlot = 4 THEN 
                SlotType[4] := D0; 
                SlotTime[4] := 0;
            END_IF
        END_IF
    END_IF
    
    (* Priority 2: Unload *)
    IF NOT JobPending THEN
        FOR i := 1 TO 4 DO
            IF DoneSlot = 0 AND SlotType[i] <> 0 THEN
                IF SlotType[i] = 1 THEN
                    TargetTime := TargetTime1;
                ELSIF SlotType[i] = 2 THEN
                    TargetTime := TargetTime2;
                ELSIF SlotType[i] = 3 THEN
                    TargetTime := TargetTime3;
                ELSE
                    TargetTime := 0;
                END_IF
                
                IF SlotTime[i] >= TargetTime THEN
                    DoneSlot := i;
                END_IF
            END_IF
        END_FOR
        
        IF DoneSlot <> 0 THEN
            IF NOT X20 THEN
                EmptyRack := 1;
            ELSIF NOT X21 THEN
                EmptyRack := 2;
            ELSIF NOT X22 THEN
                EmptyRack := 3;
            ELSIF NOT X23 THEN
                EmptyRack := 4;
            ELSIF NOT X24 THEN
                EmptyRack := 5;
            ELSIF NOT X25 THEN
                EmptyRack := 6;
            END_IF
            
            IF EmptyRack <> 0 THEN
                D20 := 2;
                D21 := DoneSlot;
                D22 := EmptyRack;
                JobPending := TRUE;
                
                IF DoneSlot = 1 THEN 
                    SlotType[1] := 0; 
                    SlotTime[1] := 0;
                END_IF
                IF DoneSlot = 2 THEN 
                    SlotType[2] := 0; 
                    SlotTime[2] := 0;
                END_IF
                IF DoneSlot = 3 THEN 
                    SlotType[3] := 0; 
                    SlotTime[3] := 0;
                END_IF
                IF DoneSlot = 4 THEN 
                    SlotType[4] := 0; 
                    SlotTime[4] := 0;
                END_IF
            END_IF
        END_IF
    END_IF
    
    (* Priority 3: Send *)
    IF NOT JobPending THEN
        IF X20 AND D40 <= 500 THEN
            CooledRack := 1;
        ELSIF X21 AND D41 <= 500 THEN
            CooledRack := 2;
        ELSIF X22 AND D42 <= 500 THEN
            CooledRack := 3;
        ELSIF X23 AND D43 <= 500 THEN
            CooledRack := 4;
        ELSIF X24 AND D44 <= 500 THEN
            CooledRack := 5;
        ELSIF X25 AND D45 <= 500 THEN
            CooledRack := 6;
        END_IF
        
        IF CooledRack <> 0 THEN
            D20 := 3;
            D22 := CooledRack;
            JobPending := TRUE;
        END_IF
    END_IF
END_IF

(* Execute Job *)
IF JobPending AND NOT X1 THEN
    Y1 := TRUE;
    JobPending := FALSE;
ELSE
    Y1 := FALSE;
END_IF

END_PROGRAM
