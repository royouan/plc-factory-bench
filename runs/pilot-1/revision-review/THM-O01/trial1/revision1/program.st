(* THM-O01: Batch oven with a shared robot *)

PROGRAM
VAR
    (* Timers *)
    tRobotJob: TON;
    tBake: TON;
    tCool: TON;
    
    (* Triggers *)
    trigX1: R_TRIG;
    trigD2: R_TRIG;
    
    (* State Machine *)
    state: INT := 0;
    
    (* Robot Job Management *)
    lastJobId: INT := 0;
    currentJobId: INT := 0;
    pendingJobType: INT := 0;
    pendingJobSlot: INT := 0;
    pendingJobPlace: INT := 0;
    
    (* Oven Slot Tracking *)
    slotType: ARRAY[1..4] OF INT := [0, 0, 0, 0];
    slotEnteredTime: ARRAY[1..4] OF DINT := [0, 0, 0, 0];
    
    (* Rack Place Tracking *)
    rackPlaceType: ARRAY[1..6] OF INT := [0, 0, 0, 0, 0, 0];
    
    (* Counters *)
    partsLoaded: INT := 0;
    partsSent: INT := 0;
    totalParts: INT := 0;
    
    (* Loop variables *)
    i: INT;
    j: INT;
    
    (* Constants *)
    OVEN_TARGET_TEMP: REAL := 1800.0;
    OUTFEED_MAX_TEMP: REAL := 500.0;
    
    (* Type-specific parameters (in scans, 1 scan = 0.1s) *)
    (* t_reach = tau * ln(180/25) = tau * 1.9741 *)
    (* MIN_HOT = 120s = 1200 scans *)
    (* MAX_HOT = 210s = 2100 scans *)
    
    (* Type 1: tau=150, t_reach_scans = 150 * 10 * 1.9741 = 2961 *)
    T_REACH_1: DINT := 2961;
    (* Type 2: tau=250, t_reach_scans = 250 * 10 * 1.9741 = 4935 *)
    T_REACH_2: DINT := 4935;
    (* Type 3: tau=400, t_reach_scans = 400 * 10 * 1.9741 = 7896 *)
    T_REACH_3: DINT := 7896;
    
    MIN_HOT_SCANS: DINT := 1200;
    
    (* Temp variables for logic *)
    t_reach_scans: DINT;
    min_unload_scans: DINT;
    max_unload_scans: DINT;
    slotToUnload: INT;
    rackToUse: INT;
    slotToLoad: INT;
    rackToSend: INT;
    tempVal: REAL;
    ovenReady: BOOL;
    jobIssued: BOOL;
    
END_VAR

(* --- Initialization --- *)
IF state = 0 THEN
    state := 1;
    FOR i := 1 TO 4 DO
        slotType[i] := 0;
        slotEnteredTime[i] := 0;
    END_FOR;
    FOR i := 1 TO 6 DO
        rackPlaceType[i] := 0;
    END_FOR;
    partsLoaded := 0;
    partsSent := 0;
    totalParts := 0;
    lastJobId := 0;
    Y1 := FALSE;
    D20 := 0;
    D21 := 0;
    D22 := 0;
END_IF;

(* --- Detect Edges for Job Completion --- *)
(* We track D2 changes to know when a job finishes *)
IF D2 <> lastJobId AND D2 > 0 THEN
    currentJobId := D2;
    
    CASE currentJobId OF
        1: (* Load finished: Part is now in Oven Slot D21 *)
            IF D21 >= 1 AND D21 <= 4 THEN
                slotType[D21] := D0;
                slotEnteredTime[D21] := 0;
                partsLoaded := partsLoaded + 1;
            END_IF;
        2: (* Unload finished: Part moved from Oven Slot D21 to Rack Place D22 *)
            IF D21 >= 1 AND D21 <= 4 AND D22 >= 1 AND D22 <= 6 THEN
                rackPlaceType[D22] := slotType[D21];
                slotType[D21] := 0;
                slotEnteredTime[D21] := 0;
            END_IF;
        3: (* Send finished: Part moved from Rack Place D22 to Outfeed *)
            IF D22 >= 1 AND D22 <= 6 THEN
                rackPlaceType[D22] := 0;
                partsSent := partsSent + 1;
            END_IF;
    END_CASE;
    
    lastJobId := D2;
END_IF;

