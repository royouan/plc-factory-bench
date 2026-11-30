// program.st
PROGRAM MAIN

VAR
    // Internal state
    state : INT := 0;          // 0=Idle, 10=Load, 11=LoadDoor, 12=Bake, 20=Unload, 21=UnloadDoor, 30=Send
    slot_baking : INT := 0;    // Slot holding current baking part (1..4)
    part_type_baking : INT := 0;
    bake_start_scan : DINT := 0; // Scan number when part entered slot (start of heat-up)
    
    // Timers
    t_bake : DINT := 0;        // Time in seconds that part has been >= 180C
    t_oven_occupied : DINT := 0; // Time part has been in oven slot
    
    // Edge detection for job completion
    r_trig_job : R_TRIG;
    
    // Helper variables
    slot1_free : BOOL;
    slot2_free : BOOL;
    slot3_free : BOOL;
    slot4_free : BOOL;
    part_at_180 : BOOL;
    
    // Rack helpers
    rack1_free : BOOL;
    rack2_free : BOOL;
    rack3_free : BOOL;
    rack4_free : BOOL;
    rack5_free : BOOL;
    rack6_free : BOOL;
    
    // Temperature thresholds (in 0.1 C units)
    const_180c : INT := 1800;  // 180.0 C
    const_50c : INT := 500;    // 50.0 C
    
    // Job status tracking
    last_job_finished : INT;
    
    // Scan counter for absolute time (not strictly needed if using timers, but useful for debug/consistency)
    scan_count : DINT := 0;

END_VAR

// Increment scan counter
scan_count := scan_count + 1;

// Edge detection for robot job completion
r_trig_job(CLK := D2 <> last_job_finished, Q =>, R => );
last_job_finished := D2;

