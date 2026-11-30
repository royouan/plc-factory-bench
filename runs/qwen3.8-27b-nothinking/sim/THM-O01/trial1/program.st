(* THM-O01: Batch oven with a shared robot *)

VAR
    (* State Machine *)
    state: INT := 0;
    
    (* Robot Job Management *)
    lastJobId: INT := 0;
    currentJobId: INT := 0;
    
    (* Oven Slot Tracking *)
    (* slotType[i]: Type of part in slot i (1,2,3), 0 if empty *)
    slotType: ARRAY[1..4] OF INT := [0, 0, 0, 0];
    (* slotEnteredTime[i]: Scan count when part was loaded into slot i *)
    slotEnteredTime: ARRAY[1..4] OF DINT := [0, 0, 0, 0];
    
    (* Rack Place Tracking *)
    (* rackPlaceType[i]: Type of part in rack place i (1,2,3), 0 if empty *)
    rackPlaceType: ARRAY[1..6] OF INT := [0, 0, 0, 0, 0, 0];
    
    (* Counters *)
    partsSent: INT := 0;
    totalParts: INT := 0;
    
    (* Loop variables *)
    i: INT;
    j: INT;
    
    (* Temp variables for logic *)
    t_reach_scans: DINT;
    min_unload_scans: DINT;
    max_unload_scans: DINT;
    slotToUnload: INT;
    rackToUse: INT;
    slotToLoad: INT;
    rackToSend: INT;
    tempVal: REAL;
    jobIssued: BOOL;
    bestSlot: INT;
    bestTime: DINT;
    
END_VAR

(* --- Constants --- *)
(* 1 scan = 0.1s *)
(* t_reach = tau * ln((205-25)/(205-180)) = tau * ln(180/25) ≈ tau * 1.9741 *)
(* Type 1: tau=150s -> t_reach ≈ 296.1s = 2961 scans *)
(* Type 2: tau=250s -> t_reach ≈ 493.5s = 4935 scans *)
(* Type 3: tau=400s -> t_reach ≈ 789.6s = 7896 scans *)
(* MIN_HOT = 120s = 1200 scans *)
(* MAX_HOT = 210s = 2100 scans *)
(* Total time in oven = t_reach + MIN_HOT (min) to t_reach + MAX_HOT (max) *)

(* --- Initialization --- *)
IF state = 0 THEN
    state := 1;
    Y1 := FALSE;
    D20 := 0;
    D21 := 0;
    D22 := 0;
END_IF;

(* --- Detect Job Completion --- *)
IF D2 <> lastJobId AND D2 > 0 THEN
    currentJobId := D2;
    
    CASE currentJobId OF
        1: (* Load finished: Part is now in Oven Slot D21 *)
            IF D21 >= 1 AND D21 <= 4 THEN
                (* Only record if the part actually loaded (X0 was true and D1 > 0) *)
                (* Note: D0 and D1 change after the job, so we rely on the fact that 
                   we only command a load when X0=TRUE and D1>0. 
                   The simulator updates slot occupancy on load completion. *)
                IF X10 = TRUE AND D21 = 1 OR 
                   X11 = TRUE AND D21 = 2 OR 
                   X12 = TRUE AND D21 = 3 OR 
                   X13 = TRUE AND D21 = 4 THEN
                    slotType[D21] := D0;
                    slotEnteredTime[D21] := 0;
                END_IF;
            END_IF;
        2: (* Unload finished: Part moved from Oven Slot D21 to Rack Place D22 *)
            IF D21 >= 1 AND D21 <= 4 AND D22 >= 1 AND D22 <= 6 THEN
                (* Move type info from slot to rack *)
                IF slotType[D21] > 0 THEN
                    rackPlaceType[D22] := slotType[D21];
                END_IF;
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
        (* Wait for oven to be hot enough. 
           The oven heats from 25C at 0.6C/s to 205C.
           180C is reached at (180-25)/0.6 = 258.3s.
           We can start loading once the oven is significantly hot.
           Let's wait until D10 >= 1900 (190.0 C) to be safe and efficient.
        *)
        IF D10 >= 1900 THEN
            state := 2;
        END_IF;
        
    2: (* Running State *)
        (* Update slot timers *)
        FOR i := 1 TO 4 DO
            IF slotType[i] > 0 THEN
                slotEnteredTime[i] := slotEnteredTime[i] + 1;
            END_IF;
        END_FOR;
        
        (* Initialize total parts *)
        IF totalParts = 0 AND D1 > 0 THEN
            totalParts := D1;
        END_IF;
        
        (* Check Completion *)
        IF D1 = 0 AND partsSent >= totalParts AND totalParts > 0 THEN
            state := 3;
        END_IF;
        
        (* --- Job Decision Logic --- *)
        IF X1 = FALSE THEN
            jobIssued := FALSE;
            
            (* Priority 1: Unload oven slots that are ready *)
            (* Find the slot that is oldest and ready, or closest to max time *)
            slotToUnload := 0;
            bestTime := 9999999;
            
            FOR i := 1 TO 4 DO
                IF slotType[i] > 0 THEN
                    (* Calculate t_reach for this slot's part type *)
                    CASE slotType[i] OF
                        1: t_reach_scans := 2961;
                        2: t_reach_scans := 4935;
                        3: t_reach_scans := 7896;
                        ELSE t_reach_scans := 0;
                    END_CASE;
                    
                    min_unload_scans := t_reach_scans + 1200; (* t_reach + 120s *)
                    max_unload_scans := t_reach_scans + 2100; (* t_reach + 210s *)
                    
                    (* Check if ready to unload (time >= min_unload_scans) *)
                    IF slotEnteredTime[i] >= min_unload_scans THEN
                        (* Prioritize the slot that has been in the oven the longest 
                           (oldest entry time) to prevent over-baking *)
                        IF slotEnteredTime[i] < bestTime THEN
                            bestTime := slotEnteredTime[i];
                            slotToUnload := i;
                        END_IF;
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
                    (* Find a free oven slot, checking both our tracking and physical inputs *)
                    slotToLoad := 0;
                    FOR i := 1 TO 4 DO
                        IF slotType[i] = 0 THEN
                            (* Double-check with physical input just in case *)
                            IF (i = 1 AND X10 = FALSE) OR
                               (i = 2 AND X11 = FALSE) OR
                               (i = 3 AND X12 = FALSE) OR
                               (i = 4 AND X13 = FALSE) THEN
                                slotToLoad := i;
                                EXIT;
                            END_IF;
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
                        (* Check pyrometer temperature *)
                        CASE j OF
                            1: tempVal := D40;
                            2: tempVal := D41;
                            3: tempVal := D42;
                            4: tempVal := D43;
                            5: tempVal := D44;
                            6: tempVal := D45;
                            ELSE: tempVal := 9999.0;
                        END_CASE;
                        
                        IF tempVal <= 500.0 THEN (* 50.0 C *)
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
            
            (* Reset outputs if no job was issued *)
            IF NOT jobIssued THEN
                Y1 := FALSE;
                D20 := 0;
                D21 := 0;
                D22 := 0;
            END_IF;
        ELSE
            (* Robot is busy *)
            Y1 := FALSE;
        END_IF;
        
    3: (* Done State *)
        Y1 := FALSE;
        D20 := 0;
        D21 := 0;
        D22 := 0;
END_CASE;