(* --- State Machine Logic --- *)
CASE state OF
    1: (* Preheat State *)
        (* Wait for oven to be hot enough to start loading effectively *)
        (* Oven target is 205C. We start loading when >= 180C (1800 in 0.1C units) *)
        IF D10 >= 1800 THEN
            state := 2;
        END_IF;
        
    2: (* Running State *)
        (* Update slot timers *)
        FOR i := 1 TO 4 DO
            IF slotType[i] > 0 THEN
                slotEnteredTime[i] := slotEnteredTime[i] + 1;
            END_IF;
        END_FOR;
        
        (* Total parts is determined by initial D1 *)
        IF totalParts = 0 AND D1 > 0 THEN
            totalParts := D1;
        END_IF;
        
        (* Check Completion *)
        IF D1 = 0 AND partsSent >= totalParts AND totalParts > 0 THEN
            state := 3;
        END_IF;
        
        (* --- Job Decision Logic --- *)
        IF X1 = FALSE THEN
            (* Robot is free. Decide next job. *)
            jobIssued := FALSE;
            
            (* Priority 1: Unload oven slots that are ready *)
            slotToUnload := 0;
            FOR i := 1 TO 4 DO
                IF slotType[i] > 0 THEN
                    CASE slotType[i] OF
                        1: t_reach_scans := T_REACH_1;
                        2: t_reach_scans := T_REACH_2;
                        3: t_reach_scans := T_REACH_3;
                        ELSE t_reach_scans := 0;
                    END_CASE;
                    min_unload_scans := t_reach_scans + MIN_HOT_SCANS;
                    
                    IF slotEnteredTime[i] >= min_unload_scans THEN
                        slotToUnload := i;
                        EXIT;
                    END_IF;
                END_IF;
            END_FOR;
            
            IF slotToUnload > 0 THEN
                (* Find a free rack place *)
                rackToUse := 0;
                FOR j := 1 TO 6 DO
                    IF rackPlaceType[j] = 0 THEN
                        rackToUse := j;
                        EXIT;
                    END_IF;
                END_FOR;
                
                IF rackToUse > 0 THEN
                    (* Issue Unload Job *)
                    D20 := 2;
                    D21 := slotToUnload;
                    D22 := rackToUse;
                    Y1 := TRUE;
                    jobIssued := TRUE;
                END_IF;
            END_IF;
            
            (* Priority 2: Load new parts if oven has space and parts are waiting *)
            IF NOT jobIssued THEN
                IF X0 = TRUE AND D1 > 0 THEN
                    (* Find a free oven slot *)
                    slotToLoad := 0;
                    FOR i := 1 TO 4 DO
                        IF slotType[i] = 0 THEN
                            slotToLoad := i;
                            EXIT;
                        END_IF;
                    END_FOR;
                    
                    IF slotToLoad > 0 THEN
                        (* Issue Load Job *)
                        D20 := 1;
                        D21 := slotToLoad;
                        D22 := 0;
                        Y1 := TRUE;
                        jobIssued := TRUE;
                    END_IF;
                END_IF;
            END_IF;
            
            (* Priority 3: Send parts from rack if cooled enough *)
            IF NOT jobIssued THEN
                rackToSend := 0;
                FOR j := 1 TO 6 DO
                    IF rackPlaceType[j] > 0 THEN
                        CASE j OF
                            1: tempVal := D40;
                            2: tempVal := D41;
                            3: tempVal := D42;
                            4: tempVal := D43;
                            5: tempVal := D44;
                            6: tempVal := D45;
                        END_CASE;
                        
                        IF tempVal <= OUTFEED_MAX_TEMP THEN
                            rackToSend := j;
                            EXIT;
                        END_IF;
                    END_IF;
                END_FOR;
                
                IF rackToSend > 0 THEN
                    (* Issue Send Job *)
                    D20 := 3;
                    D21 := 0;
                    D22 := rackToSend;
                    Y1 := TRUE;
                    jobIssued := TRUE;
                END_IF;
            END_IF;
            
            (* If no job was issued, clear D20 to avoid confusion *)
            IF NOT jobIssued THEN
                (* Y1 should be FALSE *)
                Y1 := FALSE;
                D20 := 0;
                D21 := 0;
                D22 := 0;
            END_IF;
        ELSE
            (* Robot is busy *)
            Y1 := FALSE;
            (* Keep D20/D21/D22 as they are until job finishes, 
               but it doesn't matter much as long as Y1 is low *)
        END_IF;
        
    3: (* Done State *)
        Y1 := FALSE;
        D20 := 0;
        D21 := 0;
        D22 := 0;
END_CASE;

END_PROGRAM
