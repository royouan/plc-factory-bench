(*
    THM-O01 Batch oven with shared robot
    Program runs once per 0.1s scan.
*)

VAR
    (* State machine states *)
    ST_IDLE : INT := 0;
    ST_START_LOAD : INT := 1;
    ST_WAIT_LOAD : INT := 2;
    ST_START_UNLOAD : INT := 3;
    ST_WAIT_UNLOAD : INT := 4;
    ST_START_SEND : INT := 5;
    ST_WAIT_SEND : INT := 6;

    state : INT := ST_IDLE;

    (* Robot job tracking *)
    pendingJob : INT := 0;      (* 1=load, 2=unload, 3=send, 0=none *)
    pendingSlot : INT := 0;
    pendingRack : INT := 0;
    lastJob : INT := 0;         (* Last job number sent to robot *)
    lastJobSlot : INT := 0;
    lastJobRack : INT := 0;

    (* Bake tracking for slots 1-4 *)
    (* slotStartTime[i]: DINT time (in scans) when part entered slot i, 0 if empty *)
    slotStartTime : ARRAY[1..4] OF DINT := [0, 0, 0, 0];
    (* slotHighTime[i]: DINT time (in scans) part has been >= 180C, 0 if not started *)
    slotHighTime : ARRAY[1..4] OF DINT := [0, 0, 0, 0];
    (* slotEverHigh[i]: TRUE once part reached 180C *)
    slotEverHigh : ARRAY[1..4] OF BOOL := [FALSE, FALSE, FALSE, FALSE];
    (* slotType[i]: part type in slot, 0 if empty *)
    slotType : ARRAY[1..4] OF INT := [0, 0, 0, 0];

    (* Rack tracking for places 1-6 *)
    (* rackTime[i]: DINT time (in scans) since part arrived at rack place i, 0 if empty *)
    rackTime : ARRAY[1..6] OF DINT := [0, 0, 0, 0, 0, 0];
    (* rackType[i]: part type at rack place, 0 if empty *)
    rackType : ARRAY[1..6] OF INT := [0, 0, 0, 0, 0, 0];

    (* Counters *)
    partsLoaded : INT := 0;
    partsSent : INT := 0;

    (* Helpers *)
    i : INT;
    j : INT;
    slotTemp : INT;
    ovenAir : INT;
    rackTemp : INT;
    highTarget : INT;
    minHighScans : INT;
    maxTotalScans : INT;
    totalScans : DINT;
    canLoad : BOOL;
    canUnload : BOOL;
    canSend : BOOL;
    readySlot : INT;
    readyRack : INT;
    minHighReady : BOOL;
    overbaked : BOOL;
    isFinished : BOOL;
    robotJustFinished : BOOL;
    edgeDetector : R_TRIG;

    (* Scan counter - just to track time *)
    scanCount : DINT := 0;
END_VAR

