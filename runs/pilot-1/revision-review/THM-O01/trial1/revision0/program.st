(* THM-O01: Batch oven with a shared robot *)

VAR
    (* Timers *)
    tRobotJob: TON;
    tBake: TON;
    tCool: TON;
    
    (* Triggers *)
    trigX1: R_TRIG;      (* Rising edge of robot busy -> job started *)
    trigD2: R_TRIG;      (* Rising edge of D2 -> job finished *)
    
    (* State Machine *)
    state: INT;          (* 0=Init, 1=Preheat, 2=Run, 3=Done *)
    
    (* Robot Job Management *)
    lastJobId: INT;
    currentJobId: INT;
    pendingJobType: INT;
    pendingJobSlot: INT;
    pendingJobPlace: INT;
    
    (* Oven Slot Tracking *)
    (* slotType[i]: Type of part in slot i (1,2,3), 0 if empty *)
    slotType: ARRAY[1..4] OF INT;
    slotEnteredTime[i]: DINT;
    slotHotTime[i]: DINT;  (* Accumulated time >= 180C while in slot *)
    slotMaxHotTime[i]: DINT; (* Time limit for this type *)
    slotMinHotTime[i]: DINT; (* Min time required for this type *)
    
    (* Rack Place Tracking *)
    rackPlaceType: ARRAY[1..6] OF INT;
    rackPlaceEnteredTime: ARRAY[1..6] OF DINT;
    
    (* Counters *)
    partsLoaded: INT;
    partsSent: INT;
    totalParts: INT;
    
    (* Loop variables *)
    i: INT;
    j: INT;
    
    (* Constants *)
    OVEN_TARGET_TEMP: REAL := 1800.0; (* 180.0 C in 0.1C units *)
    OUTFEED_MAX_TEMP: REAL := 500.0;  (* 50.0 C in 0.1C units *)
    SCAN_TIME_S: REAL := 0.1;
    
    (* Type-specific parameters (in seconds) *)
    MIN_HOT_1: DINT := 120;
    MIN_HOT_2: DINT := 120;
    MIN_HOT_3: DINT := 120;
    MAX_HOT_1: DINT := 210;
    MAX_HOT_2: DINT := 210;
    MAX_HOT_3: DINT := 210;
    
    (* Estimated time to reach 180C and time to cool to 50C for scheduling *)
    (* t1=150s, t2=250s, t3=400s. Oven ~205C. Part enters at 25C. *)
    (* Time to 180C: T * ln((205-25)/(205-180)) = T * ln(180/25) = T * 1.981 *)
    (* Time from 205C to 50C in ambient (25C): T * ln((205-25)/(50-25)) = T * ln(180/25) = T * 1.981 *)
    (* We need to wait until part is hot enough. We track this in simulation via D40 pyrometer. *)
    
    (* Preheat check *)
    ovenReady: BOOL;
    
    (* Robot busy edge tracking *)
    prevX1: BOOL;
    prevD2: INT;
    
END_VAR

(* --- Initialization --- *)
IF state = 0 THEN
    state := 1;
    FOR i := 1 TO 4 DO
        slotType[i] := 0;
        slotEnteredTime[i] := 0;
        slotHotTime[i] := 0;
    END_FOR;
    FOR i := 1 TO 6 DO
        rackPlaceType[i] := 0;
        rackPlaceEnteredTime[i] := 0;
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

(* --- Read Inputs & Detect Edges --- *)
trigX1(CLK := X1, Q => , Q := );
trigD2(CLK := (D2 <> lastJobId) AND (D2 <> 0), Q => , Q := );