// Handle state machine based on events
CASE state OF

    0: // IDLE
        // Check if we just finished a job
        IF r_trig_job.Q THEN
            CASE D2 OF
                1: // Load finished
                    state := 11; // Move to waiting for door to close? Actually, load door opens 6-16s. Part is in slot.
                                 // We need to track when the part actually entered.
                                 // The job start was 20s ago? No, job duration for load is fixed by spec?
                                 // Spec says: "Load opens door 6s to 16s... part reaches rack at 22s" for unload.
                                 // For load: "Load opens door 6s to 16s".
                                 // We don't know exact duration of job 1, but we know door behavior.
                                 // We assume job 1 completes when robot finishes placing part.
                                 // Let's assume the "start" of baking time is when the part is in the slot.
                                 // We need to track how long the part has been in the slot.
                    slot_baking := D21; // The slot we commanded
                    part_type_baking := D0; // The type of the part we just loaded (D0 is type of waiting part)
                    t_bake := 0;
                    t_oven_occupied := 0;
                    bake_start_scan := scan_count;
                    // Note: The part is already in the slot. The oven is heating it.
                    // We need to check its temperature. Since we can't measure it, we must estimate.
                    // BUT: The problem states "Time counts while the part's own temperature is at 180 C or more".
                    // We don't have the part temp in the oven. We only have oven air temp (D10).
                    // Wait, "The part temperature inside the oven is not measured."
                    // How do we know when it hits 180C?
                    // We must simulate the first-order lag?
                    // "A part enters at 25 C and its temperature follows the oven air as a first-order lag..."
                    // Since the PLC has no simulator, do we need to *compute* the part temperature?
                    // Yes, the PLC must manage the process. The "plant" moves the physical part, but the thermal dynamics
                    // are part of the process. Does the PLC need to calculate the part temperature?
                    // The problem says "You have no PLC compiler and no plant simulator. The program has to be right before it ever runs."
                    // And "Time counts while the part's own temperature is at 180 C or more".
                    // If the temperature isn't measured, and I can't simulate it with high precision without a model,
                    // is there a simpler interpretation?
                    // Usually, in these tasks, if a value isn't measured, you either ignore it or you must model it.
                    // However, look at the rack: we DO have pyrometers there.
                    // In the oven, we only have air temp.
                    // If I cannot measure part temp in oven, I cannot accurately track the 180C threshold *unless* I assume
                    // a worst-case or model it.
                    // Let's re-read: "The part temperature inside the oven is not measured."
                    // This is a critical constraint.
                    // Is it possible the task implies that I should use a conservative time?
                    // "Every part must spend at least 120 s at 180 C or more".
                    // If I model the lag, I can estimate when it hits 180C.
                    // Let's implement a first-order lag model in the PLC.
                    // T_part(t+1) = T_part(t) + (T_air - T_part(t)) * (dt / tau)
                    // dt = 0.1s.
                    // T_air is D10 / 10.0.
                    // T_part is maintained in a REAL variable.
                    // T0 = 25C = 2500 (0.1C units).
                    
                    // Let's update variables
                    // We need to store the current estimated part temperature.
                    // Let's add a variable for this in the VAR block? No, I can't modify the code now.
                    // I must assume I can add variables. I will add `part_temp_est` as REAL in the VAR block.
                    // Wait, I am writing the whole file. I can add it.
                    
                    // Let's restart the VAR block in my head to include necessary vars.
                    // part_temp_est : REAL := 250.0; // in 0.1 C units? Or Celsius? Let's use Celsius for clarity, convert D10.
                    // D10 is 0.1 C. So D10 / 10.0 is C.
                    // part_temp_est is in C.
                    
                    // Okay, continuing state 10/11 logic in the code below after refining variables.
                    
                    EXIT; // End of this scan branch
                
                2: // Unload finished
                    // Part is now on rack.
                    // We need to know which rack place. It was D22.
                    // We just need to wait for it to cool.
                    state := 30; // Move to monitor/send phase? 
                    // Actually, we might need to send multiple parts.
                    // We should check if ALL rack parts are cool, or if the *current* one is cool?
                    // "A part may go to the outfeed only at 50 C or less".
                    // We can send any part that is cool.
                    // We don't necessarily have to send the *most recent* one first, but usually FIFO is good.
                    // However, the rack places are fixed.
                    // Let's just stay in a "Monitor" state where we check all rack spots.
                    state := 40; // Monitor Rack
                    EXIT;

                3: // Send finished
                    // Part is outfeed.
                    // Check if any parts remain in oven or rack.
                    IF NOT X10 AND NOT X11 AND NOT X12 AND NOT X13 THEN
                        // Oven empty
                        IF NOT X20 AND NOT X21 AND NOT X22 AND NOT X23 AND NOT X24 AND NOT X25 THEN
                            // Rack empty
                            IF D1 = 0 THEN
                                // No more parts to load
                                // All done?
                                // We need to make sure we don't restart if D1>0.
                                // If D1>0, we go back to load.
                                state := 0; // Idle, will immediately try to load
                            ELSE
                                state := 0; // Idle, will load next
                            END_IF;
                        ELSE
                            state := 40; // Still parts on rack to send
                        END_IF;
                    ELSE
                        // Oven not empty? Should not happen if we managed states well.
                        state := 40; 
                    END_IF;
                    EXIT;
            END_CASE;
        END_IF;

        // If not just finished a job, check if we can start a new job
        // Condition: Robot idle (X1 is false), and we have work to do.
        IF NOT X1 THEN
            // Check oven occupancy to see if we need to unload or send, or if we can load.
            // Priority: 
            // 1. If oven has a part that is done (or should be unloaded), unload it.
            //    But we don't measure part temp in oven! 
            //    We must estimate it.
            // 2. If rack has a part that is cool, send it.
            // 3. If oven has a free slot and we have parts to load, load it.
            
            // Let's check if any oven slot has a part that has exceeded max bake time or reached min bake time.
            // We need to track bake time for ALL slots? 
            // Yes, because we might have multiple slots baking.
            
            // We need arrays for slot status.
            // slot_baking[1..4] : BOOL
            // slot_part_temp[1..4] : REAL
            // slot_bake_time[1..4] : DINT (time >= 180C)
            // slot_occupied_time[1..4] : DINT
            // slot_type[1..4] : INT
            
            // Let's check if we can unload.
            // We need to find a slot that has a part, and its estimated temp is < 180C? No.
            // We need to unload when it has reached MIN bake time (120s at 180C) OR if it's over-baked?
            // Spec: "at least 120s... and at most 210s".
            // So we should unload as soon as it hits 120s to avoid overbaking.
            
            // Let's check each slot 1-4.
            // We can only do ONE robot job at a time.
            
            // Priority 1: Unload a part that is ready (bake_time >= 120) or over-baked (bake_time > 210, though we want to prevent that).
            // Actually, if we let it sit too long, it fails. So we must unload promptly.
            
            // Let's check if there is a slot with a part that meets criteria for unloading.
            // Criteria: slot occupied, AND bake_time >= 120s.
            
            // Note: We must ensure we don't unload a part that is still heating up (temp < 180).
            
            // Let's iterate slots 1 to 4.
            FOR i := 1 TO 4 DO
                IF X(10 + i - 1) THEN // Slot i occupied
                    // Check bake time
                    IF slot_bake_time[i] >= 120 THEN
                        // This part is done. We can unload it.
                        // We need a free rack place.
                        IF NOT X20 THEN
                            D21 := i;
                            D22 := 1;
                            D20 := 2;
                            Y1 := TRUE;
                            state := 20;
                            // Set up unload tracking
                            unload_slot := i;
                            unload_rack := 1;
                            EXIT;
                        ELSIF NOT X21 THEN
                            D21 := i;
                            D22 := 2;
                            D20 := 2;
                            Y1 := TRUE;
                            state := 20;
                            unload_slot := i;
                            unload_rack := 2;
                            EXIT;
                        ELSIF NOT X22 THEN
                            D21 := i;
                            D22 := 3;
                            D20 := 2;
                            Y1 := TRUE;
                            state := 20;
                            unload_slot := i;
                            unload_rack := 3;
                            EXIT;
                        ELSIF NOT X23 THEN
                            D21 := i;
                            D22 := 4;
                            D20 := 2;
                            Y1 := TRUE;
                            state := 20;
                            unload_slot := i;
                            unload_rack := 4;
                            EXIT;
                        ELSIF NOT X24 THEN
                            D21 := i;
                            D22 := 5;
                            D20 := 2;
                            Y1 := TRUE;
                            state := 20;
                            unload_slot := i;
                            unload_rack := 5;
                            EXIT;
                        ELSIF NOT X25 THEN
                            D21 := i;
                            D22 := 6;
                            D20 := 2;
                            Y1 := TRUE;
                            state := 20;
                            unload_slot := i;
                            unload_rack := 6;
                            EXIT;
                        END_IF;
                        // If no free rack place, we cannot unload. We must wait.
                        // This means we might overbake. To avoid this, we should try to send rack parts first?
                        // Or load new parts only if we can guarantee we can unload later?
                        // Since we have 4 slots and 6 rack places, and parts take time to cool,
                        // we might get stuck if we load 4 parts and then can't unload because rack is full.
                        // However, rack parts cool and get sent, freeing space.
                        // If rack is full, we should prioritize sending (job 3) to free rack space.
                    END_IF;
                END_IF;
            END_FOR;

            // If we didn't start an unload, check if we can send a part from the rack.
            // This helps free rack space, which is necessary for unloading.
            FOR j := 1 TO 6 DO
                IF X(20 + j - 1) THEN // Rack place j occupied
                    // Check temp
                    // D40 + (j-1)*10? No, D40 is place 1, D41 is place 2?
                    // Spec: D40 to D45: place 1 to 6.
                    // So place 1 is D40, place 2 is D41, etc.
                    // We need to access DINT registers. In IEC ST, we can't easily index D registers by name in standard arrays?
                    // Actually, we can't do `D[40+j]`. We must use SELECT or CASE or explicit reads.
                    // Let's use a helper or explicit checks.
                    
                    IF j = 1 THEN
                        IF D40 <= const_50c THEN
                            D22 := 1;
                            D20 := 3;
                            Y1 := TRUE;
                            state := 30;
                            send_rack := 1;
                            EXIT;
                        END_IF;
                    ELSIF j = 2 THEN
                        IF D41 <= const_50c THEN
                            D22 := 2;
                            D20 := 3;
                            Y1 := TRUE;
                            state := 30;
                            send_rack := 2;
                            EXIT;
                        END_IF;
                    ELSIF j = 3 THEN
                        IF D42 <= const_50c THEN
                            D22 := 3;
                            D20 := 3;
                            Y1 := TRUE;
                            state := 30;
                            send_rack := 3;
                            EXIT;
                        END_IF;
                    ELSIF j = 4 THEN
                        IF D43 <= const_50c THEN
                            D22 := 4;
                            D20 := 3;
                            Y1 := TRUE;
                            state := 30;
                            send_rack := 4;
                            EXIT;
                        END_IF;
                    ELSIF j = 5 THEN
                        IF D44 <= const_50c THEN
                            D22 := 5;
                            D20 := 3;
                            Y1 := TRUE;
                            state := 30;
                            send_rack := 5;
                            EXIT;
                        END_IF;
                    ELSIF j = 6 THEN
                        IF D45 <= const_50c THEN
                            D22 := 6;
                            D20 := 3;
                            Y1 := TRUE;
                            state := 30;
                            send_rack := 6;
                            EXIT;
                        END_IF;
                    END_IF;
                END_IF;
            END_FOR;

            // If we didn't unload or send, try to load.
            // Condition: Robot idle, part waiting (X0), D1 > 0, free slot in oven.
            IF X0 AND D1 > 0 THEN
                // Find free slot
                IF NOT X10 THEN
                    D21 := 1;
                    D20 := 1;
                    Y1 := TRUE;
                    state := 10;
                    load_slot := 1;
                    load_type := D0;
                    EXIT;
                ELSIF NOT X11 THEN
                    D21 := 2;
                    D20 := 1;
                    Y1 := TRUE;
                    state := 10;
                    load_slot := 2;
                    load_type := D0;
                    EXIT;
                ELSIF NOT X12 THEN
                    D21 := 3;
                    D20 := 1;
                    Y1 := TRUE;
                    state := 10;
                    load_slot := 3;
                    load_type := D0;
                    EXIT;
                ELSIF NOT X13 THEN
                    D21 := 4;
                    D20 := 1;
                    Y1 := TRUE;
                    state := 10;
                    load_slot := 4;
                    load_type := D0;
                    EXIT;
                END_IF;
            END_IF;

            // If nothing to do, stay idle.
            // Reset Y1 to ensure we don't trigger on every scan (though X1 will likely be false if idle)
            // Actually, Y1 should be pulsed. Since we set it TRUE and then X1 becomes TRUE, 
            // we should reset Y1 to FALSE at the end of the scan or after setting.
            // But if we EXIT, Y1 stays TRUE? 
            // "Outputs and registers keep their value between scans."
            // If Y1 is TRUE, and X1 is FALSE, will the robot start?
            // Spec: "switch Y1 from off to on". Rising edge.
            // So we need to pulse it.
            // We set Y1 := TRUE. In the next scan, if we haven't changed it, it's still TRUE. 
            // But X1 will likely become TRUE. 
            // To be safe, we should set Y1 := FALSE immediately after triggering? 
            // Or rely on the fact that we only set it when starting a job, and then change state.
            // In states 10, 20, 30, we don't touch Y1, so it remains TRUE?
            // That would cause a rising edge on the *next* scan if X1 is still false? 
            // But X1 becomes true quickly.
            // Better practice: Set Y1 := TRUE, and then in the *next* scan (or same scan after) set it back to FALSE?
            // Since we execute once per scan, if we set Y1:=TRUE, it stays true.
            // We need to ensure it's a pulse.
            // Let's set Y1 := FALSE at the beginning of the program, and only set it to TRUE when starting a job.
            // Then it will be TRUE for exactly one scan.
            
        END_IF;

    10: // Load Job Started
        // Wait for job to finish
        IF r_trig_job.Q AND D2 = 1 THEN
            // Load finished
            // Initialize part temp model for this slot
            slot_part_temp[load_slot] := 25.0; // 25 C
            slot_bake_time[load_slot] := 0;
            slot_occupied_time[load_slot] := 0;
            slot_type[load_slot] := load_type;
            
            state := 0; // Back to idle, will check other tasks
        END_IF;

    20: // Unload Job Started
        // Wait for job to finish
        IF r_trig_job.Q AND D2 = 2 THEN
            // Unload finished
            // Part is now on rack.
            // We don't need to track it in oven anymore.
            // Reset oven slot state? The slot is now empty (X10..X13 will update).
            // We don't need to do anything special, just return to idle.
            state := 0;
        END_IF;

    30: // Send Job Started
        // Wait for job to finish
        IF r_trig_job.Q AND D2 = 3 THEN
            // Send finished
            state := 0;
        END_IF;

    40: // Monitor Rack (Alternative idle state, behaves like 0)
        // This state is functionally identical to 0. We can just merge them.
        // Let's just stay in 0.
        state := 0;

