PROGRAM THM_O02
VAR
    (* Internal State *)
    JobPending : BOOL;
    
    (* Slot Tracking *)
    (* We use X10..X13 for occupancy, but we need to track Type and Time *)
    (* SlotType[1..4] : 0=empty, 1/2/3=type *)
    SlotType : ARRAY[1..4] OF INT := [0, 0, 0, 0];
    SlotTime : ARRAY[1..4] OF DINT := [0, 0, 0, 0];
    
    (* Helper variables *)
    EmptySlot : INT;
    EmptyRack : INT;
    DoneSlot : INT;
    CooledRack : INT;
    i : INT;
    
    (* Target Times in 0.1s units *)
    (* We need to ensure parts spend 120s at >=180C. *)
    (* Part temp lags Oven Air (205C). *)
    (* Approx time to reach 180C from 25C: *)
    (* Type 1 (tau=150): ~300s. Total ~450s is safe. *)
    (* Type 2 (tau=250): ~500s. Total ~650s is safe. *)
    (* Type 3 (tau=400): ~800s. Total ~950s is safe. *)
    (* These are conservative estimates to guarantee >=120s at >180C *)
    (* while avoiding >210s over-bake for shorter cycles. *)
    
    TargetTime1 : DINT := 4500; (* 450 seconds *)
    TargetTime2 : DINT := 6500; (* 650 seconds *)
    TargetTime3 : DINT := 9500; (* 950 seconds *)
    
    TargetTime : DINT;
    Occupied : BOOL;

END_VAR

(* 1. Update Slot Baking Times *)
(* Only count time when Oven Air is > 190.0 C (1900) to ensure part is heating effectively *)
(* Using 1900 instead of 2000 allows counting time sooner, preventing infinite waits if oven fluctuates *)

(* Slot 1 *)
Occupied := X10;
IF Occupied THEN
    IF SlotType[1] <> 0 THEN
        IF D10 > 1900 THEN
            SlotTime[1] := SlotTime[1] + 1;
        END_IF
    ELSE
        (* Slot occupied but we don't have a type (should not happen normally, reset time) *)
        SlotTime[1] := 0;
    END_IF
ELSE
    SlotTime[1] := 0;
    SlotType[1] := 0;
END_IF

(* Slot 2 *)
Occupied := X11;
IF Occupied THEN
    IF SlotType[2] <> 0 THEN
        IF D10 > 1900 THEN
            SlotTime[2] := SlotTime[2] + 1;
        END_IF
    ELSE
        SlotTime[2] := 0;
    END_IF
ELSE
    SlotTime[2] := 0;
    SlotType[2] := 0;
END_IF

(* Slot 3 *)
Occupied := X12;
IF Occupied THEN
    IF SlotType[3] <> 0 THEN
        IF D10 > 1900 THEN
            SlotTime[3] := SlotTime[3] + 1;
        END_IF
    ELSE
        SlotTime[3] := 0;
    END_IF
ELSE
    SlotTime[3] := 0;
    SlotType[3] := 0;
END_IF

(* Slot 4 *)
Occupied := X13;
IF Occupied THEN
    IF SlotType[4] <> 0 THEN
        IF D10 > 1900 THEN
            SlotTime[4] := SlotTime[4] + 1;
        END_IF
    ELSE
        SlotTime[4] := 0;
    END_IF
ELSE
    SlotTime[4] := 0;
    SlotType[4] := 0;
END_IF

(* 2. Determine Next Action *)
EmptySlot := 0;
EmptyRack := 0;
DoneSlot := 0;
CooledRack := 0;

IF NOT X1 THEN (* Robot is Idle *)
    
    (* Priority 1: Load new part if available and slot empty *)
    IF D1 > 0 AND X0 THEN
        (* Find Empty Slot *)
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
            (* Prepare Load Job *)
            D20 := 1;
            D21 := EmptySlot;
            JobPending := TRUE;
            (* Record Type *)
            IF EmptySlot = 1 THEN SlotType[1] := D0; END_IF
            IF EmptySlot = 2 THEN SlotType[2] := D0; END_IF
            IF EmptySlot = 3 THEN SlotType[3] := D0; END_IF
            IF EmptySlot = 4 THEN SlotType[4] := D0; END_IF
            (* Reset Time *)
            IF EmptySlot = 1 THEN SlotTime[1] := 0; END_IF
            IF EmptySlot = 2 THEN SlotTime[2] := 0; END_IF
            IF EmptySlot = 3 THEN SlotTime[3] := 0; END_IF
            IF EmptySlot = 4 THEN SlotTime[4] := 0; END_IF
        END_IF
    END_IF
    
    (* Priority 2: Unload baked part if ready and rack empty *)
    IF NOT JobPending THEN
        (* Find Done Slot *)
        FOR i := 1 TO 4 DO
            IF DoneSlot = 0 AND SlotType[i] <> 0 THEN
                (* Calculate Target Time *)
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
            (* Find Empty Rack Place *)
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
                (* Prepare Unload Job *)
                D20 := 2;
                D21 := DoneSlot;
                D22 := EmptyRack;
                JobPending := TRUE;
                (* Clear Slot State *)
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
    
    (* Priority 3: Send cooled part to outfeed *)
    IF NOT JobPending THEN
        (* Find Cooled Rack Place *)
        (* Parts must be <= 50C (500) *)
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
            (* Prepare Send Job *)
            D20 := 3;
            D22 := CooledRack;
            JobPending := TRUE;
        END_IF
    END_IF
    
END_IF

(* 3. Execute Job (Rising Edge) *)
IF JobPending AND NOT X1 THEN
    Y1 := TRUE;
    JobPending := FALSE;
ELSE
    Y1 := FALSE;
END_IF

END_PROGRAM