(* Detect when a new job starts (X1 goes true) *)
IF X1 = TRUE AND prevX1 = FALSE THEN
    (* Job just started *)
    (* The job that was just started is the one in D20, D21, D22 *)
    (* But D20 etc are outputs. The job ID is implicitly the last one we commanded. *)
    (* Actually, D2 shows the LAST job FINISHED. *)
    (* When X1 rises, the robot starts executing the job defined in D20/D21/D22. *)
    (* We need to track which slot/rack place is being worked on. *)
    (* We stored the pending job when we issued Y1. *)
    (* Let's update the state based on the pending job we issued. *)
END_IF;

(* Detect when a job finishes (D2 changes) *)
IF trigD2.Q = TRUE THEN
    currentJobId := D2;
    
    (* Update plant state based on finished job *)
    CASE currentJobId OF
        1: (* Load finished: Part is now in Oven Slot D21 *)
            IF D21 >= 1 AND D21 <= 4 THEN
                slotType[D21] := D0; (* Record the type of the part that was loaded *)
                (* Wait, D0 is the waiting part type. Once loaded, it's no longer waiting. *)
                (* The slot now contains a part of type slotType[D21]. *)
                slotEnteredTime[D21] := 0;
                slotHotTime[D21] := 0;
                
                (* Set min/max hot times based on type *)
                CASE slotType[D21] OF
                    1:
                        slotMinHotTime[D21] := MIN_HOT_1;
                        slotMaxHotTime[D21] := MAX_HOT_1;
                    2:
                        slotMinHotTime[D21] := MIN_HOT_2;
                        slotMaxHotTime[D21] := MAX_HOT_2;
                    3:
                        slotMinHotTime[D21] := MIN_HOT_3;
                        slotMaxHotTime[D21] := MAX_HOT_3;
                END_CASE;
                
                partsLoaded := partsLoaded + 1;
            END_IF;
        2: (* Unload finished: Part moved from Oven Slot D21 to Rack Place D22 *)
            IF D21 >= 1 AND D21 <= 4 AND D22 >= 1 AND D22 <= 6 THEN
                (* Move type info from slot to rack *)
                rackPlaceType[D22] := slotType[D21];
                rackPlaceEnteredTime[D22] := 0;
                
                (* Clear slot *)
                slotType[D21] := 0;
                slotEnteredTime[D21] := 0;
                slotHotTime[D21] := 0;
            END_IF;
        3: (* Send finished: Part moved from Rack Place D22 to Outfeed *)
            IF D22 >= 1 AND D22 <= 6 THEN
                (* Clear rack place *)
                rackPlaceType[D22] := 0;
                rackPlaceEnteredTime[D22] := 0;
                partsSent := partsSent + 1;
            END_IF;
    END_CASE;
    
    lastJobId := D2;
END_IF;

prevX1 := X1;

(* --- State Machine Logic --- *)

CASE state OF
    1: (* Preheat State *)
        (* Wait for oven to be hot enough. 
           The spec says "Bake: every part must spend at least 120s at 180C".
           The oven heats at max 0.6 C/s from 25C to 205C. 
           Time to 180C: (180-25)/0.6 = 258s = 2580 scans.
           However, the problem says "Oven: ... holds the air at 205C".
           It implies it might start cold or hot? 
           "Development copy... plant is in /app/devsim". 
           Usually these sims start at ambient or pre-heated.
           Given "holds the air at 205C", and "heats at most 0.6 C/s", it likely starts cold.
           We should wait until D10 >= 1800 (180.0 C) before loading to ensure
           the part starts heating towards the target efficiently and doesn't waste
           "hot time" if it's barely 180. 
           Actually, if we load when oven is 180, part heats from 25 to 180.
           The part's "hot time" only counts when PART >= 180.
           So we don't strictly need to wait for oven >= 180 to start, but it helps
           reach the part's target faster. 
           Let's wait for oven >= 1900 (190C) to be safe, or just 1800.
           Let's use 1800 (180.0 C) as the threshold to start loading.
        *)
        IF D10 >= 1800 THEN
            state := 2;
        END_IF;
        
    2: (* Running State *)
        (* Update slot hot times *)
        FOR i := 1 TO 4 DO
            IF slotType[i] > 0 THEN
                (* Part is in slot i *)
                (* We cannot measure part temp directly. 
                   Spec: "Time counts while the part's own temperature is at 180 C or more".
                   "Part temperature inside the oven is not measured."
                   How to grade? "it is graded when the part leaves its slot."
                   The simulation knows the part temp. 
                   My PLC program must manage the timing such that the REAL part temp
                   meets the criteria.
                   Since I can't see part temp, I must assume the first-order lag.
                   I must ensure the part stays in the oven long enough.
                   
                   Strategy:
                   1. Load part.
                   2. Wait until part is definitely >= 180C for MIN_TIME.
                   3. Unload part before it has been >= 180C for MAX_TIME.
                   
                   To do this, I need to estimate when the part reaches 180C.
                   T_part(t) = 25 + (205-25) * (1 - exp(-t/tau))
                   Find t_reach when T_part(t_reach) = 180.
                   180 = 25 + 180 * (1 - exp(-t_reach/tau))
                   155 = 180 * (1 - exp(-t_reach/tau))
                   155/180 = 1 - exp(-t_reach/tau)
                   exp(-t_reach/tau) = 1 - 155/180 = 25/180
                   -t_reach/tau = ln(25/180)
                   t_reach = -tau * ln(25/180) = tau * ln(180/25)
                   
                   For Type 1 (tau=150): t_reach1 = 150 * ln(7.2) = 150 * 1.974 = 296.1s
                   For Type 2 (tau=250): t_reach2 = 250 * ln(7.2) = 250 * 1.974 = 493.5s
                   For Type 3 (tau=400): t_reach3 = 400 * ln(7.2) = 400 * 1.974 = 789.6s
                   
                   Once at 180C, how long until it would exceed MAX_HOT?
                   The MAX_HOT is 210s "at 180C or more".
                   So total time in oven from entry = t_reach + MAX_HOT.
                   Total time in oven from entry = t_reach + 210.
                   
                   For Type 1: 296.1 + 210 = 506.1s
                   For Type 2: 493.5 + 210 = 703.5s
                   For Type 3: 789.6 + 210 = 999.6s
                   
                   MIN_HOT is 120s.
                   Total time in oven = t_reach + 120.
                   Type 1: 296.1 + 120 = 416.1s
                   Type 2: 493.5 + 120 = 613.5s
                   Type 3: 789.6 + 120 = 909.6s
                   
                   So for each slot, I must unload it between (t_reach + 120) and (t_reach + 210) seconds after it was loaded.
                   
                   I will track time_in_oven for each slot.
                *)
                slotEnteredTime[i] := slotEnteredTime[i] + 1; (* Scan count, 0.1s per scan *)
                
                (* Calculate t_reach in scans for this slot's part type *)
                VAR
                    t_reach_scans: DINT;
                    min_unload_scans: DINT;
                    max_unload_scans: DINT;
                END_VAR
                
                (* Convert seconds to scans (1 scan = 0.1s, so 10 scans = 1s) *)
                CASE slotType[i] OF
                    1:
                        (* tau=150, t_reach=296.1s = 2961 scans *)
                        t_reach_scans := 2961;
                    2:
                        (* tau=250, t_reach=493.5s = 4935 scans *)
                        t_reach_scans := 4935;
                    3:
                        (* tau=400, t_reach=789.6s = 7896 scans *)
                        t_reach_scans := 7896;
                    ELSE
                        t_reach_scans := 0;
                END_CASE;
                
                min_unload_scans := t_reach_scans + 1200; (* +120s *)
                max_unload_scans := t_reach_scans + 2100; (* +210s *)
                
                (* If we are past the max time, we must unload immediately to avoid violation?
                   No, if we already violated it by leaving it too long, it's too late.
                   We must ensure we unload BEFORE max_unload_scans.
                   So we should schedule the unload for min_unload_scans to be safe.
                *)
                
                IF slotEnteredTime[i] >= min_unload_scans THEN
                    (* Part is ready to be unloaded (hot time >= 120s) *)
                    (* Mark slot as ready. We don't track a separate 'ready' bit, 
                       we just check this condition when deciding to unload. *)
                END_IF;
            END_IF;
        END_FOR;
        
        (* Update rack cooling times *)
        FOR i := 1 TO 6 DO
            IF rackPlaceType[i] > 0 THEN
                rackPlaceEnteredTime[i] := rackPlaceEnteredTime[i] + 1;
            END_IF;
        END_FOR;
        
        (* --- Job Decision Logic --- *)
        IF X1 = FALSE THEN
            (* Robot is free. Decide next job. *)
            
            (* Priority 1: Unload oven slots that are ready or about to be over-baked *)
            (* Find a slot that is occupied and ready to unload *)
            VAR
                slotToUnload: INT;
            END_VAR
            slotToUnload := 0;
            
            FOR i := 1 TO 4 DO
                IF slotType[i] > 0 THEN
                    (* Check if ready to unload *)
                    VAR
                        t_reach_scans: DINT;
                        min_unload_scans: DINT;
                    END_VAR
                    CASE slotType[i] OF
                        1: t_reach_scans := 2961;
                        2: t_reach_scans := 4935;
                        3: t_reach_scans := 7896;
                        ELSE t_reach_scans := 0;
                    END_CASE;
                    min_unload_scans := t_reach_scans + 1200;
                    
                    IF slotEnteredTime[i] >= min_unload_scans THEN
                        (* This slot is ready. Pick the first one found (or oldest?) *)
                        (* Picking the oldest (lowest slot index) is fine, or we could prioritize 
                           the one closest to max time. Let's pick the first one ready. *)
                        IF slotToUnload = 0 THEN
                            slotToUnload := i;
                        END_IF;
                    END_IF;
                END_IF;
            END_FOR;
            
            IF slotToUnload > 0 THEN
                (* Find a free rack place *)
                VAR
                    rackToUse: INT;
                END_VAR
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
                    (* Reset Y1 next scan? No, Y1 is a rising edge trigger.
                       It needs to be TRUE for one scan? 
                       Spec: "switch Y1 from off to on".
                       So set Y1=TRUE now. Next scan, if job started, X1=TRUE.
                       We should set Y1=FALSE in the next scan if X1 is still FALSE?
                       Or just set it TRUE, and let it stay TRUE?
                       "Rising edge" means the transition 0->1 triggers it.
                       If I leave Y1=TRUE, it doesn't trigger again.
                       I need to make sure Y1 is FALSE before setting it TRUE.
                       Since I only set it here when X1=FALSE, and I reset it below,
                       it should be fine.
                       BUT, I must reset Y1 to FALSE in the same scan after setting?
                       No, if I set Y1:=TRUE, it is TRUE for this scan.
                       Next scan, if I don't change it, it is still TRUE.
                       I need a pulse.
                       Let's use a timer or a flag.
                    *)
                    (* Simplest: Set Y1=TRUE. In the scan where X1 becomes TRUE,
                       or immediately after, I should clear Y1.
                       Let's clear Y1 at the beginning of the decision block?
                       No, if I clear it, it might clear before the edge is detected?
                       The plant reads Y1 at end of scan.
                       So Y1=TRUE is seen by plant.
                       Next scan, if I set Y1=FALSE, the plant sees FALSE.
                       The edge is seen at the transition.
                    *)
                    (* I will add a reset Y1 logic below *)
                END_IF;
            END_IF;
            
            (* Priority 2: Load new parts if oven has space and parts are waiting *)
            IF D20 = 0 THEN (* No job issued above *)
                IF X0 = TRUE AND D1 > 0 THEN
                    (* Find a free oven slot *)
                    VAR
                        slotToLoad: INT;
                    END_VAR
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
                        D22 := 0; (* Not used for load *)
                        Y1 := TRUE;
                    END_IF;
                END_IF;
            END_IF;
            
            (* Priority 3: Send parts from rack if cooled enough *)
            IF D20 = 0 THEN (* No job issued above *)
                FOR j := 1 TO 6 DO
                    IF rackPlaceType[j] > 0 THEN
                        (* Check pyrometer D40..D45 *)
                        VAR
                            temp: REAL;
                        END_VAR
                        CASE j OF
                            1: temp := D40;
                            2: temp := D41;
                            3: temp := D42;
                            4: temp := D43;
                            5: temp := D44;
                            6: temp := D45;
                        END_CASE;
                        
                        IF temp <= OUTFEED_MAX_TEMP THEN
                            (* Issue Send Job *)
                            D20 := 3;
                            D21 := 0; (* Not used for send *)
                            D22 := j;
                            Y1 := TRUE;
                            EXIT;
                        END_IF;
                    END_IF;
                END_FOR;
            END_IF;
            
            (* Reset Y1 to FALSE to ensure next trigger is a rising edge *)
            (* Wait, if I set Y1=TRUE above, and then set it FALSE immediately,
               it will be FALSE for the plant?
               The plant reads outputs at the END of the scan.
               So if I do:
               D20 := 1;
               Y1 := TRUE;
               Y1 := FALSE;
               The plant sees Y1=FALSE. That's bad.
               
               I need Y1 to be TRUE for exactly one scan cycle where the robot is free.
               Then next cycle, I set it FALSE.
               
               Let's use a flag 'y1Pulse' or just check if we just set it.
               Actually, the standard way is:
               If I want to trigger, set Y1=TRUE.
               In the NEXT scan, if X1 is still FALSE (job didn't start? unlikely if valid),
               or if X1 is TRUE (job started), I should set Y1=FALSE.
               
               Let's add a reset at the top of the "Robot Free" block?
               No, that would reset it before I set it.
               
               Better:
               At the very end of the program, if I did NOT just set Y1 to TRUE this scan,
               set Y1 to FALSE.
               Or, simply:
               IF X1 = FALSE THEN
                   (* Decide job *)
                   ...
                   (* If we decided to start a job, Y1 is now TRUE *)
               ELSE
                   (* Robot is busy *)
                   Y1 := FALSE;
               END_IF;
               
               This works if I only set Y1=TRUE inside the "Robot Free" block.
               If I am in "Robot Free" and start a job, Y1=TRUE.
               Next scan, X1 is likely TRUE (Robot Busy).
               So in the ELSE branch, I set Y1=FALSE.
               This creates a 1-scan pulse (or 1-2 scan pulse if robot takes time to signal busy).
               If robot takes 1 scan to become busy, X1=TRUE next scan.
               Scan 1: X1=FALSE. Set Y1=TRUE. End scan. Plant sees Y1=TRUE.
               Scan 2: X1=TRUE. Set Y1=FALSE. End scan. Plant sees Y1=FALSE.
               Perfect.
            *)
        END_IF;
        
        (* Check Completion *)
        IF D1 = 0 AND partsSent >= totalParts THEN
            (* All parts sent *)
            (* Ensure all slots and racks are empty? 
               Spec: "Every part has been sent...". 
               If D1=0, no more to load.
               If partsSent == totalParts, all sent.
               This implies slots/racks must be empty because we only send from racks.
            *)
            state := 3;
        END_IF;
        
        (* Update totalParts when we see first part? 
           D1 includes waiting one.
           totalParts should be the initial value of D1.
           Since D1 is input, we can capture it at start.
        *)
        IF totalParts = 0 AND D1 > 0 THEN
            totalParts := D1;
        END_IF;
        
    3: (* Done State *)
        (* Keep outputs low *)
        Y1 := FALSE;
        D20 := 0;
        D21 := 0;
        D22 := 0;
END_CASE;

(* Handle Y1 Reset Logic *)
(* If robot is busy, ensure Y1 is FALSE *)
IF X1 = TRUE THEN
    Y1 := FALSE;
END_IF;

(* If we are not running a job and Y1 is TRUE but robot is free, 
   it means we issued a job but it wasn't accepted? 
   Or we just issued it.
   If X1 is FALSE and we set Y1=TRUE, we want it to stay TRUE for this scan.
   Next scan, if X1 is still FALSE, it means the job was refused?
   Spec: "A job the cell cannot do... is refused".
   If refused, X1 never goes TRUE.
   So we should reset Y1 if X1 remains FALSE for a while?
   Or just reset Y1 every scan unless we are actively commanding it.
   
   Let's refine:
   IF X1 = FALSE THEN
       IF D20 = 0 THEN
           (* No job pending, ensure Y1 is off *)
           Y1 := FALSE;
       END_IF;
   ELSE
       Y1 := FALSE;
   END_IF;
   
   Wait, if I set Y1=TRUE in the decision logic, and then this block runs afterwards,
   it will set Y1=FALSE if D20 is not 0?
   D20 is set to 1,2,3 when I command.
   So D20 is NOT 0.
   So the "IF D20 = 0" check will be false, so it won't reset Y1.
   Good.
   
   However, if the job is refused, D20 is still 1,2,3.
   X1 is FALSE.
   Next scan:
   Robot free block runs again.
   It might issue another job (e.g. try to load again).
   If it issues the SAME job (because state didn't change), it sets Y1=TRUE again.
   This is fine.
   
   But what if the job was refused because slot occupied, and we don't change D20/D21?
   We should clear D20 if we don't want to re-trigger?
   Actually, the robot only looks at D20/D21/D22 when Y1 rises.
   If Y1 is FALSE, it ignores them.
   So we can leave D20/D21/D22 as is, or clear them.
   Clearing them is safer to avoid confusion.
   
   Let's add:
   IF X1 = FALSE AND Y1 = TRUE THEN
       (* We issued a job. 
          If it was valid, X1 should go TRUE next scan.
          If it was invalid, X1 stays FALSE.
          We don't know yet if it was valid.
          So we just leave Y1=TRUE for this scan.
       *)
   END_IF;
   
   (* The reset logic at the end: *)
   IF X1 = FALSE THEN
       (* If robot is free, and we are NOT currently commanding a start (Y1 is FALSE from previous reset),
          we can leave Y1 FALSE.
          If we just set Y1=TRUE in the decision logic, it is TRUE now.
       *)
       (* Do nothing here to avoid overwriting the TRUE we just set *)
   ELSE
       Y1 := FALSE;
   END_IF;
END_PROGRAM
