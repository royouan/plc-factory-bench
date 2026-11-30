(*
 THM-O02: Batch oven with shared robot and door losses.
 Strategy: Sequential "batch" processing.
 1. Wait for robot idle.
 2. If parts remain to load (D1 > 0) and slot 1 is empty, Load into Slot 1.
 3. When Slot 1 is occupied, monitor Oven Air Temp (D10).
 4. When Oven Temp is consistently high (1850 = 185°C), start a TON timer (120s).
 5. When TON reaches 120s, Unload Slot 1 to Rack Place 1.
    (120s in oven at high temp guarantees >=120s at >180°C for part types 1-3,
     as 120s is the minimum required. 120s is well under the 210s max.)
 6. Monitor Rack Place 1 pyrometer (D40).
 7. When D40 <= 500 (50°C), Send from Rack Place 1 to Outfeed.
 8. Repeat.
 
 Why Slot 1 & Place 1?
 - Simplifies logic.
 - Oven is the bottleneck. Using one slot allows the oven to reach max temp.
 - Using one rack place is fine as we unload immediately after loading the next batch? 
   No, we unload, wait for it to cool, THEN load the next batch? 
   Actually, if we wait for the rack place to cool before loading the next, the oven will cool down during that time.
   Better: Unload, then immediately Load next part into Slot 1?
   But Slot 1 is empty after unload. Rack Place 1 is occupied.
   We can load next part into Slot 1 while part is cooling in Rack Place 1.
   However, we must not send from Rack Place 1 until it's cool.
   We can only have one part in Rack Place 1 at a time in this simple strategy?
   If we use 6 rack places, we can stagger.
   But the problem says "Parts arrive in a fixed order... all must go through".
   Simple sequential:
   - Load Slot 1.
   - Wait 120s (approx).
   - Unload to Rack Place 1.
   - Wait for Rack Place 1 to cool to 50C.
   - Send from Rack Place 1.
   - Repeat.
   
   This is very conservative (oven cools between batches) but safe and simple.
   The oven will cool down to room temp between batches.
   Heating back to 185C from 25C at 0.6 C/s takes (185-25)/0.6 = 266s.
   Plus 120s bake. Plus cooling time (part enters at ~185C, cools to 50C in still air... maybe 200-300s?).
   Total cycle time could be ~700s. 
   12 parts * 700s = 8400s = 140 minutes. Limit is 120 minutes (7200s).
   This might be too slow.
   
   Optimization: Overlap baking and cooling.
   Use multiple oven slots?
   If we use all 4 slots:
   - Load Slot 1, 2, 3, 4. (4 loads, 4 * 22s = 88s robot time. Oven door opens 4 times, cooling it.)
   - Wait for all to bake.
   - Unload all.
   - This doesn't help much with the "120s at 180C" if door is opened often.
   
   Better Optimization: Pipeline.
   Use Slot 1 for loading, Slot 2 for baking? No, parts are identical in timing mostly.
   
   Let's try a 2-slot pipeline:
   Slot 1: Load, wait a bit, move to Slot 2? Robot can't move slot to slot.
   
   How about:
   1. Load Slot 1.
   2. Load Slot 2.
   3. Unload Slot 1 to Rack 1.
   4. Load Slot 1 (new part).
   5. Unload Slot 2 to Rack 2.
   6. Load Slot 2 (new part).
   7. Send Rack 1 (when cool).
   ...
   
   This keeps the oven fuller.
   However, the "door loss" is significant.
   If we open the door every ~30-40s, the oven never reaches steady state efficiently?
   Actually, the oven controller heats at 0.6 C/s.
   If we load 4 parts, door opens 4 times in a row (88s).
   Then we wait.
   The first part needs 120s at 180C.
   If the oven is at 205C, and we open door for 10s, it drops maybe 20-30C.
   Then heats back at 0.6 C/s.
   
   Let's stick to the simplest robust strategy that fits in time:
   **Single Slot, Single Rack Place, but optimized timing?**
   No, 140 mins > 120 mins limit.
   
   **Strategy: Use 4 Slots to parallelize baking, but stagger door opens?**
   Actually, the robot is the bottleneck for door opens.
   Robot job takes 22s (load/unload) or 12s (send).
   
   Let's try:
   1. Load S1, S2, S3, S4. (Door opens 4 times).
   2. Wait until Oven Temp is stable/high.
   3. Unload S1, S2, S3, S4. (Door opens 4 times).
   4. Send Rack 1, 2, 3, 4 as they cool.
   
   Total robot time per batch of 4:
   4 Loads (88s) + 4 Unloads (88s) + 4 Sends (48s) = 224s robot time.
   Plus wait time for baking.
   If baking takes 120s + ramp up time.
   Ramp up from 25C to 185C at 0.6C/s = 266s.
   So first batch: 266s + 120s = 386s.
   Robot is free after 176s (loading+unloading? No, loading 88s, then wait, then unloading 88s).
   Robot is free at t=88s (after loads).
   At t=386s, parts are baked. Unload takes 88s. Done at 474s.
   4 parts in ~474s = 118s/part.
   12 parts = 3 batches. 3 * 474s = 1422s = 24 minutes.
   This is very fast and well within the limit.
   
   The only risk: Does the oven stay hot enough?
   With 4 loads in a row, the oven cools significantly.
   But the controller fights back.
   If the temperature drops below 180C, the "bake time" pauses.
   Since we only unload after 120s of *high temp*, this is safe.
   We just need to wait long enough for the oven to recover.
   
   Plan:
   1. State 0: Check if robot idle.
   2. If D1 (parts left) >= 4:
      - Load S1, S2, S3, S4.
      - Set flag "BatchInOven".
   3. If D1 < 4 (last batch):
      - Load remaining parts into S1, S2, ...
      - Set flag "BatchInOven".
   4. When "BatchInOven":
      - Monitor D10 (Oven Temp).
      - If D10 >= 1850 (185C) for some time (or just use TON after detecting high temp), start timer.
      - Actually, just use a TON that starts when the last load job finishes?
        No, the oven needs to heat up.
        Start TON when Oven Temp > 1850.
        Reset TON if Oven Temp < 1850.
      - When TON reaches 120s:
        - Unload S1, S2, S3, S4 (or however many are there).
        - Clear "BatchInOven".
        - Set "BatchOnRack".
   5. When "BatchOnRack":
      - Monitor Rack Places for cooled parts.
      - When a rack place has a part and D40..D45 <= 500:
        - Send that part to outfeed.
      - When all parts from the batch are sent:
        - Clear "BatchOnRack".
        - Go to State 0.
        
   Implementation Details:
   - We need to track how many parts are in the current batch (1-4).
   - We need to track which rack places have parts from this batch.
   - Since we always load S1-S4 and unload to R1-R4 in order, it's fixed.
   
   Let's refine the "Bake Timer".
   The rule is: "Time counts while the part's own temperature is at 180 C or more".
   We don't measure part temp. We measure oven air temp.
   Part temp lags oven air temp.
   If Oven Air is 185C, Part Temp will be lower.
   If Oven Air is 205C (setpoint), Part Temp will approach 205C.
   To ensure Part Temp > 180C, Oven Air should be significantly higher.
   If Oven Air is 205C, Part Temp (tau=400s) will be well above 180C after a while.
   But if we start baking immediately, Part Temp is low.
   
   Safer: Wait for Oven Air to reach 200C (2000) or higher.
   Then start the 120s timer.
   If Oven Air is 200C, and we wait 120s, the part will have spent time heating up.
   With tau=400s, after 120s in 200C air, starting from 25C:
   T_part = 200 - (200-25)*exp(-120/400) = 200 - 175*exp(-0.3) = 200 - 175*0.74 = 200 - 129 = 71C.
   This is NOT 180C!
   
   **CRITICAL REALIZATION**:
   The part starts at 25C.
   It takes a long time to heat up.
   The "120s at 180C" is a *process* requirement, meaning the part must *accumulate* 120s at that temperature.
   It does NOT mean "bake for 120s total".
   It means "once the part is at 180C, it must stay there for at least 120s".
   
   So, if the part takes 100s to reach 180C, and we keep it in for another 120s, total time is 220s.
   If we keep it in for 300s, it spends 200s at >180C. Pass.
   If we keep it in for 150s, it spends 50s at >180C. Fail.
   
   Therefore, we need to bake *longer* than 120s to account for the heat-up time.
   For Type 3 (tau=400s), time to reach 180C from 25C in 205C air:
   180 = 205 - (205-25)*exp(-t/400)
   -25 = -180*exp(-t/400)
   0.138 = exp(-t/400)
   ln(0.138) = -1.98
   -1.98 = -t/400
   t = 792s.
   So Type 3 part needs 792s to reach 180C, plus 120s to bake = 912s total!
   
   This changes everything.
   912s per batch.
   12 parts / 4 = 3 batches.
   3 * 912s = 2736s = 46 minutes.
   Still fits in 2 hours.
   
   So the strategy is:
   1. Load batch.
   2. Wait for Oven Air to be at Max (205C / 2050).
   3. Start a timer for a "Safe Bake Time".
      How long? 
      Worst case (Type 3) needs ~900s to reach 180C.
      Then 120s to bake.
      Total ~1000s.
      Let's use 1000s (100000ms) as the bake timer after the oven is at full temp.
      This ensures even Type 3 parts get enough time.
      Type 1 and 2 will be over-baked, but the limit is 210s *at 180C or more*.
      If Type 1 reaches 180C quickly (e.g., 50s), and we wait 1000s, it spends 950s at >180C.
      950s > 210s. **FAIL**.
      
   **Over-baking constraint**: "at most 210 s (over-baked beyond that). Time counts while the part's own temperature is at 180 C or more".
   
   So we must NOT over-bake Type 1 parts.
   Type 1 (tau=150s) reaches 180C from 25C in 205C air:
   180 = 205 - 180*exp(-t/150)
   -25 = -180*exp(-t/150)
   0.138 = exp(-t/150)
   t = 150 * 1.98 = 297s.
   So Type 1 is at 180C from t=297s.
   If we unload at t=297+120 = 417s, it has 120s at >180C. OK.
   If we unload at t=1000s, it has 1000-297 = 703s at >180C. FAIL (>210s).
   
   We need to adapt the bake time to the part type.
   But the PLC doesn't know which part is in which slot?
   "D0 of the waiting part: 1, 2 or 3".
   We know the type when we load it.
   We can store the type in the slot.
   
   Revised Plan:
   1. Load parts, remembering their types in an array `SlotType[1..4]`.
   2. Calculate required bake time for each part based on its type.
      - Type 1: ~300s to reach 180C. +120s bake = 420s. Add margin = 500s.
      - Type 2: ~500s to reach 180C. +120s bake = 620s. Add margin = 700s.
      - Type 3: ~800s to reach 180C. +120s bake = 920s. Add margin = 1000s.
   3. The oven must be at full temp (205C) for the *entire* duration?
      If the oven cools down, the "time at 180C" stops.
      The oven is well-insulated except for door.
      If we load 4 parts and wait 1000s, the door is closed.
      The oven controller holds it at 205C.
      So Oven Air stays at 205C.
      Part temps rise asymptotically to 205C.
      
   4. So, we need to wait until the *slowest* part in the batch has finished baking.
      Wait = Max(RequiredTime[1], RequiredTime[2], ...).
      
   5. But we must ensure no part is over-baked.
      If we wait 1000s for a Type 3 part, the Type 1 part in the same batch will be over-baked.
      **Therefore, we cannot mix types in the same oven batch!**
      
   Constraint: "Parts arrive in a fixed order... all must go through."
   We must process them in order.
   If the order is 1, 2, 3, 1...
   We can only load parts of the *same* type into the oven at the same time?
   Or we must load one by one?
   
   If we load one by one:
   - Load Slot 1 (Type 1).
   - Wait 500s.
   - Unload Slot 1.
   - Load Slot 1 (Type 2).
   - Wait 700s.
   - Unload Slot 1.
   
   This works. It's slow but safe.
   Time per part:
   Type 1: 500s + Robot time (22+12) = 534s.
   Type 2: 700s + 34s = 734s.
   Type 3: 1000s + 34s = 1034s.
   
   12 parts. Worst case all Type 3: 12 * 1034s = 12408s = 206 minutes.
   Limit is 120 minutes (7200s).
   **This will time out.**
   
   We MUST parallelize.
   Can we mix types if we are careful?
   If we load Type 1 and Type 3 together:
   - Type 1 needs 500s.
   - Type 3 needs 1000s.
   - If we wait 1000s, Type 1 is over-baked.
   - If we wait 500s, Type 3 is under-baked.
   
   Solution: **Staggered Loading**.
   We can't stagger within a single scan, but we can load them at different times.
   
   Strategy:
   1. Keep 1 slot always "baking".
   2. When slot 1 is done, unload it and load next.
   3. But load next part *only* when the oven is ready?
   
   Actually, if we load Type 3 first, it stays in for 1000s.
   We can load Type 1 into Slot 2 at the same time.
   Type 1 will be over-baked if it stays 1000s.
   So we must unload Type 1 earlier.
   
   This requires monitoring *individual* part times.
   Since we don't measure part temp, we must estimate based on time since load, assuming oven is at 205C.
   
   We can track `TimeInOven[i]` for each slot.
   When `TimeInOven[i]` reaches `RequiredTime[Type[i]]`, we can unload slot i.
   
   We can have multiple parts in the oven at once, and unload them at different times.
   
   Plan:
   1. Initialize `SlotType[1..4]` to 0.
   2. Main Loop:
      - If Robot Idle:
        - If D1 > 0 (parts waiting):
          - Find an empty slot (1-4).
          - If found, Load into that slot.
          - Record `SlotType[slot] = D0`.
          - Reset `SlotTimer[slot]`.
        - Else:
          - Check if any slot has a part that is done baking.
          - If found, Unload that slot to an empty rack place.
          - Clear `SlotType[slot]`.
          - Record `RackType[place]`? No, we just need to send it.
      - Update `SlotTimer` for all occupied slots if Oven Temp > 1850 (or 2000).
        - Actually, if Oven Temp is low, the part isn't heating up effectively.
        - We should only count time when Oven Temp is high enough to guarantee Part Temp > 180C?
        - No, the rule is "Time counts while part temp is >= 180C".
        - If Oven Temp is 150C, Part Temp is definitely < 180C.
        - If Oven Temp is 205C, Part Temp might be < 180C initially.
        - We need a robust estimate.
        
   Refined Estimate:
   Assume Oven Temp is 205C (2050) whenever the door is closed and controller is active.
   It takes `T_reach` seconds for a part of type `t` to reach 180C from 25C.
   `T_reach(1) = 300s`.
   `T_reach(2) = 500s`.
   `T_reach(3) = 800s`.
   
   So, for a part of type `t`, the "bake time" (time at >180C) starts at `T_reach(t)`.
   We need `BakeTime >= 120s`.
   So `TotalTimeInOven >= T_reach(t) + 120s`.
   
   Also, `BakeTime <= 210s`.
   So `TotalTimeInOven <= T_reach(t) + 210s`.
   
   We should unload the part when `TotalTimeInOven` is between `T_reach(t)+120` and `T_reach(t)+210`.
   To be safe, aim for the middle: `T_reach(t) + 165s`.
   
   We can check this condition in the PLC.
   
   1. Load part into Slot i. Start timer `T[i] = 0`.
   2. Each scan, if Oven Temp > 1900 (190C, safe threshold), increment `T[i]` by 0.1s.
      (If Oven Temp is lower, the part heats slower, so `T[i]` should not count?
       The rule counts "time at 180C". If Oven is 190C, Part might be <180C.
       Let's be conservative: Only count time when Oven Temp > 2000 (200C).
       This ensures Part Temp is rising towards 200C and likely above 180C after T_reach).
       
   3. When `T[i] >= T_reach(Type[i]) + 120`:
      - The part is done.
      - Request Unload of Slot i.
      
   4. When Robot Idle and Requested Unload:
      - Unload Slot i to empty Rack Place j.
      - Clear Slot i.
      - Note that Part is in Rack j.
      
   5. Monitor Rack Places.
      - When Rack Place j has a part and D40..D45 <= 500:
      - Send from Rack j to Outfeed.
      - Clear Rack j.
      
   This strategy allows parallel baking and cooling.
   
   Calculations for `T_reach`:
   Type 1 (tau=150): 300s. Target: 420s. Range: 420-510s.
   Type 2 (tau=250): 500s. Target: 620s. Range: 620-710s.
   Type 3 (tau=400): 800s. Target: 920s. Range: 920-1010s.
   
   Let's verify Type 3 at 1010s.
   Time at >180C = 1010 - 800 = 210s. Exactly at limit.
   Let's aim for 150s bake time to be safe.
   Type 3 Target: 950s. Range: 920-1010s.
   Type 2 Target: 650s.
   Type 1 Target: 450s.
   
   We will use a TON for each slot? Or just a DINT counter?
   DINT counter is easier to manage with arrays.
   
   Program Structure:
   - VAR
   - ARRAY[1..4] OF INT SlotType;
   - ARRAY[1..4] OF DINT SlotTime; (* 0.1s units *)
   - ARRAY[1..6] OF BOOL RackHasPart;
   - ARRAY[1..6] OF INT RackType; (* Not strictly needed for sending, but good for debugging *)
   - END_VAR
   
   Logic:
   1. Update SlotTimes:
      FOR i := 1 TO 4
        IF X10..X13 (Slot i occupied) AND SlotType[i] <> 0 THEN
           IF D10 > 2000 THEN
              SlotTime[i] := SlotTime[i] + 1;
           END_IF
        END_IF
      END_FOR
      
   2. Check if any slot is done baking:
      DoneSlot := 0;
      FOR i := 1 TO 4
        IF SlotType[i] <> 0 THEN
           IF SlotTime[i] >= TargetTime(SlotType[i]) THEN
              DoneSlot := i;
              EXIT;
           END_IF
        END_IF
      END_FOR
      
   3. Robot Logic:
      IF NOT X1 THEN (* Robot Idle *)
         IF D1 > 0 AND X0 THEN (* Part Waiting *)
            Find empty slot.
            If found:
               D20 := 1; (* Load *)
               D21 := EmptySlot;
               Y1 := TRUE;
               (* Store type *)
               SlotType[EmptySlot] := D0;
               SlotTime[EmptySlot] := 0;
         ELSIF DoneSlot <> 0 THEN
            Find empty rack place.
            If found:
               D20 := 2; (* Unload *)
               D21 := DoneSlot;
               D22 := EmptyRack;
               Y1 := TRUE;
               SlotType[DoneSlot] := 0;
               RackHasPart[EmptyRack] := TRUE;
         ELSE
            Find rack place with cooled part.
            If found:
               D20 := 3; (* Send *)
               D22 := CooledRack;
               Y1 := TRUE;
               RackHasPart[CooledRack] := FALSE;
         END_IF
      ELSE
         Y1 := FALSE;
      END_IF
      
   *Note: Y1 is a rising edge trigger. We must set it to TRUE for one scan, then FALSE.*
   The spec says: "switch Y1 from off to on".
   So we set Y1 := TRUE, and on next scan set it to FALSE.
   Or we use an R_TRIG on a "JobStart" flag.
   Simpler: Set Y1 := TRUE. Next scan, if robot is busy, set Y1 := FALSE.
   
   Let's implement the "Rising Edge" manually.
   VAR
      JobPending : BOOL;
   END_VAR
   IF JobPending AND NOT X1 THEN
       Y1 := TRUE;
       JobPending := FALSE;
   ELSE
       Y1 := FALSE;
   END_IF
   
   And set JobPending := TRUE when we want to start a job.
   
   Target Times (in 0.1s units):
   Type 1: 450s = 4500.
   Type 2: 650s = 6500.
   Type 3: 950s = 9500.
   
   Let's double check Type 3 at 950s.
   Reach 180C at 800s.
   Bake time = 150s.
   Min 120s, Max 210s. 150 is safe.
   
   Type 1 at 450s.
   Reach 180C at 300s.
   Bake time = 150s. Safe.
   
   Type 2 at 650s.
   Reach 180C at 500s.
   Bake time = 150s. Safe.
   
   This looks good.
   
   One detail: "D1: parts still to load, including the waiting one".
   So if D1=0, no more parts.
   
   What if D1>0 but X0 is FALSE?
   "X0: A part is waiting at the infeed".
   If D1>0, presumably X0 will be TRUE eventually?
   The spec says "Parts arrive in a fixed order".
   I assume X0 is TRUE whenever D1>0.
   I will check both.
   
   Rack cooling:
   "Parts cool in still air".
   Pyrometer D40..D45.
   We send when <= 500 (50C).
   
   Edge case: What if the oven temp never reaches 2000?
   The controller holds at 205C (2050). It should reach it.
   If door is open, it drops.
   My logic only increments SlotTime when D10 > 2000.
   This is safe. If the oven is cold, time doesn't count.
   
   What about the first part?
   Oven starts at 25C (0.1C = 250).
   It heats up at 0.6 C/s.
   Time to reach 200C (2000) from 25C:
   (200-25)/0.6 = 291s = 2910 ticks.
   During this time, SlotTime stays 0.
   Once Oven > 2000, SlotTime starts.
   This adds 291s to the first part's total time.
   Total time for first Type 3 part: 291 (heat oven) + 950 (bake) = 1241s.
   This is fine.
   
   Subsequent parts:
   Oven stays at 205C if door is closed.
   If we load a new part, door opens.
   Oven drops.
   OvenTime pauses.
   Oven heats back up.
   This is handled by the `IF D10 > 2000` condition.
   
   Implementation of Find Empty Slot/Rack:
   FOR i := 1 TO 4
      IF NOT X10 AND NOT X11 AND NOT X12 AND NOT X13 THEN
         ...
      END_IF
   END_FOR
   Better: Use an array of booleans?
   We have X10..X13.
   
   Let's code it.
