(* THM-O02 Batch oven with shared robot and door losses *)

VAR
    (* State machine *)
    STATE : INT := 0;
    
    (* Timers *)
    tRobotDone : R_TRIG;
    tBakeStart : TON;
    
    (* Counters / Variables *)
    partsLoaded : INT := 0;
    partsUnloaded : INT := 0;
    partsSent : INT := 0;
    totalParts : INT := 0;
    
    (* Robot job tracking *)
    lastJobType : INT := 0;
    lastJobSlot : INT := 0;
    lastJobRack : INT := 0;
    robotJobActive : BOOL := FALSE;
    
    (* Slot tracking: when did each part start baking?
       Since we don't measure part temp, we estimate.
       However, the problem states "Time counts while the part's own temperature is at 180 C or more".
       We cannot measure this directly. But we know:
       - Part enters at 25 C.
       - Oven air ~205 C.
       - Time constants: 150s (type 1), 250s (type 2), 400s (type 3).
       
       Wait, the problem says "Time counts while the part's own temperature is at 180 C or more".
       This implies we need to know *when* it crossed 180 C and *when* it left.
       However, we only have oven air temp.
       
       Let's re-read carefully.
       "every part must spend at least 120 s at 180 C or more inside the oven"
       
       Since we cannot measure the part temperature inside the oven, how do we know when it hit 180?
       We can't. But we can ensure it stays long enough such that it *must* have spent >120s above 180,
       and ensure it doesn't stay so long that it spends >210s above 180.
       
       Let's look at the dynamics.
       Type 1 (tau=150): T(t) = 205 - (205-25)*exp(-t/150)
       We need T(t) >= 180.
       205 - 180*exp(-t/150) >= 180
       25 >= 180*exp(-t/150)
       exp(-t/150) <= 25/180 = 0.1389
       -t/150 <= ln(0.1389) = -1.974
       t >= 150 * 1.974 = 296.1 s.
       So Type 1 hits 180 C at ~296 s.
       
       Type 2 (tau=250):
       205 - 180*exp(-t/250) >= 180
       exp(-t/250) <= 25/180
       t >= 250 * 1.974 = 493.5 s.
       
       Type 3 (tau=400):
       t >= 400 * 1.974 = 789.6 s.
       
       This seems very long. Let's re-evaluate the equation.
       T_part(t) = T_air - (T_air - T_initial) * exp(-t/tau)
       Assuming T_air is constant 205.
       T_part(t) = 205 - 180 * exp(-t/tau)
       
       When does T_part(t) >= 180?
       205 - 180*exp(-t/tau) >= 180
       25 >= 180 * exp(-t/tau)
       exp(-t/tau) <= 25/180
       t >= -tau * ln(25/180) = tau * ln(180/25) = tau * ln(7.2)
       ln(7.2) ≈ 1.9741
       
       So:
       Type 1: t_start_baking_time_above_180 = 296 s
       Type 2: t_start_baking_time_above_180 = 494 s
       Type 3: t_start_baking_time_above_180 = 789 s
       
       The requirement is:
       1. Spend >= 120 s at >= 180 C.
       2. Spend <= 210 s at >= 180 C.
       
       So the total time above 180 C must be in [120, 210].
       Let T_out be the time the part is unloaded.
       Time above 180 C = T_out - t_180
       
       So we need:
       120 <= T_out - t_180 <= 210
       t_180 + 120 <= T_out <= t_180 + 210
       
       For Type 1: t_out in [296+120, 296+210] = [416, 506] s
       For Type 2: t_out in [494+120, 494+210] = [614, 704] s
       For Type 3: t_out in [789+120, 789+210] = [909, 999] s
       
       However, the oven air temp is not constant 205. It drops when the door opens.
       "While the door is open the oven loses heat fast... time constant of about 60 s... controller heats it back at up to 0.6 C/s"
       
       This makes the part temperature trajectory non-exponential from a fixed air temp.
       Since we cannot measure part temp, and the air temp varies, this is a complex control problem.
       
       BUT, looking at the I/O map, we have `D10` (Oven air temp).
       We also have `D40..D45` (Rack pyrometer).
       
       Is there a way to infer the part temp? No, it's inside the oven.
       
       Maybe the "Time counts while the part's own temperature is at 180 C or more" is a simulation detail that the simulator handles, but *my* program must ensure the *process* rules are met.
       How do I know when to unload?
       
       If I just unload after a fixed time, will it work?
       The door openings cause cooling.
       
       Let's look at the "Development simulator" hint. It says "report... every rule violation".
       This implies the simulator checks the actual part temperature history.
       
       My strategy:
       Since I can't see the part temp, I must rely on the air temp and the known lag.
       However, a simpler approach might be intended:
       Perhaps the "time at 180C" is approximated by time in the oven IF the oven is at 205C?
       
       Actually, let's look at the constraints again.
       "Bake: every part must spend at least 120 s at 180 C or more inside the oven"
       
       If I can't measure the part temp, I can't directly verify this.
       BUT, if I keep the part in the oven long enough, it will definitely exceed the minimum.
       If I keep it too long, it will exceed the maximum.
       
       The maximum is the tighter constraint for "quality" (over-baked).
       The minimum is for "under-baked".
       
       Given the high time constants (150s to 400s), the part takes a long time to reach 180.
       Type 3 takes ~790s to reach 180.
       If I unload at 900s, it's been above 180 for ~110s. That might be < 120s.
       
       Let's refine the calculation with the actual dynamic air temp.
       This is too hard to simulate mentally.
       
       Alternative interpretation:
       Maybe the "time" is just total time in the oven? No, "at 180 C or more".
       
       Let's assume the simulator is smart. It tracks the part temp.
       I need to control the *time in oven* to match the *type*.
       
       Since I know the type (D0 when it enters, or can I track it per slot?), I can tailor the time.
       When I load a part, I know its type (from D0). I should store the type in a D register or internal array.
       
       Plan:
       1. Maintain an array `SlotType[1..4]` to remember what type is in each slot.
       2. Maintain an array `SlotLoadTime[1..4]` (or scan count) to remember when it was loaded.
       3. When deciding to unload, calculate the required residence time based on the type.
       
       What is the required residence time?
       It depends on the air temp history.
       However, if the oven is well-controlled, the average air temp is close to 205.
       Let's assume the target time in oven is:
       Type 1: ~500s? (296 to reach 180 + 120 to 210 window -> 416 to 506). Let's aim for the middle: 460s.
       Type 2: ~660s? (494 to reach 180 + 120 to 210 -> 614 to 704). Aim for 650s.
       Type 3: ~950s? (789 to reach 180 + 120 to 210 -> 909 to 999). Aim for 950s.
       
       BUT, door openings cool the oven. This slows down the heating of the part.
       So the part will take *longer* to reach 180 C.
       Therefore, I need to keep it in *longer*.
       
       Let's add a margin.
       Maybe aim for the upper end of the window?
       Type 1: 500s
       Type 2: 700s
       Type 3: 1000s
       
       If the oven cools, the part heats slower. It might not even reach 180 C if it's out too early.
       So, erring on the side of "longer" is better for hitting the minimum, but risky for the maximum.
       
       The maximum is "over-baked beyond that".
       If I stay too long, I fail.
       
       This is a tight balance.
       
       Let's look at the cooling phase.
       Rack cooling.
       "Parts cool in still air."
       "A part may go to the outfeed only at 50 C or less (by its pyrometer)."
       I can monitor D40-D45.
       I can only send (Job 3) when D4x <= 500 (50.0 C).
       
       Strategy for Rack:
       - When a part is unloaded to a rack place, I know its type (from the slot it came from).
       - I wait until the pyrometer reads <= 50 C.
       - Then I send it.
       
       Strategy for Oven:
       - I need to track time in oven for each slot.
       - Since I can't see the part temp, I must estimate.
       - Let's assume the "180 C" threshold is reached significantly later due to cooling.
       - To be safe against "under-baked", I should wait longer.
       - To be safe against "over-baked", I shouldn't wait too long.
       
       Let's look at the numbers again.
       Window is 120-210s above 180C. Width is 90s.
       This is a relatively narrow window compared to the total time.
       
       Maybe I can use the oven air temp `D10` to make a better estimate?
       If `D10` is low, the part is heating slower.
       
       However, implementing a full observer is complex and risky with limited ST.
       
       Let's try a fixed time strategy first, tuned for the *average* case.
       And since the door *always* opens for loading/unloading, the air temp drops every time we do a robot job on the oven.
       
       Jobs:
       Load: Door open 6-16s (10s open).
       Unload: Door open 6-16s (10s open).
       
       With 4 slots and batch processing, how many door openings?
       If I load all 4, then unload all 4, that's 8 openings.
       Each opening causes a temp drop.
       
       Let's guess the required time.
       If I assume the part effectively heats at a slower rate due to cooling, maybe multiply the ideal time by 1.2?
       Type 1: 500 * 1.2 = 600s?
       Type 2: 700 * 1.2 = 840s?
       Type 3: 1000 * 1.2 = 1200s?
       
       Let's stick to the calculated bounds first and see.
       The simulator will tell me if I fail.
       
       I will define target times:
       Type 1: 520 s (2020 scans)
       Type 2: 720 s (7200 scans)
       Type 3: 1020 s (10200 scans)
       
       Scan is 0.1s.
       
       4. Logic Flow:
       - State 0: Initialize.
       - State 1: Check if we can load. If X0 (waiting) and D1 > 0, and an empty slot is found, and robot is free -> Load.
       - State 2: Wait for load to finish.
       - State 3: Check if we can unload. If any slot has been occupied for >= TargetTime(type), and a free rack place is found, and robot is free -> Unload.
       - State 4: Wait for unload to finish.
       - State 5: Check if we can send. If any rack place has T <= 50 C, and robot is free -> Send.
       - State 6: Wait for send to finish.
       
       I need to track the "age" of each part in the oven.
       I will use an array `OvenSlotAge[1..4]` (scans).
       When a part is loaded into slot S, `OvenSlotAge[S]` = 0.
       Each scan, if `X10..X13` indicates the slot is occupied, increment the age.
       When the part is unloaded, reset the age.
       
       I also need to know the *type* in each slot to determine the target time.
       `OvenSlotType[1..4]`.
       When loading, `OvenSlotType[S]` = `D0`.
       
       Similarly for Rack:
       `RackPlaceType[1..6]`.
       `RackPlaceLoadTime`? No, I just check temp.
       
       Robot Job Execution:
       - When I decide to do a job, I write D20, D21, D22.
       - I toggle Y1 (OFF -> ON).
       - I set a state to "Waiting for Robot".
       - When `X1` goes from TRUE to FALSE (or when `D2` changes to the job type I just sent?), I know it's done.
       Actually, `X1` is on *while* a job runs. So when `X1` becomes FALSE, the job is done.
       `D2` shows the last job finished.
       
       I need to be careful with the Y1 edge.
       "switch Y1 from off to on".
       So I must ensure Y1 is OFF before pulsing it ON.
       Since I only start a job when the robot is NOT busy (`X1` is FALSE), and the previous job finished (so Y1 should have been reset by the plant? Or does Y1 stay ON? "Start the robot job (rising edge)". This implies the plant looks for a rising edge. If I leave Y1 ON, it might not start a new one. Or maybe it latches?
       Standard interpretation: Set Y1=TRUE for one scan to trigger the edge, then set Y1=FALSE. Or keep it TRUE until next job?
       "switch Y1 from off to on".
       I will use a small timer or just clear Y1 immediately after setting it, or use a state flag to manage the pulse.
       Actually, if I set Y1=TRUE, and keep it TRUE, the rising edge only happens on the first scan. The plant probably samples it.
       To be safe, I will set Y1=TRUE, wait 1 scan, set Y1=FALSE.
       
       Let's implement the states.
       
       State 0: Init
       State 1: IDLE. Look for next action.
          Priority? Usually Load -> Unload -> Send? Or Send -> Unload -> Load?
          To maximize throughput, we should keep the pipeline full.
          If we can Send, we should Send (frees a rack spot, allows next Unload).
          If we can Unload, we should Unload (frees an oven slot, allows next Load).
          If we can Load, we should Load.
          
          So Priority: Send > Unload > Load.
          
       State 2: WAIT_LOAD
       State 3: WAIT_UNLOAD
       State 4: WAIT_SEND
       
       I need to store the *target* slot/rack for the current job to verify completion or just rely on X1 going false.
       
       Tracking Ages:
       FOR i = 1 TO 4
           IF X10 OR X11 OR X12 OR X13 ... (check specific slot)
           IF Slot i is occupied:
               OvenSlotAge[i] = OvenSlotAge[i] + 1
           ELSE
               OvenSlotAge[i] = 0
           END_IF
       END_FOR
       
       Checking conditions:
       Can Load:
       - X0 = TRUE (part waiting)
       - D1 > 0
       - X1 = FALSE (robot free)
       - Find an empty slot (X10=0, X11=0, etc.)
       
       Can Unload:
       - X1 = FALSE
       - Find a slot i where X1x=TRUE (occupied) AND OvenSlotAge[i] >= TargetTime(OvenSlotType[i])
       - Find an empty rack place
       
       Can Send:
       - X1 = FALSE
       - Find a rack place j where X2x=TRUE (occupied) AND D4x <= 500
       
       Implementation details:
       - Arrays for Slot Type and Age.
       - Arrays for Rack Type (needed? Not really for temp check, but maybe for debugging? No, pyrometer is per place).
       
       Target Times (in scans, 0.1s each):
       Type 1: 520 s -> 5200 scans
       Type 2: 720 s -> 7200 scans
       Type 3: 1020 s -> 10200 scans
       
       Wait, I should double check the "180C" logic.
       If the oven cools, the part heats slower.
       If I use the calculated "ideal" time, the part might not reach 180C yet, or might have just reached it.
       If it hasn't reached 180C, time spent at 180C is 0. Fail.
       So I MUST wait longer than the time to reach 180C.
       
       Ideal time to reach 180C (no cooling):
       T1: 296s
       T2: 494s
       T3: 790s
       
       With cooling, let's say it takes 20% longer.
       T1: 355s
       T2: 593s
       T3: 948s
       
       Then I need to wait 120-210s *more*.
       So Unload Time = TimeToReach180 + 165s (middle of 120-210).
       
       T1 Unload: 355 + 165 = 520s.
       T2 Unload: 593 + 165 = 758s.
       T3 Unload: 948 + 165 = 1113s.
       
       Let's use these values.
       T1: 5200 scans
       T2: 7580 scans
       T3: 11130 scans
       
       One more check: "at most 210 s".
       So if I wait too long, I fail.
       The window is 120-210s *after* crossing 180C.
       If I unload at 520s, and it crossed 180C at 355s, time above = 165s. OK.
       If it crossed 180C at 300s (heated faster than expected), time above = 220s. Fail (over-baked).
       
       So the "heating slower" assumption is critical.
       If the oven *heats faster* (unlikely with cooling losses), I fail.
       Cooling losses always slow down heating.
       So the time to reach 180C will be *longer* than the ideal 296s.
       So the time above 180C at a fixed unload time will be *shorter* than in the ideal case.
       
       Ideal case:
       T1: Cross 180 at 296. Unload at 520. Time above = 224s. -> FAIL ( > 210).
       
       Wait! My ideal calculation said 296s to reach 180.
       If I unload at 520s, the time above 180 is 520 - 296 = 224s.
       This is > 210s. So in the *ideal* no-cooling case, 520s is too long for Type 1.
       
       So I should unload EARLIER in the ideal case.
       Ideal window for T1: 296+120=416s to 296+210=506s.
       
       But with cooling, the part heats SLOWER.
       It reaches 180 LATER.
       Say it reaches 180 at 350s.
       If I unload at 506s (ideal max), time above = 506 - 350 = 156s. OK.
       If I unload at 416s (ideal min), time above = 416 - 350 = 66s. FAIL (under-baked).
       
       So cooling shifts the "Time Above 180" curve to the *left* (for a fixed unload time, less time is above 180 because it started climbing later).
       Therefore, to stay in the 120-210 window, I must unload *LATER* than the ideal time.
       
       Ideal Unload Range: [416, 506]
       With Cooling (heats slower):
       Time above 180 = T_out - T_reach_180.
       T_reach_180 increases.
       To keep T_out - T_reach_180 in [120, 210], T_out must increase.
       
       How much?
       Depends on the cooling magnitude.
       Door open 10s. Temp drops ~3C/s * 10s = 30C drop?
       "falls toward room temp... time constant 60s".
       Drop = (205-25)*(1 - exp(-10/60)) = 180 * (1 - 0.846) = 180 * 0.154 = 27.7 C.
       So temp drops to ~177C.
       Then heats back at 0.6 C/s.
       Takes 27.7 / 0.6 = 46s to recover.
       
       So for every job, the oven is sub-optimal for ~46s.
       
       If we have 8 jobs (4 loads, 4 unloads), that's 8 * 46s = 368s of "lost" heating time (approx, they might overlap).
       This is significant.
       
       So T_reach_180 will be significantly delayed.
       
       Let's guess the delay.
       Maybe add 50-100s to the ideal unload time?
       
       Revised Unload Times (scans):
       Type 1: 506 + 100 = 606s -> 6060 scans
       Type 2: 704 + 100 = 804s -> 8040 scans
       Type 3: 999 + 100 = 1099s -> 10990 scans
       
       Let's try these.
       
    END_VAR