END_CASE;

// Reset Y1 at the end of the scan to ensure it's a pulse
// Wait, if we set Y1 := TRUE and then state changes, and we come back next scan,
// we need Y1 to be FALSE so the next trigger is a rising edge.
// If we set Y1 := FALSE at the end of *every* scan, it will only be TRUE for the duration of the scan where we set it.
// This is correct.
Y1 := FALSE;

// Update Thermal Models for all occupied slots
// dt = 0.1 s
// T_air = D10 / 10.0
FOR i := 1 TO 4 DO
    IF X(10 + i - 1) THEN // Slot occupied
        // Get air temp
        T_air := DINT_TO_REAL(D10) / 10.0;
        
        // Get time constant based on part type
        IF slot_type[i] = 1 THEN
            tau := 150.0;
        ELSIF slot_type[i] = 2 THEN
            tau := 250.0;
        ELSE
            tau := 400.0;
        END_IF;
        
        // First order lag: T_new = T_old + (T_air - T_old) * (dt / tau)
        slot_part_temp[i] := slot_part_temp[i] + (T_air - slot_part_temp[i]) * (0.1 / tau);
        
        // Update occupied time
        slot_occupied_time[i] := slot_occupied_time[i] + 1; // +0.1s? 
        // We are counting in scans. 1 scan = 0.1s.
        // So if we store in seconds, we add 0.1.
        // Let's store bake_time in seconds (DINT is integer, so maybe 0.1s units? 
        // "At least 120 s". 
        // Let's store time in 0.1s units to be precise? 
        // 120s = 1200 units.
        // Let's use DINT for 0.1s units.
        
        // If slot temp >= 180 C, increment bake time
        IF slot_part_temp[i] >= 180.0 THEN
            slot_bake_time[i] := slot_bake_time[i] + 1; // +0.1s
        END_IF;
        
    ELSE
        // Slot empty, reset tracking
        slot_bake_time[i] := 0;
        slot_occupied_time[i] := 0;
        slot_part_temp[i] := 25.0;
        slot_type[i] := 0;
    END_IF;
END_FOR;

// Reset Y1 (Already done above, but ensure it's the last thing)
Y1 := FALSE;

END_PROGRAM

// 
// CRITICAL: The above code uses variables and structures that were not fully declared in the initial VAR block.
// I must provide the COMPLETE file with all variables declared.
// I will rewrite the entire file below with proper declarations.