(* Initialize R_TRIG *)
edgeDetector(CLK := Y1, Q => , Q := , Q := );  (* Not used this way, let's handle manually *)

(* Manual edge detection for robot finish *)
robotJustFinished := (lastJob > 0) AND (D2 = lastJob) AND (X1 = FALSE);

(* But we need to be careful: D2 holds the LAST finished job.
   We set lastJob when we start a job.
   When X1 goes false, the job is done. D2 should equal lastJob.
   However, if no job was running, D2 might be stale.
   Let's use a flag: jobRunning.
*)

(* Let me restructure with a simpler approach *)

VAR
    jobRunning : BOOL := FALSE;
END_VAR

(* Reset and redo logic more carefully *)

scanCount := scanCount + 1;

(* 
    State Machine Logic
*)

CASE state OF
    ST_IDLE:
        (* Check if all parts are done *)
        isFinished := (partsSent >= D1);
        
        IF isFinished THEN
            (* Done, stay idle *)
            RETURN;
        END_IF;

        (* Robot must be idle *)
        IF (X1 = TRUE) OR (jobRunning = TRUE) THEN
            (* Wait *)
            IF (X1 = FALSE) AND (jobRunning = TRUE) THEN
                (* Robot just became idle, job finished *)
                jobRunning := FALSE;
            END_IF;
            RETURN;
        END_IF;

        (* Try to start a load job *)
        (* Find an empty oven slot *)
        readySlot := 0;
        FOR i := 1 TO 4 DO
            IF (X10 = FALSE) AND (i = 1) THEN
                readySlot := i;
                EXIT;
            ELSIF (X11 = FALSE) AND (i = 2) THEN
                readySlot := i;
                EXIT;
            ELSIF (X12 = FALSE) AND (i = 3) THEN
                readySlot := i;
                EXIT;
            ELSIF (X13 = FALSE) AND (i = 4) THEN
                readySlot := i;
                EXIT;
            END_IF;
        END_FOR;

        (* Actually, let's just check each slot directly *)
        readySlot := 0;
        IF X10 = FALSE THEN
            readySlot := 1;
        ELSIF X11 = FALSE THEN
            readySlot := 2;
        ELSIF X12 = FALSE THEN
            readySlot := 3;
        ELSIF X13 = FALSE THEN
            readySlot := 4;
        END_IF;

        IF (readySlot > 0) AND (X0 = TRUE) AND (D1 > 0) AND (D0 > 0) THEN
            (* We can load *)
            D20 := 1;  (* Job: load *)
            D21 := readySlot;
            D22 := 0;
            Y1 := TRUE;
            jobRunning := TRUE;
            pendingJob := 1;
            pendingSlot := readySlot;
            pendingRack := 0;
            lastJob := 1;
            lastJobSlot := readySlot;
            lastJobRack := 0;
            state := ST_WAIT_LOAD;
            RETURN;
        END_IF;

        (* Try to start an unload job *)
        (* Find a slot where part has met minimum high time and not overbaked *)
        ovenAir := D10;  (* 0.1 C, so 180C = 1800 *)
        readySlot := 0;
        
        FOR i := 1 TO 4 DO
            IF i = 1 THEN
                IF X10 THEN
                    slotType[i] := slotType[i]; (* keep *)
                END_IF;
            ELSIF i = 2 THEN
                IF X11 THEN
                    (* no-op *)
                END_IF;
            ELSIF i = 3 THEN
                IF X12 THEN
                    (* no-op *)
                END_IF;
            ELSIF i = 4 THEN
                IF X13 THEN
                    (* no-op *)
                END_IF;
            END_IF;
        END_FOR;

        (* Let me check each slot for unload readiness *)
        readySlot := 0;
        
        (* Slot 1 *)
        IF X10 AND (slotType[1] > 0) THEN
            (* Calculate if part 1 is ready to unload *)
            (* Part temp follows oven air with first-order lag.
               We estimate: part temp rises toward oven air.
               We track highTime: time spent at >= 180C (1800 in 0.1C units).
               Since part temp is not measured, we use the fact that:
               - Part enters at 25C (250)
               - Oven air is ~205C (2050)
               - Part reaches 180C (1800) after some time depending on type.
               
               For type 1: tau = 150s = 1500 scans
               Part temp T(t) = 205 + (25-205)*exp(-t/150) = 205 - 180*exp(-t/150)
               T(t) >= 180 => 205 - 180*exp(-t/150) >= 180
               25 >= 180*exp(-t/150)
               exp(-t/150) <= 25/180 = 0.1389
               -t/150 <= ln(0.1389) = -1.974
               t >= 150 * 1.974 = 296.1 s = 2961 scans
               
               But this is when the part *first* reaches 180C.
               The bake window is: at least 120s at >= 180C, at most 210s total at >= 180C.
               
               So we need to track how long the part has been at >= 180C.
               Since we don't measure part temp, we must estimate.
               
               Alternative approach: Since the oven is at 205C and the part follows a first-order lag,
               once the part reaches 180C, it stays there (since oven is 205C > 180C).
               So the time at >= 180C is simply: (current time) - (time when part first reached 180C).
               
               We can precompute the time to reach 180C for each type:
               Type 1: tau=150s, t_180 = 150 * ln(180/25) = 150 * ln(7.2) = 150 * 1.9741 = 296.1s
               Type 2: tau=250s, t_180 = 250 * ln(180/25) = 250 * 1.9741 = 493.5s
               Type 3: tau=400s, t_180 = 400 * ln(180/25) = 400 * 1.9741 = 789.6s
               
               So for each part in a slot, we know:
               - When it entered the slot (slotStartTime[i])
               - Its type (slotType[i])
               - We can compute when it reached 180C: slotStartTime[i] + t_180(type)
               - Time at >= 180C: current time - (slotStartTime[i] + t_180(type)), if current time > slotStartTime[i] + t_180(type)
               
               Min high time: 120s = 1200 scans
               Max total high time: 210s = 2100 scans
               
               So unload is allowed when:
               highTime >= 1200 AND highTime <= 2100
            *)
        END_IF;
        
        (* This is getting complex. Let me track highTime properly.
           For each occupied slot, each scan:
           - If part has reached 180C (i.e., scans in slot >= t_180 for its type), increment highTime.
           - highTime is in scans (0.1s each).
        *)
        
        (* Update high time tracking for all occupied slots *)
        FOR i := 1 TO 4 DO
            IF i = 1 THEN
                IF X10 AND (slotType[1] > 0) THEN
                    (* Compute t_180 for type slotType[1] *)
                    IF slotType[1] = 1 THEN
                        highTarget := 2961;  (* scans to reach 180C *)
                    ELSIF slotType[1] = 2 THEN
                        highTarget := 4935;
                    ELSIF slotType[1] = 3 THEN
                        highTarget := 7896;
                    ELSE
                        highTarget := 0;
                    END_IF;
                    
                    totalScans := scanCount - slotStartTime[1];
                    IF totalScans >= highTarget THEN
                        IF slotEverHigh[1] = FALSE THEN
                            slotEverHigh[1] := TRUE;
                            slotHighTime[1] := 0;
                        END_IF;
                        slotHighTime[1] := slotHighTime[1] + 1;
                    END_IF;
                END_IF;
            ELSIF i = 2 THEN
                IF X11 AND (slotType[2] > 0) THEN
                    IF slotType[2] = 1 THEN
                        highTarget := 2961;
                    ELSIF slotType[2] = 2 THEN
                        highTarget := 4935;
                    ELSIF slotType[2] = 3 THEN
                        highTarget := 7896;
                    ELSE
                        highTarget := 0;
                    END_IF;
                    
                    totalScans := scanCount - slotStartTime[2];
                    IF totalScans >= highTarget THEN
                        IF slotEverHigh[2] = FALSE THEN
                            slotEverHigh[2] := TRUE;
                            slotHighTime[2] := 0;
                        END_IF;
                        slotHighTime[2] := slotHighTime[2] + 1;
                    END_IF;
                END_IF;
            ELSIF i = 3 THEN
                IF X12 AND (slotType[3] > 0) THEN
                    IF slotType[3] = 1 THEN
                        highTarget := 2961;
                    ELSIF slotType[3] = 2 THEN
                        highTarget := 4935;
                    ELSIF slotType[3] = 3 THEN
                        highTarget := 7896;
                    ELSE
                        highTarget := 0;
                    END_IF;
                    
                    totalScans := scanCount - slotStartTime[3];
                    IF totalScans >= highTarget THEN
                        IF slotEverHigh[3] = FALSE THEN
                            slotEverHigh[3] := TRUE;
                            slotHighTime[3] := 0;
                        END_IF;
                        slotHighTime[3] := slotHighTime[3] + 1;
                    END_IF;
                END_IF;
            ELSIF i = 4 THEN
                IF X13 AND (slotType[4] > 0) THEN
                    IF slotType[4] = 1 THEN
                        highTarget := 2961;
                    ELSIF slotType[4] = 2 THEN
                        highTarget := 4935;
                    ELSIF slotType[4] = 3 THEN
                        highTarget := 7896;
                    ELSE
                        highTarget := 0;
                    END_IF;
                    
                    totalScans := scanCount - slotStartTime[4];
                    IF totalScans >= highTarget THEN
                        IF slotEverHigh[4] = FALSE THEN
                            slotEverHigh[4] := TRUE;
                            slotHighTime[4] := 0;
                        END_IF;
                        slotHighTime[4] := slotHighTime[4] + 1;
                    END_IF;
                END_IF;
            END_IF;
        END_FOR;
        
        (* Now find a slot ready for unload *)
        readySlot := 0;
        
        (* Slot 1 *)
        IF X10 AND (slotType[1] > 0) AND (slotEverHigh[1] = TRUE) THEN
            minHighReady := (slotHighTime[1] >= 1200);
            overbaked := (slotHighTime[1] > 2100);
            IF minHighReady AND NOT overbaked THEN
                readySlot := 1;
            END_IF;
        END_IF;
        
        IF readySlot = 0 THEN
            IF X11 AND (slotType[2] > 0) AND (slotEverHigh[2] = TRUE) THEN
                minHighReady := (slotHighTime[2] >= 1200);
                overbaked := (slotHighTime[2] > 2100);
                IF minHighReady AND NOT overbaked THEN
                    readySlot := 2;
                END_IF;
            END_IF;
        END_IF;
        
        IF readySlot = 0 THEN
            IF X12 AND (slotType[3] > 0) AND (slotEverHigh[3] = TRUE) THEN
                minHighReady := (slotHighTime[3] >= 1200);
                overbaked := (slotHighTime[3] > 2100);
                IF minHighReady AND NOT overbaked THEN
                    readySlot := 3;
                END_IF;
            END_IF;
        END_IF;
        
        IF readySlot = 0 THEN
            IF X13 AND (slotType[4] > 0) AND (slotEverHigh[4] = TRUE) THEN
                minHighReady := (slotHighTime[4] >= 1200);
                overbaked := (slotHighTime[4] > 2100);
                IF minHighReady AND NOT overbaked THEN
                    readySlot := 4;
                END_IF;
            END_IF;
        END_IF;
        
        IF readySlot > 0 THEN
            (* Find an empty rack place *)
            readyRack := 0;
            IF X20 = FALSE THEN
                readyRack := 1;
            ELSIF X21 = FALSE THEN
                readyRack := 2;
            ELSIF X22 = FALSE THEN
                readyRack := 3;
            ELSIF X23 = FALSE THEN
                readyRack := 4;
            ELSIF X24 = FALSE THEN
                readyRack := 5;
            ELSIF X25 = FALSE THEN
                readyRack := 6;
            END_IF;
            
            IF readyRack > 0 THEN
                D20 := 2;  (* Job: unload *)
                D21 := readySlot;
                D22 := readyRack;
                Y1 := TRUE;
                jobRunning := TRUE;
                pendingJob := 2;
                pendingSlot := readySlot;
                pendingRack := readyRack;
                lastJob := 2;
                lastJobSlot := readySlot;
                lastJobRack := readyRack;
                state := ST_WAIT_UNLOAD;
                RETURN;
            END_IF;
        END_IF;
        
        (* Try to start a send job *)
        (* Find a rack place with part cooled to <= 50C (500 in 0.1C) *)
        readyRack := 0;
        IF X20 AND (D40 <= 500) THEN
            readyRack := 1;
        ELSIF X21 AND (D41 <= 500) THEN
            readyRack := 2;
        ELSIF X22 AND (D42 <= 500) THEN
            readyRack := 3;
        ELSIF X23 AND (D43 <= 500) THEN
            readyRack := 4;
        ELSIF X24 AND (D44 <= 500) THEN
            readyRack := 5;
        ELSIF X25 AND (D45 <= 500) THEN
            readyRack := 6;
        END_IF;
        
        IF readyRack > 0 THEN
            D20 := 3;  (* Job: send *)
            D21 := 0;
            D22 := readyRack;
            Y1 := TRUE;
            jobRunning := TRUE;
            pendingJob := 3;
            pendingSlot := 0;
            pendingRack := readyRack;
            lastJob := 3;
            lastJobSlot := 0;
            lastJobRack := readyRack;
            state := ST_WAIT_SEND;
            RETURN;
        END_IF;
        
        (* No action available, stay idle *)
        
    ST_WAIT_LOAD:
        (* Robot is performing load job *)
        IF (X1 = FALSE) AND (jobRunning = TRUE) THEN
            (* Load job finished *)
            jobRunning := FALSE;
            partsLoaded := partsLoaded + 1;
            
            (* Update slot tracking *)
            IF pendingSlot = 1 THEN
                slotStartTime[1] := scanCount;
                slotHighTime[1] := 0;
                slotEverHigh[1] := FALSE;
                slotType[1] := D0;
            ELSIF pendingSlot = 2 THEN
                slotStartTime[2] := scanCount;
                slotHighTime[2] := 0;
                slotEverHigh[2] := FALSE;
                slotType[2] := D0;
            ELSIF pendingSlot = 3 THEN
                slotStartTime[3] := scanCount;
                slotHighTime[3] := 0;
                slotEverHigh[3] := FALSE;
                slotType[3] := D0;
            ELSIF pendingSlot = 4 THEN
                slotStartTime[4] := scanCount;
                slotHighTime[4] := 0;
                slotEverHigh[4] := FALSE;
                slotType[4] := D0;
            END_IF;
            
            Y1 := FALSE;
            state := ST_IDLE;
        END_IF;
        
    ST_WAIT_UNLOAD:
        (* Robot is performing unload job *)
        IF (X1 = FALSE) AND (jobRunning = TRUE) THEN
            (* Unload job finished *)
            jobRunning := FALSE;
            
            (* The part is now on the rack. Rack place becomes occupied at 22s after start,
               but for our tracking, we note that the slot is now empty and rack is now occupied.
               The plant will handle the actual movement. We just need to track for future sends.
            *)
            
            (* Clear slot tracking *)
            IF pendingSlot = 1 THEN
                slotStartTime[1] := 0;
                slotHighTime[1] := 0;
                slotEverHigh[1] := FALSE;
                slotType[1] := 0;
            ELSIF pendingSlot = 2 THEN
                slotStartTime[2] := 0;
                slotHighTime[2] := 0;
                slotEverHigh[2] := FALSE;
                slotType[2] := 0;
            ELSIF pendingSlot = 3 THEN
                slotStartTime[3] := 0;
                slotHighTime[3] := 0;
                slotEverHigh[3] := FALSE;
                slotType[3] := 0;
            ELSIF pendingSlot = 4 THEN
                slotStartTime[4] := 0;
                slotHighTime[4] := 0;
                slotEverHigh[4] := FALSE;
                slotType[4] := 0;
            END_IF;
            
            (* Set rack tracking - part arrives at rack 22s after unload start.
               But the robot job finishes at 16s (door closes). The part reaches rack at 22s.
               We'll start rackTime when the rack place becomes occupied.
               For simplicity, we'll initialize rackTime now and the plant will handle the rest.
               Actually, we should wait until the rack place is actually occupied.
               Let's just mark the rack type now, and start timing when X2x turns on.
            *)
            IF pendingRack = 1 THEN
                rackType[1] := slotType[pendingSlot];
            ELSIF pendingRack = 2 THEN
                rackType[2] := slotType[pendingSlot];
            ELSIF pendingRack = 3 THEN
                rackType[3] := slotType[pendingSlot];
            ELSIF pendingRack = 4 THEN
                rackType[4] := slotType[pendingSlot];
            ELSIF pendingRack = 5 THEN
                rackType[5] := slotType[pendingSlot];
            ELSIF pendingRack = 6 THEN
                rackType[6] := slotType[pendingSlot];
            END_IF;
            
            Y1 := FALSE;
            state := ST_IDLE;
        END_IF;
        
    ST_WAIT_SEND:
        (* Robot is performing send job *)
        IF (X1 = FALSE) AND (jobRunning = TRUE) THEN
            (* Send job finished *)
            jobRunning := FALSE;
            partsSent := partsSent + 1;
            
            (* Clear rack tracking *)
            IF pendingRack = 1 THEN
                rackTime[1] := 0;
                rackType[1] := 0;
            ELSIF pendingRack = 2 THEN
                rackTime[2] := 0;
                rackType[2] := 0;
            ELSIF pendingRack = 3 THEN
                rackTime[3] := 0;
                rackType[3] := 0;
            ELSIF pendingRack = 4 THEN
                rackTime[4] := 0;
                rackType[4] := 0;
            ELSIF pendingRack = 5 THEN
                rackTime[5] := 0;
                rackType[5] := 0;
            ELSIF pendingRack = 6 THEN
                rackTime[6] := 0;
                rackType[6] := 0;
            END_IF;
            
            Y1 := FALSE;
            state := ST_IDLE;
        END_IF;
        
    ELSE
        (* Unknown state, reset *)
        state := ST_IDLE;
END_CASE

(* Update rack time for occupied places *)
FOR i := 1 TO 6 DO
    IF i = 1 THEN
        IF X20 AND (rackType[1] > 0) THEN
            IF rackTime[1] = 0 THEN
                rackTime[1] := scanCount;
            END_IF;
        ELSE
            rackTime[1] := 0;
        END_IF;
    ELSIF i = 2 THEN
        IF X21 AND (rackType[2] > 0) THEN
            IF rackTime[2] = 0 THEN
                rackTime[2] := scanCount;
            END_IF;
        ELSE
            rackTime[2] := 0;
        END_IF;
    ELSIF i = 3 THEN
        IF X22 AND (rackType[3] > 0) THEN
            IF rackTime[3] = 0 THEN
                rackTime[3] := scanCount;
            END_IF;
        ELSE
            rackTime[3] := 0;
        END_IF;
    ELSIF i = 4 THEN
        IF X23 AND (rackType[4] > 0) THEN
            IF rackTime[4] = 0 THEN
                rackTime[4] := scanCount;
            END_IF;
        ELSE
            rackTime[4] := 0;
        END_IF;
    ELSIF i = 5 THEN
        IF X24 AND (rackType[5] > 0) THEN
            IF rackTime[5] = 0 THEN
                rackTime[5] := scanCount;
            END_IF;
        ELSE
            rackTime[5] := 0;
        END_IF;
    ELSIF i = 6 THEN
        IF X25 AND (rackType[6] > 0) THEN
            IF rackTime[6] = 0 THEN
                rackTime[6] := scanCount;
            END_IF;
        ELSE
            rackTime[6] := 0;
        END_IF;
    END_IF;
END_FOR
