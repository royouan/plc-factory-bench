We need answer with complete IEC 61131-3 ST program in one st code block. Need think thoroughly. User asks PLC program for batch oven with shared robot and door losses. Need ensure passes. We need design algorithm robust across 5 conditions with 6-12 parts, types, timings. No simulator. Need produce correct ST.

We have to reason about plant dynamics, safety, timing. Need decide strategy.

System:
Scan 0.1 s. Inputs X0 waiting part, X1 robot busy, X10-X13 slots occupied, X20-X25 rack occupied, D0 type waiting, D1 parts still to load including waiting one, D2 last job finished, D10 oven air 0.1C, D40-D45 rack pyrometer 0.1C. Outputs Y1 start robot edge, D20 job, D21 slot, D22 rack place.

Robot jobs:
1 = load waiting infeed part into slot D21. Job opens door from 6 to 16 s after start. Duration? load likely total? It says load opens door 6 to 16 after start; likely job duration? For load maybe finishes at 16? Unload: door 6 to 16, part leaves slot at 13 and reaches rack at 22. So unload total 22 s. Send takes 12 s. Load maybe total 16? Need infer. X1 on while job runs; D2 last job finished. A load opens from 6 to 16 after start. Maybe load duration 16? We can wait until X1 off and D2=1. Unload X1 off when part reaches rack at 22? likely. Send 12. We don't need exact start offsets except door open cooling impacts bake. We need track part temperatures and bake time.

Oven controller holds air 205C heats max 0.6C/s. When door open, air falls toward room temp with time constant 60s (roughly 3C/s at 205) and controller then heats back at 0.6 max. D10 measured. We can use D10 to estimate? Part temperature not measured inside oven. Need grade when leaves slot: must have spent >=120 and <=210 s at own temp >=180. We need ensure. We cannot measure part temp, only know type time constant and oven air temperature. Need track estimated part temperature using first-order lag: dTp/dt = (Ta - Tp)/tau. We have D10 every scan 0.1s, tau 150/250/400 s. We can simulate. Need handle sensor noise 0.5C? D10 0.1C about 0.5C sensor noise. We can integrate. Need decide unload timing to ensure window. Door openings cause air temp drops and part cooling; also controller reheats. Since all 4 slots share oven, every door opening cools all parts inside. Need schedule to minimize door losses, maybe batch all 4, load together? But robot one at a time, jobs durations. Need coordinate.

Cell: infeed part waiting X0, D0 type, D1 parts remaining including waiting. Need load all parts. We can choose slot order. Need avoid overbake <=210. Need ensure at least 120 at >=180.

Parts enter at 25C. Oven 205. First-order lag. Time to reach 180? Solve Tp = Ta - (Ta - 25) exp(-t/tau), assuming Ta constant 205. Need Tp>=180 => exp <= (205-180)/(205-25)=25/180=0.138888 => t >= -tau ln(0.138888)=tau*1.97408. Tau 150 => 296.1s. Tau 250 =>493.5s. Tau 400=>789.6s. But max bake time counts only at >=180, max 210s after reaching 180. So type 3 takes ~790s to reach 180, then must unload within 1000s from reach. Total from load to unload ~1000s. But oven only 4 slots, robot one. Need schedule maybe load batches, wait for bake, unload. But door openings cool, extending time to 180? The part temp lags air; if air drops, part temp may drop. Need account.

Time limit 2h=7200s, 6-12 parts. 12 parts with type 3 maybe long. Need process all. If unload each part after its window, could sequential. With 4 slots, can load 4, wait longest? But overbake risk for early loaded if held. Since types vary, need unload individually as windows approach. Robot door openings from unloading one part cool others. But if unload when a part is ready, it may affect others. Need schedule to ensure no overbake. Could load all parts in slots, then unload in order of readiness. But loading jobs themselves open doors, and while loading a part, existing parts inside lose heat. Need estimate.

Need know exact plant model? Verifier likely deterministic with known parameters? We only know ranges. Need write robust algorithm using temperature estimate and conservative thresholds. Since no sim, must reason.

Important: Oven air controlled at 205 but door open losses. We can observe D10. We can integrate estimated part temperature using D10. But part temp initial 25 at load. Door openings when loading later parts affect already loaded parts. We can update estimates for all in-oven parts each scan using current D10. That handles actual air dynamics (within model). Then decide unload when estimated part temp crosses thresholds and predicted remaining time. Need ensure no overbake. Since estimation error from sensor noise and model parameters? Tau exact given by type. Air temperature noisy 0.5C. Need margins.

Bake time counts while part temp >=180. Need track accumulated seconds at >=180. Since scan 0.1, increment if Tp >= 180? The grader likely uses continuous plant. We can approximate with 0.1 increments. Need use conservative: unload earlier than max, and ensure min. But need know when it reached 180. We can track accumulated when estimate >= 180. If estimate noisy, may false. Use hysteresis? We can track time at high based on estimated temp. To ensure min 120, wait until estimated time_at_high >= 120 plus margin? But if estimate is high due noise? Need not underbake. Since part temp not measured, but type tau known and air temp measured. If our estimate is accurate, can unload at 120. But to be safe, maybe require 130? But max 210; margin 80. Door cooling can lower temp, maybe not high. Need robust.

Need also consider outfeed temp <=50 by pyrometer. Rack cooling in still air. Pyrometer D40-D45 measures. We can send from rack when measured <=50. Need no part above 50 sent. Rack places maybe occupied; can't unload onto occupied. Need manage. Send takes 12s, no door. Outfeed always accepts.

Safety: never start impossible robot job. Need check X0 for load, slot empty X10-X13, robot not busy X1 false. Unload: slot occupied, rack place empty. Send: rack occupied. Also D0 type valid? D1>0? Maybe loading with D1=0 unsafe? Safety says loading with no waiting part; D1 includes waiting one, so if X0 false but D1>0? Infeed part waiting X0; if D1>0 but X0 false maybe next not arrived? Spec: X0 waiting, D0 type, D1 parts still to load including waiting one. Probably X0 true if D1>0? Could be part present. Use X0 AND D1>0. But if D1=0 no parts. Need not start load when no X0.

Need know when robot job finished and which slot/rack affected. D2 last job finished. But D2 is input last job finished globally. If we start job, wait X1 false and D2 equals job? However D2 might equal same as previous? It shows last job finished; if we only start one at a time, we can track expected job. But D2 could be 2 from previous unload before load; if we start load, wait until X1 false and D2=1. Good. But if job refused? Safety says a job cell cannot do is refused as unsafe. We must not start impossible. If start possible, should complete. Need detect. Could ignore D2 and use known durations? D2 useful. But if robot busy X1 true, and after completion D2 updates. Need handle.

Need track state of robot job. Outputs keep values. Y1 must pulse rising edge. We can set Y1 true one scan then false. Need D20/D21/D22 set before Y1 true. The plant reads outputs and moves. Need ensure Y1 not held high? "switch Y1 from off to on" rising edge. It might need only rising edge; can set one scan. We'll manage.

Need decide overall scheduling.

Potential strategy:
- Use 4 slots as batch. Load parts one by one into slots as available, maybe fill empty slots up to 4 while infeed parts exist. But if types vary, loading a slow part early may cause door cooling to faster parts? Actually all parts in oven; door cooling affects all. If load a fast type early and slow type later, fast may overbake before slow reaches 180. Max 210 after high. Fast reaches 180 at 296, slow at 790. If loaded together, fast would be high for 494s before slow reaches 180 -> overbake. So cannot load all types together and hold to slow. Need unload fast when its window passes. But while unloading fast, door opens, cooling slow; acceptable maybe. Need schedule by type.

Alternative: Load by type batches? Infeed fixed order, cannot reorder. We must process in order but can choose slot and unload timing. Can delay loading a part? Infeed waiting maybe only one at a time; D1 parts still. We can choose not to load immediately, perhaps to group types? But parts arrive in fixed order; all must go through. If X0 true, part waiting. We can wait. But if we wait too long? No limit except 2h. Could hold infeed to optimize? Need not start impossible. We can choose to load when beneficial. Since robot and oven slots. Maybe process in waves of same type? But order fixed; if types alternate, can't group. Need robust to any order 6-12.

Could use one slot at a time sequentially? Load part, wait for bake, unload, send. This avoids door cooling to other parts except when loading next. But time: 12 parts * (~800+cool+send) maybe ~12*1500=18000s >7200. Too slow. Need use multiple slots to parallelize.

Need schedule to meet 2h. Let's estimate minimal times.
Robot durations: load 16s, unload 22s, send 12s =50s per part plus waiting. 12 parts robot ops 600s negligible.
Bake: part must spend 120s at >=180. Time to reach 180 from 25 at 205 constant: t180 = tau * 1.974. Type1 296, type2 494, type3 790. Unload after 120 high: total 416, 614, 910s. If using 4 slots, 12 parts in 3 batches: each batch total max type in batch + door effects. If batches sorted? Order fixed; worst all type3: 3 batches * 910 =2730s plus loads/unloads, okay. Worst mixed with type3 and type1: if load type1 and type3 same batch, type1 must unload ~416, type3 at 910. Batch duration 910. 12 parts, if alternating, 3 batches of 4 each with each type; duration 910 each ->2730. OK. But door openings from unloading type1 at 416 etc will cool type3, extending its time to 180 maybe beyond 910. Need estimate. One unload door open 10s at ~? Could cause air drop maybe 30C? Part temp drop small. Time extension maybe? Could be significant for type3 near threshold. Need robust.

Could avoid door openings while critical parts are in oven by unloading all ready parts at similar times? But different types ready at different times. Maybe load parts so that unload times align? Can't choose bake durations except unload. Could delay unloading fast parts until later up to max 210, maybe align with slow. But fast max high 210; if loaded with slow, fast reaches high 296, can stay until 506. Slow reaches 790. Gap 284s; cannot align if loaded together. Could load slow earlier to reduce gap? If load slow before fast (but order fixed? Can choose slots, but infeed order means if waiting part is fast then slow, cannot load slow before fast if slow not arrived. But could delay loading fast while slow waiting? If infeed has only one waiting at a time? X0 a part waiting; D0 type. If next part type slow but not yet? D1 includes waiting one. It says parts arrive in fixed order; likely X0 true for current part only. We can't see next. Could delay current fast; slow arrives later. Not help.

Could use separate slots and unload fast before slow reaches threshold, accepting door cooling to slow. Need ensure slow still within 2h. Likely yes.

Need track each part: slot, type, load time, temperature estimate, high time, rack place, rack temp, etc. Use arrays size maybe 4 slots, 6 rack, plus infeed.

Key challenge: estimate part temperature inside oven and decide unload time to satisfy min and max despite noise and door losses. Use D10 air temp to update. We can compute Tp[k] = Tp + (D10/100 - Tp)*dt/tau. But D10 noise. We can smooth air temp? Use moving average or low-pass. Since 0.5C noise, maybe D10 actual integer in 0.1C. Use filter to reduce. But process time constant 60s door, part tau large; smoothing okay. Need ensure not lag too much. Use first-order filter with time constant maybe 5s? Or exponential. But D10 is plant input each scan; we can maintain D10_avg. Use real.

Need decide thresholds. To guarantee min 120s at >=180, if estimate noisy could unload early. Use conservative: wait until estimated high time >= 120 + margin AND estimated temp maybe still >=180? But if air cools, part temp may drop below 180 after reaching, high time stops. We need accumulated >=120. If we wait until high_time_est >= 120, actual may be less if estimate overestimates temp. Add margin e.g. 20s. Max 210; margin 90s. OK.

But what if part temp never reaches 180 due door losses? Oven will recover; it will eventually. Need not unload before.

Need predict when high_time reaches min to avoid scanning. We can just each scan check. But need avoid overbake: if high_time_est approaches max - margin, must unload even if min not met? Safety says fail if min not met or max exceeded. If algorithm would miss min because too cold? But oven 205 should eventually. Need if estimate says high_time > 210? Should not. But due estimation error, maybe actual high_time >210 while estimate <210. Need unload before max with margin. Use target unload time = when high_time_est reaches min+margin, but no later than max - margin2. If min not reached by max - margin2, then what? Could be underbake if unload; but must avoid overbake. We need design thresholds such that min reached well before max-margin. For normal, yes. For type3 with many door openings, could be delayed. Need estimate worst-case delay.

Let's model door cooling effect. Oven air when door open: falls toward room with tau 60s, roughly 3C/s at 205. Door open 10s (6-16). If at 205, drop ~? dT/dt=(Troom - T)/60. For 10s, approx 205*(1 - exp(-10/60)) ~32C drop. But controller heats back at 0.6C/s after door closed? Actually while door open controller then heats? Text: while door open loses heat fast: air falls toward room with time constant 60s and controller then heats it back at up to 0.6 C/s. "controller then heats it back" maybe after door closed? Or controller also heating while open but net? It says while door open oven loses heat fast: the air falls toward room temp with tau 60s (roughly 3 C/s at 205) and the controller then heats it back at up to 0.6 C/s. Likely after door closes, reheats at 0.6. During 10s open, air drops maybe 30C. Reheat 0.6C/s: 30C takes 50s. Part temp drop: for 10s at air 170 vs part maybe 179? It may cool a few C. For type3 near 180, could delay threshold.

How many door openings before a part unloaded? If 12 parts, 4 slots. For a given part, before unload, robot may load other parts and unload other parts. Load/unload each open 10s. Worst part in first batch may experience many openings before its unload. If type3 in batch with many fast parts: loaded at batch start. Before unload at ~910s, robot may load remaining 3 parts (3 loads =30s open), unload 3 fast parts (3 unloads =30s open), maybe send no door. Total 6 door openings. Each may delay type3. Need quantify. If each 10s open with 30C drop and 50s reheat, maybe effective air lower for ~60s per event. Part temp near threshold: dTp/dt = (Ta - Tp)/400. If Ta 175 vs Tp 179, cooling 0.01 C/s over 60s =0.6C. Reheat? Maybe delay to reach 180: additional 0.6C / (heating rate near threshold). Heating rate with Ta 205: (205-179)/400=0.065 C/s. So 9s delay per event. 6 events 54s. OK. If air drop bigger and part temp lower, more. Still within 90s margin? Maybe.

But if type3 loaded late in batch? It may experience fewer door openings? Actually if loaded as fourth, the first 3 loads occurred before it in oven, no effect on it. It may experience unloads of earlier fast parts after. Up to 3 unloads. OK.

Could use conservative margin 100s? Max 210, min 120, margin 90. If we unload at min+30, leaves 80. If delay 54, actual high time at estimated min+30 may be? Need think. If estimate uses actual D10 and model, it accounts delay. It will not reach high_time 150 until actual does. So margin for overbake is from estimated min+30 to max. If estimate accurate, actual high_time also 150. Sensor noise maybe. So no need margin for door delay. Estimation tracks actual. Main error is noise and model uncertainty. Need margins.

Could use D10 filtered; if lag, estimate may lag actual. Use small filter. Or use raw D10 with noise. Need balance.

Maybe we can avoid estimating min high by using elapsed time since load and type? But door losses make elapsed not enough. Use temperature integration.

Need also know when part leaves slot during unload. The job: unload door 6-16, part leaves slot at 13s, reaches rack at 22. X10-X13 slot occupied input: does it clear at 13s? likely. Part temperature at grading when leaves slot. We should freeze high_time when slot becomes empty? Or when robot job started? Spec: graded when part leaves its slot. For unload, part leaves slot at 13s after start. We need record its bake time at that moment. Our program scans every 0.1. If we start unload at t0, at t0+13 slot input X becomes false (maybe). We should update estimate until slot no longer occupied. When Xslot false, if we were tracking part there, finalize high_time. We can also assume at t0+13.0; but using input more reliable. However robot job may have part still in slot until 13; our update should include air during that. At t0+13, slot empty. We can freeze. Need handle if X slot false due? Use state.

For load, part enters slot at? Load job: door open 6-16. When does part enter? Probably at 16? Or during? X10-X13 becomes occupied maybe at end of load (16). We should initialize part temp at 25 when slot becomes occupied. Or when job finished? We can wait for Xslot true. But if load job takes 16, part inside from 16? Door open until 16; maybe part in oven at end. Initialize on slot occupied input true. Its temperature prior to oven? It was at 25. If door open and in oven during 6-16? The part may be in oven while door open? "load opens it from 6 s to 16 s after the start" likely robot moves part into oven; part might enter at end. We can assume starts heating at slot occupied. If it was in oven during door open, it would be cooled by open door? It enters at 25; open door no big. Fine.

Rack: part reaches rack at 22s after unload start. X20-X25 becomes occupied? likely at 22. Pyrometer D4x maybe valid then. We should mark rack occupied when input true. But we need know which rack place we unloaded to; we choose D22. After job, set part in rack at that place. The slot occupied clears at 13, rack place occupies at 22. There is 9s where part in robot. Our tracking can have state robot_unloading. At job completion? D2=2 and X1 false at 22 maybe. But slot input false at 13. For bake grading, finalize at slot false. For rack, initialize when rack input true or at job completion. We can use D2 completion to move to rack. But if X1 false at 22, D2=2. Good. Need track unload job target rack.

Send: from rack place D22 to outfeed, 12s. Rack input clears at end? likely. We can mark sent when Xrack false or D2=3. Outfeed temp must be <=50 by pyrometer at send. We check D4x <= 5000? Since 0.1C, 50C = 5000. Pyrometer noise? Need conservative maybe <=4950? Safety says outfeed only at 50 C or less by pyrometer. If pyrometer reads 50.0, OK? "at 50 C or less (by its pyrometer)" So measured <=50.0. Use D <= 5000 maybe. To be safe with noise, use <=4950 (49.5C). But might delay. Cooling still air; will continue. Use 49.5 or 49? Need ensure not fail due reading exactly 50.1. Safety fail if >50. Use <=4950 (49.5). Good.

Bake temp threshold 180C = 18000 in 0.1C. Part estimate in 0.1C? Use REAL celsius.

Need manage D1 parts remaining. It is input. We can maintain our own sent count? Completion when all sent. Since no explicit completion output, verifier checks plant state? We just need all sent. We can stop when D1? D1 parts still to load, not sent. D1 becomes 0 after all loaded? It says parts still to load, including waiting one. After loaded, D1 decreases. When all sent, D1=0 and no parts. We can detect no active parts. But no need to signal. Program can idle. Need ensure no further jobs.

Need know part type for waiting D0. If X0 true and D0 valid. If D0 0? no waiting. Use D0.

Potential algorithm high-level:
Data structures:
- For oven slots 1..4: inPart BOOL, partType INT, temp REAL (C), highTime REAL (s), loadSeq? Maybe not.
- For rack places 1..6: inPart BOOL, partType INT (not needed), maybe temp not needed, use D40-D45 for send.
- Robot state: IDLE, START? We can start job if not X1. Need one-scan pulse. Use M bits? We can use D registers or internal variables in PROGRAM. Supported VAR internal. We can use arrays of REAL, INT, BOOL. Need initial values. All outputs keep; internal variables reset at start? Probably program initialized. We can use VAR ... END_VAR with initial? Supported. Need keep between scans. Use PROGRAM maybe with VAR. We can define arrays size [1..4] etc.

Pseudo:
PROGRAM Main
VAR
  ovenIn : ARRAY[1..4] OF BOOL := FALSE;
  ovenType : ARRAY[1..4] OF INT := 1;
  ovenTemp : ARRAY[1..4] OF REAL := 25.0;
  ovenHigh : ARRAY[1..4] OF REAL := 0.0;
  rackIn : ARRAY[1..6] OF BOOL := FALSE;
  rackType : ARRAY[1..6] OF INT := 1;
  airFilter : REAL := 25.0; // start maybe D10
  airInit : BOOL := FALSE;
  robotState : INT := 0; //0 idle, 1 starting load, 2 load in progress, 3 unload, 4 send? Could use D2 and X1.
  activeJob : INT := 0;
  jobSlot : INT := 0; jobRack : INT := 0;
  scanCount : DINT := 0;
END_VAR

But note outputs Y1, D20 etc are devices, can write. Internal variables okay.

At each scan:
- Read D10 to airC REAL := D10 / 100.0. If not airInit, airFilter := airC; airInit := TRUE.
- Smooth: airFilter := airFilter + (airC - airFilter) * (0.1 / T#? filter tau). Could use REAL. Choose filter tau maybe 2s: alpha=0.1/2=0.05. Or 5s alpha=0.02. Need not lag threshold too much. Use 2s. But door transient time constant 60s; 2s fine. Sensor noise 0.5C; filter reduces. If use 2s, noise ~0.14? Good.
- Update oven part temps for slots that are physically occupied? Use X10-X13. But our ovenIn may lag. Need reconcile with inputs. For i=1..4:
   slotOccupied := X10.. based on i.
   If slotOccupied AND NOT ovenIn[i]: // part just entered (load finished)
       ovenIn[i] := TRUE;
       // type? We need know which type loaded into slot. If we started load with waiting type, store pendingLoadType and slot. But if input changes before we process? We can set ovenIn when we decide to load? Better track expected.
   If NOT slotOccupied AND ovenIn[i]: // part left (unload)
       finalize; ovenIn[i] := FALSE;
- But if we set ovenIn when slot occupied, need type. We can maintain pending slot for load. However if multiple? one at a time. When start load, set pendingLoadSlot := D21, pendingLoadType := D0. When Xslot becomes true, assign. Or simpler: set ovenIn[i] immediately when we command load, even if X false for 16s? But update temp while not physically in oven would be wrong. Could have state loaded but not yet in oven? Maybe keep ovenPending. Better:
   - When we decide to load slot s with type t, set robotJob=1, pendingLoadSlot=s, pendingLoadType=t. Do not set ovenIn yet.
   - During scans while X1 true and activeJob=1, if slot becomes occupied (Xs true), set ovenIn[s]=TRUE, type, temp=25, high=0. If it doesn't become true by job end? maybe.
   - If slot already occupied? safety prevents.
- For unload: when decide unload slot s to rack r, set activeJob=2, pendingUnloadSlot=s, pendingUnloadRack=r. The part remains ovenIn until slot input false. When slot input false, finalize highTime and set ovenIn false. But we still need know it's being unloaded to rack until job complete. Could set partRack[r] later. If slot input false before job complete, part in robot. We can store pendingUnloadRack and pendingUnloadType? We know type from ovenType[s] before clearing. Need keep for rack. At job completion (X1 false and D2=2), set rackIn[r]=TRUE. But what if rack input becomes true before X1 false? It says reaches rack at 22, job likely finishes at 22. We can set when rack input true and pending. Use both.
   - Need avoid losing type if ovenIn cleared. Store unloadedType[r] or pending.
- For send: when decide send rack r, activeJob=3, pendingSendRack=r. When job complete or rack input false, set rackIn false.

Need ensure safety checks use physical inputs X, not only internal state. For load: if X0 AND D1>0 AND NOT X1 AND find empty slot (NOT X10..X13) and D0 in 1..3. Also perhaps oven slot not occupied per internal? Use X. Choose slot selection.
For unload: if NOT X1 AND find oven slot occupied (X10..X13) with estimated highTime enough and maybe not too soon, AND find empty rack place (NOT X20..X25). Also ensure not unloading a part that hasn't started? It must be in oven. Use ovenIn.
For send: if NOT X1 AND find rack place occupied (X20..X25) with pyrometer <= threshold.

Need scheduling priorities: Robot one job. We can define decision order each scan when idle (NOT X1 and not waiting for start? We can start immediately). What priority? Need avoid overbake. Priority: unload any part that is at risk (highTime near max) > send cooled part? > load? But robot ops short. Overbake is critical. If a part is ready, unload. If multiple, choose most urgent (highest highTime or closest to max, or oldest). Also send parts to free rack places, because unloading needs empty rack. But if rack full and no send possible, cannot unload. Need send when possible. Loading to fill slots maybe.

Could use state machine:
If X1 (robot busy): do nothing except update temps and monitor slot/rack transitions, maybe finalize.
If not X1:
  1. Check if any oven part must be unloaded now (highTime >= UNLOAD_MIN or highTime >= MAX - SAFETY). If yes, and empty rack exists, start unload. Choose most urgent.
  2. Else if any rack part cooled (D4x <= 50) and rack occupied, start send. Maybe always send to free rack. But if no empty rack? Sending frees. Good.
  3. Else if can load (X0, D1>0, empty slot) start load. Maybe load if empty slots.
  4. Else idle.

But priority of send vs load: If rack has cooled part, send frees place; could load while rack full? No issue if rack not full. But sending before loading may delay loading slightly 12s; negligible. If oven part urgent and rack full, need send first. Our priority unload only if empty rack; if not, send. Good.

What about loading into empty slot while some oven parts not ready? Yes to parallelize. But could loading cause door cooling to parts near min? If a part has highTime near min, adding new part load opens door, could delay min. But load duration 16, door 10. Could it cause overbake? No, cooling reduces highTime. It could delay min, but we can wait. However if part is near max, don't load; unload priority. If part near min but not ready, loading others may delay but not overbake. OK.

But consider fast and slow loaded together. Fast highTime reaches min at 416. We unload it. Good. Slow continues. While loading second/third/fourth parts after slow? If order: type3 first, then type1 second. If we load type1 into empty slot immediately after type3 (16s), door opens while type3 in oven. Type3 just started, temp ~25, no high. OK. If type3 already high and another part waiting? Could be order: slow first, fast later. Fast loads while slow near ready. Door opening may cool slow. Estimation accounts. Fine.

Need slot selection. To minimize door cooling to parts near threshold? Load into which empty slot? All slots same. But maybe choose slot order to make unloading easier? Robot can access any. No difference. Could load next part into lowest empty.

Rack place selection: choose first empty. For send, choose any cooled occupied. To minimize pyrometer? choose coldest maybe.

Need ensure no robot job impossible due internal/physical mismatch. Use X only for occupancy. But need know type for oven part. For unload, if X slot occupied but ovenIn false? Could happen if we missed load? We can recover? Maybe set ovenIn when X true. Need type unknown. But should not. Could if slot occupied from previous after program restart? All start false. We can synchronize.

Need detect robot busy and job completion. We can use X1 and D2. But if we start job with Y1 pulse, X1 may not become true until next scan? Plant reads outputs then moves 0.1s. Sequence: scan: plant writes inputs, program runs, plant reads outputs and moves on 0.1s. If we set Y1 true in scan, plant starts job after? X1 will be true next scan. We need avoid starting another job same scan. We'll set robotBusyInternal? Use X1 only; but after setting Y1, X1 still false in same scan, but after scan plant will set X1 true. Next scan X1 true. We need not issue another because our state activeJob !=0 and X1 maybe false for one scan? Actually after setting Y1, we can set activeJob := job, and maybe Y1 false next scan. On same scan, after setting Y1, we must not evaluate more starts. Use IF X1 OR activeJob <> 0 then no start. But activeJob set. Good.

But if activeJob persists until completion. Need clear when job done. How detect? For load: X1 false and D2=1? But D2 may be 1 from previous. We can use X1 transition. When X1 goes true, job running. When X1 goes false, job finished. Since we only start one at a time, we can clear activeJob when X1 false (and maybe D2 matches). But there is the one-scan after command where X1 false and activeJob set. Need not clear. Use started flag? We can set robotCommanded := TRUE when Y1 pulse. While X1 false but commanded and not started? Wait. Better:
- Y1Pulse state: if Y1Pulse active, set Y1 true, activeJob=job, commandedTRUE, then Y1Pulse false. Next scan, X1 should be true. If X1 false (maybe job refused? unsafe) but we ensured possible. Could wait until X1 true then if D2? But to avoid clearing activeJob before start, use a flag jobStarted? We can set started when X1 true OR D2 equals job? If X1 never true, stuck. But should.
Simpler: Use activeJob and a counter max scans to clear? But no sim. Need robust.

Maybe rely on X1: The plant reads Y1 rising edge and sets X1 true for duration. In the same scan we set Y1 true; X1 input was false at start. Next scan X1 true. We can have activeJob nonzero. If X1 false and activeJob nonzero, check if D2 equals activeJob and maybe started? But at the first scan after command, D2 still old. We could mistakenly clear. Use a flag pulseSent. On scan after pulse, if X1 true, set running. If X1 false and not running, wait a few scans? But job should start immediately. Could set running when X1 true or D2=activeJob? If X1 false and D2=activeJob (if job completed super fast? send 12s not same scan). No.
Use state: 0 idle, 1 waiting start, 2 running. When command: Y1 true one scan, state := 1, activeJob. Next scans:
 IF state=1:
   IF X1 THEN state:=2;
   ELSE
      // maybe already finished? D2=activeJob? But not.
      // To be safe if X1 false and D2=activeJob, treat done? But D2 could equal old. We can record lastD2Before? Hmm.
 If state=2:
   IF NOT X1 THEN state:=0; // finished
This ignores D2. Works if X1 accurately reflects busy. If job duration minimum 12s, no issue. If X1 false for one scan after command? state=1, not clear. Good. If X1 true, running. When X1 false, done. We don't need D2 except maybe to know job type? We have activeJob. But safety rule: D2 last job finished. Could use D2 to detect completion if X1 glitch. But X1 is input robot busy. OK.

Need ensure Y1 output returns false immediately. If Y1 remains true, plant might see no rising edge? It says switch from off to on; maybe if held, still only one start? But to be safe, set true one scan then false. Use Y1 := FALSE at start of scan? Outputs keep; we can assign each scan. Do:
Y1 := FALSE;
... if start: D20:=job; D21:=slot; D22:=rack; Y1 := TRUE; state:=1.
Next scan Y1 false.

But if we set Y1 true and same scan D20 etc. Good.

Need handle D20/D21/D22 values when not used. Keep previous. Safety? Robot reads when Y1 rising. Values must be valid. We set. For send, D21 maybe 0? Spec says D21 oven slot for job (1 to 4). For send, no slot; what value? Need choose. Probably D21 can be 0 or irrelevant. But safety? It says D21 oven slot for the job (1 to 4). For job 3, maybe set D21 := 0? But output INT; plant may ignore. To be safe, set D21 := 0? Or set D21 := 1? If robot expects valid? "slots and places counted from 1" D22 rack place for job (1 to 6). For send, D22 is rack place. D21 unused. Could set D21 := 0. But if verifier checks outputs? It only cares jobs. Setting 0 okay? Maybe D21 should be 1..4 always? The table says D21: Oven slot for the job (1 to 4). For send maybe no oven slot, but to avoid invalid, set D21 := 1? But if job 3, robot doesn't use oven. If it did, 1 might cause confusion? D20=3 overrides. I think set D21 := 0 for send? However "slots and places counted from 1" for jobs: load slot D21, unload slot D21 and rack D22, send rack D22. It doesn't specify D21 for send. Many PLC tasks expect set unused to 0. But if safety check "never start robot job the cell cannot do" maybe only D20 and relevant. To be conservative, set D21 := 1 (valid) and D22 := rack. But if plant checks D21 in 1..4 for all jobs, 0 could fail. Set D21 := 1 for send. For load, D22 maybe 1 (valid) although unused. Set all D21 1..4, D22 1..6 for all jobs to avoid out-of-range. For load D22 := 1. For unload D22 rack. For send D21 := 1. Good.

Need consider refused jobs: If we start a job impossible, fail. We must be absolutely sure. Check X1 false. But what about Y1 pulse while robot busy? X1 false but activeJob state? We prevent. What about slot occupancy changing between check and plant reads? Plant inputs stable during scan? The sequence: plant writes inputs, program runs, plant reads outputs and moves. So no change between check and read. Good.

Need check load: X0 true means waiting part. But if D0=0? unsafe? Use D0 1..3. D1>0. Slot empty X false. Also perhaps oven air not ready? Not safety. We can load anytime. But process: part enters at 25, oven may be cold after door. OK.

Unload: slot occupied X true. But is the part actually baked enough? We check estimate. Rack place empty X false. Also ensure part is not the same as waiting? no. If slot occupied but our ovenIn false due mismatch, could be unsafe process if not enough? We can fallback: don't unload unless ovenIn true and highTime enough. If X true but ovenIn false, maybe we missed; we could initialize with conservative estimate? Better avoid unloading unknown; but if all parts must go, need recover. Let's design synchronization robust.

Synchronization of oven state:
At start, all X false. When we load, we know slot and type. We can set a pendingLoad flag. But if X slot becomes true, set ovenIn. What if X slot true while we are not pending (e.g., initial or missed)? We can try infer type? Not possible. But should not happen. For safety, if X true and no ovenIn, set ovenIn with type=3? Conservative? But process may fail. Better to use internal state as source for ovenIn, and only set when we know. Use X for physical occupancy safety but internal for process. At load start, set ovenIn? Could set ovenIn[s] := TRUE immediately at command, temp=25. But if slot X false for 16s, and we update temp using air, it would heat while not in oven. Not okay. Could delay temp update until X true, but ovenIn true before X. Then safety unload check might see ovenIn true but X false? We can require X true. For load, if we set ovenIn true at command, then when X true, it's already. But temp update should only when X true. That's okay. But if slot becomes occupied at 16, we need know when to start temp update. We can update only if X slot true. So we can set ovenIn true at command, pendingInOven[s] true? Simpler: set ovenIn[s] true at command, but start temp only when X true. However if we set ovenIn true before X, and another part? no. Unload check requires X true. If something wrong and X never true, stuck. But job should.

But if we set ovenIn true at command, and load job door open 6-16; part may not be in oven until 16. Temp remains 25 until X true. Good. Need know load type. We can set ovenType, ovenHigh=0, temp=25. But if the part was in infeed at 25. Good.

When to clear ovenIn? At slot X false during unload. But if we set ovenIn true at command, then during load X false. At load completion X true. Good.

For unload, we know slot. At start, keep ovenIn true. When X false, finalize and set ovenIn false. But what if we start unload and slot X false before we process? At start check X true. After 13s, next scan X false; we clear. Good.

But if we set ovenIn true at load command, and the slot was empty X false, no conflict. If robot load job refused? Safety? It shouldn't. But if X1 never true? not.

Alternative: set ovenIn true only when X true. Need pending. Both fine. Setting at command may cause internal slot occupied while X false; if we choose empty slot using X, no other load. Good.

Need track highTime: Should start counting when part temp >=180. If we set ovenIn at command but X false, no update. When X true, temp update. Good.

But what about part temperature during load door open if part in oven? Suppose part enters at 13 or 16; if X true at 16, no heat before. If actual part in oven during door open, it might be slightly cooled by door? It enters at 25, no issue. If actual X true earlier (e.g., part placed at 13), our temp starts then. Good.

Rack state:
Could set rackIn true at unload command? But rack place not occupied until 22. If set early, safety send might try to send before pyrometer valid. We can require X rack true and D4x valid. But if internal true early, send check also require X true. OK. But if rackIn true early, and X rack false, no send. At job completion, X true. We can set rackIn at command to remember. Need type not needed. If rack place occupied before? safety prevents. If set rackIn true at command, and rack X false, no issue. But if we use rackIn for occupancy in send selection, require X. For freeing, when X false or send complete. If we set rackIn at unload command, then between slot empty and rack occupied, rackIn true but X false. If we choose send based on rackIn only, unsafe; use X. For freeing after send, when X false. Good.

But if rackIn true early, and we check "find empty rack place" for unload using X only, internal doesn't matter. OK.

Could have mismatch if rackIn true but X never true. Stuck; should not.

Need know which rack place unloaded. Store in internal when command. When X rack becomes true, no need change. When send completes and X false, set rackIn false.

But if part is on rack and we don't know its type, not needed for send. For cooling, use D4x. For process, outfeed temp by pyrometer. No need model.

Need track all parts to completion. We can just continue until no X0, no X10-13, no X20-25, D1=0. Then idle. But if internal flags stuck? We can maybe clear based on X.

Need ensure every part baked. For oven parts, we update temp only if ovenIn and X true? If internal true but X false (before load in oven), temp stays 25. Good. If X true and internal false (unexpected), maybe we should initialize with conservative? Could cause missed. Let's add synchronization:
For each slot i:
  xOcc := X10+i.
  IF xOcc THEN
    IF NOT ovenIn[i] THEN
      // unexpected occupancy: assume a part is there. We don't know type. To be safe for min, we can set type=3? But if actually type1, we may delay unload (conservative) but not overbake? If we set type=3 (slow tau) and temp=25, highTime will be delayed, but if actual fast, we might overbake because we don't unload until slow estimate ready. So not safe. Need infer type? Could be last loaded type if pending, else? If unexpected due missed pending, maybe use D0? Hmm.
      // Better to not happen. But to avoid stuck, set type=1? That may unload early and underbake if actual slow. Hard.
      // Could use temperature estimate from D10 since load time unknown. We don't know. So assume internal always in sync.
  ELSE
    IF ovenIn[i] THEN
      // slot became empty: finalize if not already. If we set ovenIn at command, and load not complete? If X false and we just commanded load, don't clear! Need distinguish.
So if set ovenIn at command, clearing on X false would clear immediately. Need use pending load state. Better set ovenIn only when X true. Then clear on X false. Need pending load.

Let's use pending approach:
- pendingLoadSlot, pendingLoadType, pendingLoadValid.
- When start load: set pendingLoadValid true, slot, type. Do not set ovenIn.
- During scan, for slots: if X true and NOT ovenIn[i] and pendingLoadValid and i=pendingLoadSlot: set ovenIn true, type, temp=25, high=0, pendingLoadValid false. If X true and NOT ovenIn and not pending: maybe unexpected; we could set with lastKnown? We'll ignore or set type=1? But should not.
- If X false and ovenIn[i] and NOT (activeJob=1 and pendingLoadValid? no, ovenIn not set before X true): finalize, ovenIn false.
But what if X true for a while, then false due unload; we clear. Good.
What if load job completes but X true; we set. Good.
What if X true but pendingLoadValid false because we cleared at job start? We'll keep pending until X true. If job completes and X true, next scan sets. If X false at completion? no.

But we need update temp for oven parts. If ovenIn true, X should be true. If X false (maybe just cleared), no.

For unload: We need know part type/temp when slot clears. We can finalize before clearing. If highTime not recorded? We have.

Potential issue: We set ovenIn only when X true. But during the 13s of unload after part leaves slot, X false. We clear. Good. But if we start unload at time t, and in same scan after command X true. Next scans X true until t+13. At t+13 scan, X false; we finalize. The part's highTime should count until t+13. Our update in that scan: We read inputs at start: X false. If we update temps before checking transitions, we might miss the last 0.1s. The scan period is 0.1; at t+13, plant writes X false (part left at beginning of scan?). The part was in oven during previous scan interval. It should not count from t+13 to t+13.1. So if X false, we should not update, just finalize based on previous. Good. If we need count the interval from t+12.9 to t+13, that was done previous scan when X true. OK.

Similarly load: At t+16 X true; part enters at beginning? It should heat from t+16 onward. We set temp=25 and maybe do not update in same scan? If we update after setting with dt, it would count 0.1s from t+16 to t+16.1, OK. The part was in oven at end of previous? maybe not. Fine.

Need robot state and pending flags with X transitions.

Alternative: Use timers for job durations instead of X? But X reliable.

Need use D2? Maybe to know last job finished for slot/rack transitions? Could use X only. But for load, X slot true indicates part in slot. For unload, X rack true indicates part on rack. Good. D2 maybe not needed except maybe to clear pending if X glitch. But we can use D2 to confirm job type completed and set states. But X sufficient.

However, there is subtlety: X10-X13 slot occupied: During load, slot may become occupied before door fully closed? The part in slot. For unload, slot clears at 13, rack at 22. X1 busy until 22. Good.

Need decide when to start unload relative to rack occupancy. If rack full, send first. But what if an oven part is about to overbake and rack full, and no rack part cooled enough to send? Need send as soon as possible. If rack part still >50, cannot send until cooled. Could be overbake? Need ensure schedule prevents rack full at critical times. We have 6 rack places, 4 slots. We can unload up to 4 parts before rack full. Sends take 12s; parts cool. If an oven part near overbake, rack should have empty. Our priority: if no empty rack, send cooled parts. If none cooled, we are stuck. Need avoid by not unloading when rack full? But if rack full, we shouldn't have unloading? We can ensure before unloading a part, rack not full; but after unloading, rack may become full. Need keep at least one empty for urgent? With 6 places and 4 slots, max 4 in oven + 6 rack =10. 12 parts. If we load 4, unload as they ready, rack accumulates. If sends slower than unloads, rack could fill. But send takes 12s, cooling time maybe longer. Need ensure at least one empty rack when oven part urgent. If rack full and none cooled, overbake risk. Could choose not to unload until there is empty rack, but if rack full, robot can send (if cooled) to free. If none cooled, maybe wait; oven part may overbake. Need design cooling/send to prevent. Maybe use outfeed threshold 50; how long to cool from maybe 100-180C? "Parts cool in still air." No exact time constant. Pyrometer measured. Could take minutes. If rack fills with hot parts, no empty for next. But 6 places > 4 slots, so if we never have >4 unloading? Let's see: Load 4 parts. As they finish, unload to rack. If all 4 finish at similar time, rack gets 4, still 2 empty. If more loaded before those sent, could rack get >4? Max concurrent oven 4, rack 6. If we load next before previous sent, rack can accumulate. Worst 12 parts: load 4, then as soon as one unloads, load another, rack accumulates. If sends not keeping up, rack could reach 6 while 4 oven. Need avoid? Could limit loading when rack almost full? But time limit? 12 parts, 6 rack. If send rate limited by cooling, maybe need keep oven occupied. But 2h likely enough. Need manage rack: don't load if no empty rack? But load doesn't require rack. However future unload needs rack. To be safe, maintain at least one empty rack place before loading if any oven parts will need unload? But if no empty rack and no cooled part to send, maybe don't load. But if oven parts not yet ready, could wait. Need ensure no overbake.

Maybe use all 4 slots and unload to rack; send as soon as <=50. Since outfeed always accepts, send rate 12s per part, max 5 parts/h? 12s robot + cooling. Cooling may be bottleneck. But 12 parts in 2h: need average send cycle 600s? Actually 12 parts * 12s robot =144s, cooling can overlap. If cooling time to 50 is say <10 min, OK. No given. "Parts cool in still air." Could be slow? But pyrometer allows wait. 2h enough for sensible schedule. We need not model cooling except check.

To avoid rack full blocking urgent unload, we can reserve one empty rack place for oven parts. That means max 5 rack occupied. With 4 slots, total 9. For 12 parts, if send rate slow, may idle. But 2h likely OK. Need decide. If we reserve empty, unload always possible. How to implement: When choosing to load, if empty rack places count <=1, maybe don't load unless no oven parts? But if an oven part becomes urgent, we need empty. Reserving one ensures. But what if all 6 rack occupied due previous? We should have prevented. If already full, can only send. Could also unload to any empty; if count 0 no. To be safe, before start load, require empty rack places >= 1? Actually if no oven parts currently ready, loading could lead to needing rack later. Reserve at least 1 empty rack at all times while there are oven parts or parts to load. But if rack full, cannot load. If no oven parts and rack full, send. This may slow but safe.

But is 2h enough with reserve? 12 parts, max cooling? Unknown. If cooling to 50 takes long, reserving may idle. But probably cooling is quick enough. Need infer from process: parts baked ~180C, cool in still air to 50. Maybe time constant? Not given. Could be 600s? 12 parts * 600 =7200, too tight if serial. But rack 6 parallel. If cooling 600s, load batch 4, unload 4 over time, rack 4 cooling, send one by one. With 6 places, OK. Reserve 1 -> max 5 rack, still OK. If cooling 1000s, 12 parts maybe still? 4 parallel cooling, send 12*12 + 3*1000 =3144s. OK. Reserve fine.

Could also choose send priority high to free rack. If multiple rack parts cooled, send coldest.

Need also consider oven door losses when loading while oven empty? If no parts in oven, loading door open irrelevant. If loading while parts in oven, affects them. Could choose to load only when no parts near high? But estimation handles. However loading adds a part that will require unload; if oven already has 4 slots? no.

Need algorithm for unload timing. We need choose threshold. Let's define constants:
TEMP_HIGH := 180.0;
MIN_HIGH_TIME := 120.0;
MAX_HIGH_TIME := 210.0;
UNLOAD_TARGET := 150.0; // min + 30 margin
UNLOAD_EMERGENCY := 190.0; // max - 20? Maybe 200? Need ensure not overbake. If estimate accurate, target 150. Emergency 195. If min not met by emergency? Could unload? Safety fail either under or over. But if estimate says highTime 195 and <120 impossible unless temp just reached? highTime cannot be 195 if <120. So emergency means highTime>=195, min met.
Maybe UNLOAD_EMERGENCY := 195.0 (15s margin). Use target 135? More margin. Let's choose target 135.0, emergency 195.0. That gives 60s margin to max if estimate accurate. Min margin 15s. If estimation noise could cause actual highTime 130 when est 135? Under? Maybe use target 145. Min margin 25, max margin 65. Door/model errors? Use 150. Let's choose 150.0 for normal, 195.0 emergency. But if type3 reaches 180 slowly, highTime increments. OK.

But what if air temperature estimate is low due filtering, causing estimated temp low, highTime delayed, unload later -> overbake. Need filter not too lag. Use raw? Sensor noise 0.5C. We can use a median? Not supported? Could implement moving average with last 5 samples (2s). Use array to compute average? Supported. But simpler low-pass 1s? Alpha 0.1. Noise reduced. Lag 1s. OK. Use airFilter alpha = 0.05 (2s). Maybe too lag for drop? Part time constant 150+; 2s lag small. Use 1s alpha=0.1. Good.

Could also use raw D10 for highTime but with hysteresis. Since threshold 180, noise 0.5C =50 units. Part temp estimated could fluctuate. HighTime might increment when actual below. To be safe for min, use hysteresis: start highTime when temp >= 180.5? But for max, if we delay start, actual may be high earlier. Hmm.

We need ensure min: If we require temp >= 180.0, noise may false early. Use 180.5 (18050). Then min time counted only when definitely high. But actual high time may be longer; if we unload when counted 150, actual >=150. Good. For max, if actual high but estimate not counting due 180.5, highTime may undercount, delaying unload -> overbake. But near 180, part temperature rises; if estimate fluctuates around 180, maybe not count. Could use hysteresis: once temp >=180.5 set flag highLatched; count while temp >=180.0? Or count while temp >=180.0 after latched. For min, latch at 180.5 ensures we don't start counting on noise below? Actually noise above 180.5 when actual 179.5? Sensor noise 0.5, part estimate maybe. Use 181? That delays min. Max risk if actual stays 180.3, estimate not count, highTime 0, but max not at risk (underbake). If actual above 180, estimate likely above. We can use simple threshold 180.0 with filtered air.

Maybe track highTime using part temperature estimate and a small hysteresis:
- If NOT highFlag and temp >= 180.5 THEN highFlag := TRUE;
- If highFlag and temp < 179.5 THEN highFlag := FALSE? But bake time counts while temp at 180 or more, not cumulative with hysteresis? If temp dips below 180, time at >=180 stops. If dip small due noise, actual may still >=180. Use hysteresis to avoid false dips: highFlag remains true if temp >=179.5, false if <179.0. Then count when highFlag true. This may count some time when actual just below 180 (up to 179.5). For min, conservative (counts more) -> may unload early relative actual. But dip likely noise. For max, counts more -> unload earlier, safer. Good. Use latch at 180.5, hold until 179.0. Then highTime increments when highFlag. This ensures we don't count tiny noise before actual high? Latch 180.5 may delay start by ~0.5C; heating rate type1 0.1C/s? At 180, rate (205-180)/150=0.167C/s, so 0.5C =3s. Min margin 30s, OK. Type3 rate 0.065, 7.7s. OK.

But if door cooling causes actual temp 179.5, latch may remain false; no count. OK.

Need highTime increment by 0.1 when highFlag true. Use REAL.

When to unload: if highTime >= 150.0 AND maybe highFlag true? If part temp has dropped below threshold, highTime accumulated; can unload. If highTime>=150 but temp low, under? It has enough. Unload. If highTime near max but highFlag false, still unload if >=195.

Could also predict using elapsed time since load as backup. For type known, even if estimate stuck, can compute nominal. But not necessary.

Need consider part temperature after door openings: first-order lag with tau. We integrate using airFilter. But during unload, part is removed at 13s; our ovenIn remains true until X false. Air temperature during door open drops. We integrate. Good.

Need update all oven parts each scan. dt = 0.1. tau based on type:
 tau := 150.0 / 250.0 / 400.0.
 temp := temp + (airFilter - temp) * (0.1 / tau).
 highFlag logic.
 highTime += 0.1 if highFlag.

But if oven air temperature D10 is noisy and we filter, the part model should use actual air, not filtered? Filtering smooths noise; OK.

Need initial airFilter. At start, D10 maybe 205? Everything starts 0? Inputs? Plant writes inputs each scan; D10 likely actual. At first scan D10 maybe 20500. We can initialize airFilter := D10/100.0 if D10<>0 else 25. Use firstScan flag.

Need use REAL for temps. D registers DINT but D10 INT 0.1C. Convert REAL := REAL(D10) / 100.0. D10 may be DINT? Input type DINT? I/O map says DINT data registers, D0 INT? It says D<n> data registers (DINT). But I/O map D0 INT. We can treat as DINT. Conversion.

Need output D20 etc are DINT? Write INT constants. OK.

Need arrays and functions. User-defined not supported. We can use FOR loops.

Need avoid unbounded loops. Use FOR 1..4, 1..6.

Need maybe use CASE for type.

Let's design variables in detail.

PROGRAM THM_O02
VAR
  // constants
  dt : REAL := 0.1;
  // oven slot state
  ovenIn : ARRAY[1..4] OF BOOL := FALSE;
  ovenType : ARRAY[1..4] OF INT := 1;
  ovenTemp : ARRAY[1..4] OF REAL := 25.0;
  ovenHighTime : ARRAY[1..4] OF REAL := 0.0;
  ovenHighFlag : ARRAY[1..4] OF BOOL := FALSE;
  // pending load
  pendingLoad : BOOL := FALSE;
  pendingLoadSlot : INT := 0;
  pendingLoadType : INT := 1;
  // rack state
  rackIn : ARRAY[1..6] OF BOOL := FALSE;
  pendingUnload : BOOL := FALSE;
  pendingUnloadSlot : INT := 0;
  pendingUnloadRack : INT := 0;
  pendingSend : BOOL := FALSE;
  pendingSendRack : INT := 0;
  // robot
  robotState : INT := 0; // 0 idle, 1 waiting start, 2 running
  activeJob : INT := 0;
  // air filter
  airFilter : REAL := 25.0;
  airInit : BOOL := FALSE;
  // selection
  selSlot : INT := 0;
  selRack : INT := 0;
  urgentSlot : INT := 0;
  emptyRackCount : INT := 0;
  tempC : REAL;
  airC : REAL;
  tau : REAL;
  i : INT;
  j : INT;
  maxHighTime : REAL;
  bestSlot : INT;
  // maybe job command flags
  y1Pulse : BOOL := FALSE;
END_VAR

But VAR initial values with arrays? Supported with initial values. We can set initial.

Need maybe use M bits? Not necessary.

Logic structure:
1. Y1 := FALSE;
2. Read air, filter.
3. Update oven states and temps, handle transitions (load entry, unload exit).
4. Update rack states? Handle transitions for unload arrival and send exit.
5. Robot state machine: if robotState=1 and X1 then robotState=2; if robotState=2 and NOT X1 then finish job. But need finish actions based on activeJob:
   - For load: if X slot true? Should have set when X true. If not, maybe set now if X true. If X false? job failed? We can clear pending. But not happen.
   - For unload: when slot X false, we already finalized. When rack X true, set rackIn. At finish, if rackIn not true, set.
   - For send: when rack X false, set rackIn false. At finish, ensure.
But we can handle transitions independent of robotState.

Maybe order:
- First, handle robot completion based on X1 before updating? Inputs at scan. If X1 false and robotState=2, job finished during previous interval. Need apply final state. But transitions X slot/rack may already reflect. We can use current X to finalize.

Detailed state handling:

Robot state:
IF robotState = 1 THEN
  IF X1 THEN robotState := 2;
  ELSE
    // maybe if D2 = activeJob? job already finished? But not. Could if job duration < scan? no.
END_IF;
IF robotState = 2 AND NOT X1 THEN
  // job finished
  CASE activeJob OF
    1:
      // ensure load registered
      IF X10.. based pendingLoadSlot THEN set ovenIn if not
      ELSE maybe pendingLoadSlot X false; do nothing.
      pendingLoad := FALSE;
    2:
      // ensure rack registered
      IF X20.. pendingUnloadRack THEN rackIn[rack] := TRUE;
      // oven should already cleared when X false; if not and X false? clear
      pendingUnload := FALSE;
    3:
      // ensure rack cleared
      rackIn[pendingSendRack] := FALSE;
      pendingSend := FALSE;
  END_CASE;
  robotState := 0;
  activeJob := 0;
END_IF;

But if robotState=2 and X1 false, and for unload, slot X false already, we may have finalized in transition step. If transition step before robot completion clears ovenIn, OK. Need avoid double. Use flags.

Maybe simpler: Use X1 and activeJob only to prevent starts; don't use robotState for finalization. Handle transitions based on X and pending flags. When X1 false and activeJob set, clear pending after transitions? But if we clear activeJob immediately on same scan when X1 false, transitions using current X already. OK.

Could do:
IF activeJob <> 0 AND NOT X1 THEN
  // job completed (except one-scan after command)
  IF robotState = 1 THEN
     // maybe job already done? ignore
  ELSE
     finalize based on activeJob using current X;
     activeJob := 0;
     robotState := 0;
  END_IF;
ELSE
  IF activeJob <> 0 AND X1 AND robotState = 1 THEN robotState := 2;
END_IF;

But need not start new job in same scan. We'll use canStart := (X1 = FALSE) AND (activeJob = 0). But if we just set activeJob in start, canStart false subsequent logic? We'll structure.

Maybe use a local `robotAvailable` computed at beginning: `robotAvailable := NOT X1 AND activeJob = 0;` But after start activeJob set. Use if.

Pseudo main:
Y1 := FALSE;
// air update
// update oven part temperatures for all i where ovenIn[i]
// but transitions before update? If slot just became occupied, need set before update. So handle transitions first.

Transition handling:
// Load entry
IF pendingLoad AND (X10 for slot) THEN
   IF NOT ovenIn[slot] THEN
      ovenIn[slot] := TRUE; ovenType[slot] := pendingLoadType; ovenTemp[slot] := 25.0; ovenHighTime[slot] := 0.0; ovenHighFlag[slot] := FALSE;
   END_IF;
   pendingLoad := FALSE;
END_IF;
// If load job finished but X not true? Could clear pending to avoid stuck:
IF activeJob=1 AND robotState=2 AND NOT X1 AND NOT Xslot THEN pendingLoad := FALSE; ovenIn maybe false.

// Unload exit: for each occupied internal oven slot, if X false:
FOR i=1..4:
  IF ovenIn[i] AND NOT slotX(i) THEN
     // part left; finalize (no action needed, just clear)
     ovenIn[i] := FALSE;
     ovenHighFlag[i] := FALSE;
     // If this was pendingUnloadSlot, maybe keep type? not needed.
  END_IF;
END_FOR;

But if we set ovenIn only when X true, then during load before X true ovenIn false. Good.

// Unload arrival to rack:
IF pendingUnload AND rackX(pendingUnloadRack) THEN
   rackIn[pendingUnloadRack] := TRUE;
   pendingUnload := FALSE;
END_IF;
// If unload job finished but rack X not true? maybe set anyway? At finish, if X false but job done, part should be on rack; maybe X true. If not, set rackIn to keep internal? But send requires X. Could set and wait. At job finish:
IF activeJob=2 AND NOT X1 AND robotState=2 THEN
   IF NOT rackIn[rack] THEN rackIn[rack] := TRUE; // even if X false, to track
   pendingUnload := FALSE;
END_IF;

// Send exit:
FOR r=1..6:
  IF rackIn[r] AND NOT rackX(r) THEN
     rackIn[r] := FALSE;
  END_IF;
END_FOR;
// If send job finished, ensure clear.

But for send, if rackIn set when rackX true, then when X false clear. Good.

However, if we set rackIn TRUE at unload arrival based on X true, and then send command, pendingSend. When send finishes X false, clear. Good.

Need be careful: For unload, rackIn may be set before X true if we set at job finish? We'll only set when X true or at finish. If set at finish and X false, then send exit loop will clear immediately (because rackIn and NOT X), bad. So at finish, only set if X true? If X false due glitch, maybe don't. But should X true. Use X true.

For send, if rackIn true and X false, clear. Good.

Robot completion clear activeJob. Need ensure pending flags cleared.

Now start decisions. We can compute canStart := NOT X1 AND activeJob = 0 AND robotState = 0. But if we just finished in this scan, can start another in same scan? Plant: after program runs, plant reads outputs and moves. If robot finished in previous interval, X1 false this scan. Can start new job this scan; plant will start after. OK.

We need set Y1 in same scan as decision. If multiple decisions, only one. Use IF canStart THEN ... priority.

But if canStart false, no start.

Need selection functions.

Find empty rack count:
emptyRackCount := 0; firstEmptyRack := 0;
FOR r=1..6:
  IF NOT rackX(r) THEN
    emptyRackCount += 1;
    IF firstEmptyRack=0 THEN firstEmptyRack := r;
  END_IF;
END_FOR;

Find oven urgent slot:
We want unload if any ovenIn with highTime >= UNLOAD_TARGET or >= EMERGENCY. But also if highTime >= MIN? Use target.
Choose slot with maximum highTime among those eligible. Also maybe if highTime >= 120 but no empty rack? no.
Eligible := ovenIn[i] AND slotX(i) AND ovenHighTime[i] >= UNLOAD_TARGET.
Also emergency if ovenHighTime[i] >= EMERGENCY.
Actually target covers. Use MAX.
But what if highTime < target but maxHighTime will exceed max if no empty rack? We can't unload without rack. If rack empty, target. If no rack, send.
Could also unload if highTime >= 120 and there is empty rack and robot idle, to prevent accumulation? Target 150. OK.

But consider a part that is type1, highTime reaches 150 at 446s. It unloads. Good. If we wait until 150, overbake margin 60. If estimation error +10, OK.

Emergency: if highTime >= 195.0, unload even if? still needs empty rack. If no empty rack, impossible. But should not.

Could there be multiple eligible; choose highest highTime. If one emergency, choose it.

Start unload:
IF canStart AND emptyRackCount > 0 AND urgentSlot <> 0 THEN
   D20 := 2; D21 := urgentSlot; D22 := firstEmptyRack; Y1 := TRUE;
   activeJob := 2; robotState := 1;
   pendingUnload := TRUE; pendingUnloadSlot := urgentSlot; pendingUnloadRack := firstEmptyRack;
   // Do not clear ovenIn yet.
   RETURN? In ST, we can use RETURN to skip further starts. But we are in IF; can use ELSIF.
END_IF;

Need not start unload if slot not physically occupied? ovenIn true implies should. Use slotX.

Send selection:
Find rack place occupied X true, rackIn true, and D4x <= 5000? Choose coldest? We can choose first. But to maximize cooling, maybe choose one with lowest pyrometer. Implement loop find bestTemp. Since D4x are inputs. Use tempVal := D40/100.0. If occupied and rackIn. If not initialized best, set. If tempVal < bestTemp, choose. Also maybe if D4x <= 4950. Use threshold.
Start send if canStart AND sendRack <> 0:
   D20 := 3; D21 := 1; D22 := sendRack; Y1 := TRUE;
   activeJob := 3; robotState := 1;
   pendingSend := TRUE; pendingSendRack := sendRack;
   // Don't clear rackIn yet.

Load selection:
Can load if X0 AND D1 > 0 AND D0 1..3 AND NOT X1 AND activeJob=0 AND empty slot. Also maybe require emptyRackCount >= 1 (reserve) OR no oven parts? Need decide.
Find empty slot: for i=1..4 if NOT X10.. choose first.
Require pendingLoad false? activeJob 0.
Should we load if emptyRackCount = 0? No, to reserve. But what if emptyRackCount=0 and no send possible? We should not load. If emptyRackCount=0, canStart may send if cooled. If no cooled, idle. Good.
Should require emptyRackCount >= 1 or maybe >=2? With 4 slots, if rack has 6, one empty enough for next unload. But if we load 4 and 4 unloads occur before sends, need 4 empty. We may load sequentially: load 4, then as one unloads, load another if empty rack. If rack count max 5 with reserve 1, can hold 5 rack. Suppose 4 in oven, rack 5? But max oven 4, if rack 5 and load? Need empty slot? If rack 5, empty slot maybe 0? Not. Let's simulate: Start load 4, rack 0. Unload one -> rack 1, oven 3. Can load one if empty slot and rack count 1 (>=1) -> oven4 rack1. Unload one -> rack2 oven3, load -> rack2? Actually load makes rack2 oven4. Continue: rack increases each unload/load pair. If send not happening, rack can reach 5 while oven4? Sequence: after k cycles, rack k, oven 4. Can load if oven empty and rack<6 (reserve). When rack=5, oven4 no empty slot, cannot load. So max rack 5. Good. If some oven parts unload without load (oven<4), rack can be 5 and oven3, then load? empty slot yes, rack count 5, reserve 1? emptyRackCount=1, we allow load (>=1) -> rack5 oven4. Then if one unloads, rack6 oven3, no empty rack. We stop loading. If urgent needs rack, none. But there may be no cooled part to send; overbake risk. To avoid, require emptyRackCount >= 2 before loading? Then max rack 4. With 4 slots, total 8. For 12 parts, maybe OK. If rack max 4, need send more often. 2h likely. Reserve 2 safer for urgent. But if cooling slow, max 4 may bottleneck. 6 places available; using max 5 probably OK. The risk of rack full with 5 and no empty after next unload. But with 5, after unload it becomes 6. If that part is not cooled, no send. But there are at most 4 in oven. Could urgent need rack while rack full. To prevent, require emptyRackCount >= 2 for loading, so rack max 4? Let's think: If emptyRackCount >=2 means occupied <=4. When load, rack unchanged. Unload can make occupied +1. If before unload occupied <=4, after <=5. Then empty >=1. Good. So with threshold >=2, after any unload there is at least one empty. Actually if occupied=4 before unload, after=5 empty=1. OK. So reserve one empty after unload. If we require >=2 before load, max occupied 4. That seems safe. If occupied=4, no empty slot? maybe load not possible if oven full. But could be oven not full, load while rack 4 -> oven increases. Then unload -> rack5 empty1. Still OK. So max rack 5. Good. If occupied=5, empty=1, we do not load. So max rack 5. That's same as before? Previously require >=1 allowed load when occupied5 -> rack5 oven? Then unload -> rack6. So require >=2 prevents rack6. Max rack5 and always empty at least1 after unload? If occupied5 and no load, unload? occupied5 can only happen after unload; then empty1. We won't load until send frees. Good. So require emptyRackCount >= 2 before load to ensure never full. Let's adopt: load only if emptyRackCount >= 2. Is 2h enough? Likely. It limits concurrent rack to 4 before load, but can be 5 after unload. Good.

But what if there are no oven parts and rack 5, infeed part waiting, empty slot 4, emptyRack=1. We won't load until a rack part sends. This may idle, but safe. Could cause time limit if cooling slow. But 2h enough? 12 parts. If cooling very slow, maybe. But "enough for any sensible schedule"; reserving 1 empty seems sensible. Could use >=1 and hope no full. But safety critical. I'd choose >=2 to guarantee empty rack for unload. However if there is an oven part already in oven and rack5, empty1, we don't load, but oven part may be urgent and needs rack? There is empty1, OK. If rack6 shouldn't happen. Good.

But what if all 6 rack occupied due initial? No. We can recover by sending.

Could also require if any oven part has highTime > 100, don't load? Because loading door cools and might delay. But not necessary.

Need consider process min: If we delay loading due rack reserve, parts wait in infeed. No issue. But time limit maybe. We can optimize by sending as soon as cooled.

Need send threshold: D4x <= 5000? Use 4950. If no part <=4950, wait. Could cause rack full if part hovers at 50.1. But it will cool below. Use 5000? Safety says by pyrometer at 50 or less. If pyrometer noise, use 4900 (49C) safer but may delay. Use 4950 (49.5C) compromise. If part is exactly 50.0, not sent, but it will drop. OK.

Need maybe send if D4x <= 5000 to avoid fail due threshold? If pyrometer reads 50.1, sending fails. Use 4950. Good.

Bake thresholds: Need use part estimate. But we don't measure part temp. Could the grader's part temperature model uses exact oven air, not D10 noise? D10 sensor noise 0.5C. Our estimate based on noisy D10. Need margins. Use highTime target 160? Let's evaluate margins.

Actual high time min 120 max 210. If we unload when estimated highTime 150. Estimation error could be due air noise and filter. Part temp error maybe air noise * (1-exp) integrated. Air noise 0.5C random. Part temp response low-pass, so part temp noise smaller ~0.5/sqrt(tau/dt)? Actually high. Maybe <0.1C. HighTime error maybe seconds. 30s margin enough. Door losses modeled. Use target 150. Emergency 195.

But what if filter lags during rapid air drop, overestimates air, overestimates part temp, highTime counts early. Lag 1s during 10s drop 30C: filter lags maybe 5C? Part temp effect small. Could count few seconds early. 30s margin.

Could use raw D10 but with median? Not needed.

Need ensure highTime not overcount due highFlag hysteresis. Latch 180.5, hold 179.0. It may count when actual 179.2 for maybe a few seconds. Min margin 30s. OK.

Could use target 160 for more min safety, max margin 50. 50s enough? If estimation error >50? unlikely. Use 160. Emergency 195. Min margin 40. Max margin 35. If overestimate by 35, fail. Use 150 gives 60. Which is better? Need min underbake more likely due estimation lag? If we delay unload, overbake. So max margin more critical. Use 145? min margin 25. Sensor error maybe <10. 150 good.

Maybe use dynamic: unload when highTime >= MIN_HIGH_TIME + 20 AND (highTime < MAX - 50). If highTime reaches MAX - 40, emergency. Let's set TARGET := 145.0? Hmm.

Let's compute nominal highTime start: Type3 with many door losses might have estimate delayed. If we wait 150, fine. If estimate overestimates by 20, actual 130, OK. If overestimates by 40, actual 110 underbake. Is 40 possible? Air filter noise 0.5C, highFlag latch. Maybe not. Use 160 to be safer min, but max margin 50. Overestimate 50? less likely. I'd choose 150 as balance.

Could also use a "confidence" based on temp: only unload if ovenTemp >= 175? If highTime 150 but temp low due cooling, it has highTime accumulated; OK. If temp low, no overbake risk? But max highTime could be close. If highTime 150 and temp low, unload safe. If temp high, also. No issue.

Need maybe track total time at high using actual part temp threshold, not highFlag. If door cooling drops temp below 180 for long, highTime stops. Good.

Potential problem: The part temperature inside oven is not measured, but the oven air temperature D10 has sensor noise. The part type time constants exact? Yes. But initial temperature 25. We assume. Door open air model unknown but D10 gives. Good.

Need consider that oven controller heats at most 0.6C/s. If we use D10 to update part, it reflects actual air including reheat. Good.

Need consider that when door open for loading, the new part may be in oven before slot X true? If X true maybe at 16. Good.

Need consider that during unload, part leaves slot at 13, but X slot false at 13. We finalize. However our highTime may have counted the scan where X true at t+12.9? OK.

Need maybe record highTime at slot empty, not at job completion. Good.

Need verify safety: "unloading an empty slot or onto an occupied place". We check X slot occupied and rack empty. But what if slot occupied by a part that is not ready? Process rule, not safety? It says process rules graded same way; any breach fails. So we must ensure bake window. Our check.

"loading with no waiting part or into an occupied slot" check X0 and slot empty. Also D0? If X0 true but D0=0? no waiting? Use D0 valid.

"sending from an empty place" check X rack occupied. Also pyrometer.

"starting while robot busy" check X1 false and activeJob 0.

What about D1 parts still to load: If D1>0 but X0 false, no waiting part. We don't load. If X0 true but D1=0? inconsistent; don't load. Use D1>0.

Need maybe wait for X0 to become true. Good.

Need completion: all parts sent. Our program idles when no jobs. But if D1 still >0 and X0 false? Maybe infeed not yet delivered? Spec: X0 waiting; D1 including waiting one. If D1>0, X0 should true. If not, program waits. OK.

Need ensure outputs D20/D21/D22 not left as invalid causing robot to misread if Y1 false? It only starts on rising edge. Values between not matter. But set defaults maybe 0 at start? Not necessary. Could initialize D20:=0; D21:=0; D22:=0? Outputs keep; we can write at start. But if D21=0 and Y1 pulse? We set before. Good.

Need ST syntax. IEC 61131-3: PROGRAM ... END_PROGRAM. VAR ... END_VAR. Comments? OK. Need one code block.

Need use named inputs for function blocks? We don't need. No user functions.

Need use DINT for D registers? In ST, X0, Y1, D20 are devices. Can assign D20 := 2; D20 is DINT. OK. D0 is DINT? I/O map says INT but devices DINT. Use DINT.

Need use BOOL conversions: NOT X1.

Need select input by loop. ST doesn't have arrays of devices directly. Need CASE or IF. We'll create helper? User functions not supported. Use IF/CASE in loops.

For slot X:
FUNCTION? Not allowed. We can inline:
CASE i OF
  1: slotOcc := X10;
  2: slotOcc := X11;
  3: slotOcc := X12;
  4: slotOcc := X13;
END_CASE;
Similarly rack:
CASE r OF 1: rackOcc := X20; ... END_CASE;
Pyrometer:
CASE r OF 1: pyro := D40; ... END_CASE;

Need use arrays indexed by i. OK.

Need be careful with variable shadowing. Use local variables in VAR. ST allows local variables in program. We'll declare all at top. Cannot declare inside IF? IEC 61131-3 allows VAR in FUNCTION_BLOCK/PROGRAM only? User-defined not, but maybe local? Safer all top.

Need use EXIT/RETURN? We can use RETURN after start to skip rest. In PROGRAM, RETURN exits. OK. But if we use RETURN inside IF, it exits program scan. Good. Or use ELSIF.

Need ensure no division by zero. tau set 150 etc.

Need use REAL_TO_INT? Maybe not. D1 is DINT; compare D1 > 0. D0 1..3. D4x DINT.

Need use TIME? Not needed.

Potential issue: REAL arithmetic with integer constants: 0.1 / tau where tau REAL. OK.

Need maybe use LIMIT? no.

Let's outline full code.

PROGRAM THM_O02
VAR
  // internal
  ovenIn : ARRAY[1..4] OF BOOL := FALSE;
  ovenType : ARRAY[1..4] OF INT := 1;
  ovenTemp : ARRAY[1..4] OF REAL := 25.0;
  ovenHighTime : ARRAY[1..4] OF REAL := 0.0;
  ovenHighFlag : ARRAY[1..4] OF BOOL := FALSE;
  rackIn : ARRAY[1..6] OF BOOL := FALSE;
  pendingLoad : BOOL := FALSE;
  pendingLoadSlot : INT := 0;
  pendingLoadType : INT := 1;
  pendingUnload : BOOL := FALSE;
  pendingUnloadSlot : INT := 0;
  pendingUnloadRack : INT := 0;
  pendingSend : BOOL := FALSE;
  pendingSendRack : INT := 0;
  robotState : INT := 0;
  activeJob : INT := 0;
  airFilter : REAL := 25.0;
  airInit : BOOL := FALSE;
  // locals
  i : INT := 0;
  r : INT := 0;
  slotOcc : BOOL := FALSE;
  rackOcc : BOOL := FALSE;
  pyroD : DINT := 0;
  tempC : REAL := 0.0;
  airC : REAL := 0.0;
  tau : REAL := 150.0;
  alpha : REAL := 0.1;
  emptyRackCount : INT := 0;
  firstEmptyRack : INT := 0;
  urgentSlot : INT := 0;
  bestHigh : REAL := 0.0;
  emptySlot : INT := 0;
  sendRack : INT := 0;
  bestPyro : REAL := 1000.0;
  canStart : BOOL := FALSE;
  unloadDue : BOOL := FALSE;
  loadDue : BOOL := FALSE;
END_VAR

// At each scan
Y1 := FALSE;

// Air filter
airC := REAL(D10) / 100.0;
IF NOT airInit THEN
  airFilter := airC;
  airInit := TRUE;
END_IF;
alpha := 0.1 / 2.0; // 2s? maybe 0.05
// if airC is implausible? D10 0? If D10=0 maybe sensor? Could keep.
airFilter := airFilter + (airC - airFilter) * alpha;

// Robot state update? Need before transitions? Let's do after transitions? We'll handle activeJob.

// pending load entry
IF pendingLoad THEN
  CASE pendingLoadSlot OF
    1: slotOcc := X10;
    2: slotOcc := X11;
    3: slotOcc := X12;
    4: slotOcc := X13;
    ELSE: slotOcc := FALSE;
  END_CASE;
  IF slotOcc THEN
    IF NOT ovenIn[pendingLoadSlot] THEN
      ovenIn[pendingLoadSlot] := TRUE;
      ovenType[pendingLoadSlot] := pendingLoadType;
      ovenTemp[pendingLoadSlot] := 25.0;
      ovenHighTime[pendingLoadSlot] := 0.0;
      ovenHighFlag[pendingLoadSlot] := FALSE;
    END_IF;
    pendingLoad := FALSE;
  END_IF;
END_IF;

// clear pending load if robot done and no slot occ?
IF activeJob = 1 AND robotState = 2 AND NOT X1 THEN
  // job finished; if slot not occupied, clear pending
  IF pendingLoad THEN
    CASE pendingLoadSlot OF ... slotOcc
    END_CASE;
    IF NOT slotOcc THEN pendingLoad := FALSE; END_IF;
  END_IF;
END_IF;

But robotState may still be 1 on completion if X1 never true? no. We'll manage robot state later. Maybe not needed.

// Unload slot exit: clear ovenIn when physical slot empty
FOR i := 1 TO 4 DO
  CASE i OF
    1: slotOcc := X10;
    2: slotOcc := X11;
    3: slotOcc := X12;
    4: slotOcc := X13;
  END_CASE;
  IF ovenIn[i] AND NOT slotOcc THEN
    ovenIn[i] := FALSE;
    ovenHighFlag[i] := FALSE;
    // ovenHighTime keep? not needed
  END_IF;
END_FOR;

// pending unload arrival
IF pendingUnload THEN
  CASE pendingUnloadRack OF
    1: rackOcc := X20;
    2: rackOcc := X21;
    ...
  END_CASE;
  IF rackOcc THEN
    rackIn[pendingUnloadRack] := TRUE;
    pendingUnload := FALSE;
  END_IF;
END_IF;

// Send exit: clear rackIn when physical rack empty
FOR r := 1 TO 6 DO
  CASE r OF ... rackOcc
  END_CASE;
  IF rackIn[r] AND NOT rackOcc THEN
    rackIn[r] := FALSE;
  END_IF;
END_FOR;

// Robot state and completion
IF robotState = 1 THEN
  IF X1 THEN
    robotState := 2;
  ELSE
    // If job already finished (or never started) but activeJob set, maybe finish if D2=activeJob? To avoid stuck.
    IF D2 = activeJob THEN
      robotState := 0;
      activeJob := 0;
      pendingLoad := FALSE;
      pendingUnload := FALSE;
      pendingSend := FALSE;
    END_IF;
  END_IF;
END_IF;
IF robotState = 2 AND NOT X1 THEN
  // job finished
  CASE activeJob OF
    1:
      pendingLoad := FALSE;
      // If slot occupied, ensure ovenIn set
      IF pendingLoad? false. Maybe check:
      IF (X10 based active? no pendingLoad cleared) Hmm.
    2:
      // ensure rackIn if rack occupied
      IF pendingUnloadRack <> 0 THEN
        CASE pendingUnloadRack OF ... rackOcc
        END_CASE;
        IF rackOcc THEN rackIn[pendingUnloadRack] := TRUE; END_IF;
      END_IF;
      pendingUnload := FALSE;
    3:
      IF pendingSendRack <> 0 THEN rackIn[pendingSendRack] := FALSE; END_IF;
      pendingSend := FALSE;
  END_CASE;
  robotState := 0;
  activeJob := 0;
END_IF;

But note in robotState=1, if D2=activeJob from previous job? Suppose activeJob=1, previous D2=1 from earlier load. robotState=1 just after command, X1 false one scan. D2 may equal 1, so we would clear incorrectly before job starts. Need avoid. Use a flag `jobStarted` or require X1 true to set state 2, and do not clear on D2 in state 1. If X1 false for many scans, maybe stuck. But should start. Could use scan count? Better: In state 1, if X1 true -> state2. If X1 false and D2=activeJob, but D2 could be old. Need distinguish. We can record `d2Before` when command? If D2 unchanged and equals activeJob, could be old. Use `robotWaitScan` counter: wait at most some scans? Since job start should be next scan. If X1 not true after, say, 10 scans (1s), something wrong. But no simulator. Could just wait; if X1 never true, activeJob stuck and no more jobs, fail completion. But if robot busy input doesn't follow? It should. We can trust X1. So state 1: if X1 then state2; else do nothing. No D2. If X1 stays false, stuck, but unsafe? Not plant. OK.

But what if job duration is 0? no.

Need maybe if X1 false and state=2, finish. Good.

But there is a subtlety: We set activeJob and robotState=1 in the same scan we set Y1 true. X1 input at start of scan was false. Plant reads Y1 and after 0.1s sets X1 true. Next scan state1, X1 true -> state2. Good. If we use canStart at beginning based on activeJob=0, after start activeJob=1, no more.

Now update oven temperatures. Should this happen before or after robot completion? We need update each scan while part in oven. If we clear ovenIn on slot empty before update, then we won't update in that scan (X false). Good. If we set ovenIn on load entry before update, we will update in same scan (X true). Good. So transitions before temp update. Robot completion maybe after temp update? Not critical. But if slot empty, transitions clear before update. If rack empty, send transitions clear. OK.

Temp update:
FOR i := 1 TO 4 DO
  IF ovenIn[i] THEN
    // ensure physical slot? if not, skip? But if ovenIn true and slotOcc false, should have cleared. Use slotOcc from previous? Need compute again.
    CASE i OF ... slotOcc
    END_CASE;
    IF slotOcc THEN
      CASE ovenType[i] OF
        1: tau := 150.0;
        2: tau := 250.0;
        3: tau := 400.0;
        ELSE: tau := 250.0;
      END_CASE;
      tempC := ovenTemp[i] + (airFilter - ovenTemp[i]) * (0.1 / tau);
      // clamp? if airFilter 0 maybe.
      IF tempC < 0.0 THEN tempC := 0.0; END_IF;
      IF tempC > 250.0 THEN tempC := 250.0; END_IF;
      ovenTemp[i] := tempC;
      // high flag hysteresis
      IF NOT ovenHighFlag[i] THEN
        IF ovenTemp[i] >= 180.5 THEN ovenHighFlag[i] := TRUE; END_IF;
      ELSE
        IF ovenTemp[i] < 179.0 THEN ovenHighFlag[i] := FALSE; END_IF;
      END_IF;
      IF ovenHighFlag[i] THEN
        ovenHighTime[i] := ovenHighTime[i] + 0.1;
      END_IF;
    END_IF;
  END_IF;
END_FOR;

But note we clear ovenIn when slot empty in previous section. If load just entered and slotOcc true, set then update. Good.

Potential issue: For a part that just entered slot, should its temperature start at 25 and then update with air in same scan. OK.

Need maybe use actual D10 not filtered for high threshold? We use filtered.

Now start decisions. Need compute after robot state maybe. Use canStart := (NOT X1) AND (activeJob = 0) AND (robotState = 0); But if robotState=1 waiting start, activeJob nonzero. OK.

But if robotState=2 and X1 false, we finished in same block above before decisions. Good.

Compute emptyRackCount, firstEmptyRack:
emptyRackCount := 0; firstEmptyRack := 0;
FOR r := 1 TO 6 DO
  CASE r OF ... rackOcc
  END_CASE;
  IF NOT rackOcc THEN
    emptyRackCount := emptyRackCount + 1;
    IF firstEmptyRack = 0 THEN firstEmptyRack := r; END_IF;
  END_IF;
END_FOR;

Compute urgentSlot:
urgentSlot := 0; bestHigh := 0.0;
FOR i := 1 TO 4 DO
  CASE i OF ... slotOcc
  END_CASE;
  IF ovenIn[i] AND slotOcc THEN
    IF ovenHighTime[i] >= 150.0 OR ovenHighTime[i] >= 195.0 THEN // 150 enough
      IF ovenHighTime[i] > bestHigh THEN
        bestHigh := ovenHighTime[i]; urgentSlot := i;
      END_IF;
    END_IF;
  END_IF;
END_FOR;

But if highTime exactly 150, best. If highTime 195. OK.

Could also consider if ovenHighTime >= 120 AND (some condition) to unload sooner? Target 150.

Start unload:
IF canStart AND emptyRackCount > 0 AND urgentSlot <> 0 THEN
  D20 := 2;
  D21 := urgentSlot;
  D22 := firstEmptyRack;
  Y1 := TRUE;
  activeJob := 2;
  robotState := 1;
  pendingUnload := TRUE;
  pendingUnloadSlot := urgentSlot;
  pendingUnloadRack := firstEmptyRack;
  RETURN;
END_IF;

Need ensure firstEmptyRack is truly empty per X. Good. If multiple empty, choose first. Maybe choose a rack place where no pending? X enough.

Compute sendRack:
sendRack := 0; bestPyro := 1000.0;
FOR r := 1 TO 6 DO
  CASE r OF ... rackOcc; pyroD
  END_CASE;
  IF rackOcc AND rackIn[r] THEN
    tempC := REAL(pyroD) / 100.0;
    IF tempC <= 49.5 THEN
      IF tempC < bestPyro THEN
        bestPyro := tempC; sendRack := r;
      END_IF;
    END_IF;
  END_IF;
END_FOR;

Start send:
IF canStart AND sendRack <> 0 THEN
  D20 := 3;
  D21 := 1;
  D22 := sendRack;
  Y1 := TRUE;
  activeJob := 3;
  robotState := 1;
  pendingSend := TRUE;
  pendingSendRack := sendRack;
  RETURN;
END_IF;

Compute load:
loadDue := FALSE;
IF X0 AND (D1 > 0) AND (D0 >= 1) AND (D0 <= 3) AND (emptyRackCount >= 2) THEN
  FOR i := 1 TO 4 DO
    CASE i OF ... slotOcc
    END_CASE;
    IF NOT slotOcc AND emptySlot = 0 THEN emptySlot := i; END_IF;
  END_FOR;
  IF emptySlot <> 0 THEN loadDue := TRUE; END_IF;
END_IF;

Start load:
IF canStart AND loadDue AND emptySlot <> 0 THEN
  D20 := 1;
  D21 := emptySlot;
  D22 := 1;
  Y1 := TRUE;
  activeJob := 1;
  robotState := 1;
  pendingLoad := TRUE;
  pendingLoadSlot := emptySlot;
  pendingLoadType := D0;
  RETURN;
END_IF;

Need if no canStart but robotState=1? no.

Potential issue: We use RETURN after start, skipping rest of program including maybe output Y1 false? We set Y1 true. Next scan Y1 false at top. OK.

Need maybe set D20/D21/D22 at top to safe values? If no start, they keep previous. If Y1 false, irrelevant. But if Y1 true previous scan, next scan we set Y1 false; D values remain. OK.

Need maybe if activeJob=0 but pending flags true? Shouldn't. We can clear pending when activeJob=0? Add at top:
IF activeJob = 0 THEN
  // if no active job, pending should be false; but pendingLoad could be true if X never true? maybe clear to avoid blocking? But if pendingLoad true and activeJob 0 due bug. We can clear after some? Not needed.
END_IF;

Need ensure pendingLoad not true when starting new load. activeJob 0, pendingLoad should false. If not, overwrite.

Potential bug: In robotState=1, if X1 true set state2. But what if X1 is true due previous job but activeJob=0? Shouldn't. If X1 true and canStart false, no start. Good.

Potential bug: Robot completion block uses `IF robotState = 2 AND NOT X1 THEN` after transitions. If we started job in previous scan, X1 true for duration. When X1 false, finish. Good. But if we RETURN before robot state block after start? In the scan we start, robotState=1. No finish. Next scans robotState block runs (unless RETURN from start? no). Good.

Potential bug: We set Y1 false at top. If we finish job in robot state block and then start new job in same scan, Y1 set true. OK.

Need consider that X1 might remain true for load until 16s, but slot X true maybe at 16. PendingLoad entry when slotOcc true. If slot X true while robotState=2. Good. If slot X true before job finish (e.g., at 13), pendingLoad clears. At job finish, no issue.

Need consider unload: We start unload, pendingUnload true. Slot X true until 13. Our clear ovenIn when slot false. But we also need maybe not clear ovenIn if slot false due load? No, ovenIn only for parts in oven. If slot false and ovenIn true, part left. Good.

But what if we start unload, and in same scan after command, slot X true. Next scans until 13. At scan 13, slot X false; clear. PendingUnload remains true until rack X true at 22. Good. If slot false and ovenIn false, no issue.

Need consider rackIn: We set rackIn when pendingUnload and rack X true. But if we start send before rack X true? send requires rackOcc true. Good. If rack X true and rackIn true. Good.

Need consider if rack place becomes occupied before pendingUnload? no.

Need consider if send job started, rack X true until 12. At scan 12, X false; send exit loop clears rackIn. Robot completion also clears. Good.

Need consider if a rack part cools below threshold while robot busy; we don't send until idle. OK.

Need consider if an oven part urgent and robot busy with send that will free rack? We wait. If robot busy with load, door cooling? Can't control. Could avoid starting load if urgent soon? Maybe load door could delay urgent but not overbake. However if urgent part highTime near max and robot busy loading, could overbake. We should prioritize unload over load, but if robot busy loading from previous decision, maybe we should have avoided loading if any part close to urgent. We can add condition: don't start load if any oven part has ovenHighTime > 120 (or > 100) maybe to avoid delaying unload. But load duration 16s; if highTime 140, door cooling may reduce highTime, not increase. Overbake risk from delay? If we start load, robot busy 16s; if highTime reaches 150 during load, we can't unload until load done. Could overbake if highTime near 200. So avoid loading when any part highTime > maybe 100? But if type3 just reached 120, loading others may delay unload but target 150; 16s OK. If highTime 180, don't load. Add load prohibition if any oven part highTime >= 130? Let's think.

We need maximize throughput. Loading when no urgent. If highTime >= 120, part is qualified; could unload soon. Starting a load takes 16s (door 10). If it becomes due during load, delay 16s. Max margin 60s. OK. If highTime >= 180, delay could overbake. So add: loadAllowed := no ovenHighTime >= 130? Use 130. If any >=130, wait for unload. But if no empty rack? send. This may slow. Maybe 150? If highTime 140, load delay 16, reaches 156, still under 195. OK. Use 160? If highTime 155, load 16 ->171, OK. If estimate error? Use 140 to be safe. But if many parts, may reduce throughput. 12 parts, 2h. Let's add a conservative condition: don't load if any ovenIn part has ovenHighTime >= 130.0. Because once a part is within 20s of target, let robot unload. This avoids delaying unload. But what if target 150 and highTime 130, load 16s ->146, still not urgent; then unload. OK. It may slightly reduce. If highTime 130 and no empty rack? send. Good.

But what if part highTime 130 but temp has dropped and will take long to reach target? Loading door cools further, maybe delays. But we can still load? If we prohibit, might idle. But 2h enough. Use 120? Once qualified, wait. Maybe too conservative. Use 130.

Add in load condition:
loadOK := X0...;
IF loadOK THEN
  FOR i: IF ovenIn[i] AND slotOcc AND ovenHighTime[i] >= 130.0 THEN loadOK := FALSE; END_IF;
END_IF;

Also maybe don't load if oven is cold? Not needed.

Need consider sending priority vs load. If rack part cooled, send before load. This may delay load 12s, OK.

Need consider if no rack part cooled but emptyRackCount>=2, load. Good.

Need consider if oven slot empty but infeed part waiting, and oven empty. Load. Door open cools empty oven; OK.

Need maybe batch loading: load up to 4 as slots empty. Our algorithm loads one at a time when idle and no urgent/send. It will fill slots. Good.

Need choose slot order. Lowest empty. Could there be benefit to put slow types in certain slots? No.

Need choose rack place. First empty. Could pyrometer readings vary by place? Not specified. First.

Need potential issue with D2 last job finished: We don't use. OK.

Need think about verifier's grading of bake time. It counts while part's own temperature is at 180 or more, graded when leaves slot. Our highTime uses hysteresis and filter, may be off. Need perhaps more accurate. We can improve by using raw air temp for part integration but with a separate low-pass only for highFlag? Maybe use raw D10 for temp model to match plant (except noise). Plant D10 has sensor noise; actual air used for part is noiseless? The sensor noise is in D10, part follows actual air. If we use noisy D10, our estimate includes noise. If we filter, we approximate actual better. Good.

But plant may use D10 exact integer with noise, and part model uses actual air (maybe same as D10 without noise? It says oven air temperature in D10 (0.1 C, about 0.5 C sensor noise). The part follows the oven air; likely plant uses actual air, D10 is measured noisy. We don't know actual. Filtering good.

Could use a Kalman-like estimate? Not needed.

Need maybe account for part initial temperature not exactly 25? It says enters at 25. OK.

Need maybe account for part cooling during robot unload before leaves slot? It remains in oven until 13s, follows air. We update. After leaves slot, grade. Good.

Need maybe account for part heating before slot X true during load? If part is in oven while door open 6-16, it might be heated by oven air. Our temp stays 25 until X true. If X true at 16, we miss up to 10s of heating at 205. For type1, heating from 25 in 10s: rate 0.667C/s initially, ~6C. Could make our estimate low by ~6C, delaying highTime by 40s for type1? Wait if part actually in oven from 6s (door open) while air maybe dropping, maybe not. Need know when X slot becomes occupied. The job: load opens door from 6 to 16. The part is put into slot D21. When does slot hold? X10-X13 slot holds a part. Likely X becomes true when part is in slot, maybe at end of load (16). If part is in slot at 16, no heat before. If X true earlier, our update starts earlier. So OK. If X true at 16, actual part enters at 16. Good.

For unload, part leaves slot at 13. X false at 13. Good.

Need consider that during load, the door is open 6-16, but the new part might be in the oven environment while door open? It is carried by robot; maybe in oven but not slot? X false. It could be cooled by open door, but enters at 25, negligible. If it warms during door open, our estimate starts 25 at X true, maybe low. But likely part not in oven until placed.

Need maybe use job start time and known durations to update even if X false? Not necessary.

Potential issue: Oven air temperature while door open: The oven controller holds at 205 but loses heat. If we load a part, door opens, air drops, and the new part enters at 25 during low air. Our estimate starts at X true maybe air low. Good.

Need consider multiple parts in oven: When one part is unloaded, door opens, air drops, other parts cool. Our update uses airFilter for all. Good.

Now, robust scheduling with type variations. Let's test mentally some scenarios.

Scenario 6 parts all type1. Load 4. Type1 highTime reaches 150 at ~446? Nominal t180 296 +150 =446. Door losses from loading 4: loads at t0,16,32,48? Door openings 3 after first; first part maybe delayed. At ~450, one urgent, rack empty, unload (22s). During unload, other 3 cool. Then load 5th? After unload job completes at 472, slot empty, rack1, robot idle. Can start load 5th if emptyRack>=2 (5 empty) and no highTime>=130? Other parts highTime maybe ~150? Actually they also reached highTime ~150, urgent. Our priority unload next before load. It will unload all 4 in sequence, then load remaining? Rack count increases. Sends maybe when parts cool. This is okay. Batch duration ~450 + 4*22 + 3*12? ~600. Two batches for 6? 6 parts: first batch 4, second 2. Total <2000s. Good.

All type3. Load 4. HighTime reaches 150 at ~960? t180 790+150. Door losses from loads and maybe no other unloads. At ~1000, unload all. Total batch ~1000+88=1088. 3 batches for 12 ~3264 plus sends. OK.

Alternating type1/3. Load 4: types maybe 3,1,3,1. Type1 ready ~450, unload. Door cooling type3. Type3 ready maybe delayed to ~1000. Type1 unloads two, each door. Type3 highTime maybe. Rack gets type1, they cool and send. Then load next two. OK. Time maybe 3 batches of 4 ~3000-4000. OK.

Worst: 12 parts, order type3, type1, type3, type1... Batch of 4: 2 type3,2 type1. Type1 ready ~450, unload. Type3 ready ~1000. Batch duration 1000. 3 batches 3000. Door cooling from type1 unloads maybe delays type3 by 2*? OK. 2h.

What if order type1, type3, type1, type3. Same.

What if all type1 then all type3. Batch1 4 type1 ready 450, unload, load next 4 type3? Our algorithm after batch1 unloads, rack has 4 type1. It may send as they cool. Then load type3. Since type3 long, type1 sends in parallel. OK. If rack reserve, max rack 4/5. Type1 cool quick. OK.

Potential bottleneck: If type3 batch ready at 1000, rack may have old parts. But 6 places. Should be empty.

Need consider that while oven has type3 near ready, we may be sending rack parts (12s) and not unloading urgent? Priority unload > send. If urgent and rack empty, unload. If rack not empty, send. Good.

Need consider that during unload of type1, type3 highTime may be just below target. Door cooling reduces air, part temp maybe below threshold, highTime stops. After unload, air recovers. Estimate tracks. OK.

Now, safety of unload timing with max 210. Suppose type3 highTime reaches 150 at 960. We unload. If there are 4 parts, robot unloads one by one (22s each). The second part's highTime continues while robot busy with first? It is in oven, highFlag maybe true, highTime increments. At start of second unload, its highTime maybe 150 + 22 =172. Third 194, fourth 216? Uh-oh! If all 4 loaded together and all reach highTime 150 at same time, and robot can only unload one at a time (22s), the last may exceed max 210 before unload. Critical!

We need schedule to avoid multiple parts becoming urgent simultaneously. With 4 slots, if same type, all reach highTime at same time. Max high time 210, min 120. Window width 90s. Robot unload duration 22s per part. To unload 4 parts, takes 4*22=88s (plus maybe no delay). If they all start high at same time, the last starts at +66s (if sequential) and has 90s window; if we wait until 120 high, last at 210 exactly? 120+66=186, OK. If we wait target 150, last at 216, overbake! Ah important. Our target 150 for all simultaneously could overbake. Need schedule unload earlier or stagger loading/unloading.

We must ensure when multiple parts in oven, their unload starts before max. Since unload job duration 22s, and there are up to 4 parts. If all ready at same time, need start first at highTime <= 210 - 3*22 - maybe margin = 144? Actually if 4 parts all at highTime H at same time, first unload start at H, second at H+22, third H+44, fourth H+66. Fourth's highTime at start = H+66. Need <=210 - margin. If H=120, fourth=186, OK. If H=150, fourth=216, fail. Therefore for parts that will require sequential unloads, we need start unloading at min 120, not 150, when multiple are due. Or stagger load times so ready times spread. We can stagger loads: robot load jobs take 16s, door opens. If load parts at 16s intervals, their bake start times differ by 16s. For 4 same type, ready times differ by 16s. Then sequential unloads 22s may still catch up: part1 ready t, part2 t+16, part3 t+32, part4 t+48. Unload durations 22: if start part1 at t, part2 at t+22 (after 6s late), part3 t+44 (12 late), part4 t+66 (18 late). HighTime at start: part1 H, part2 H+? It has been high for (start - ready). If ready t+16, start t+22 => H+6; part3 H+12; part4 H+18. If H=150, part4=168, OK. Actually highTime is accumulated at >=180. If all ready times staggered 16s, sequential 22s yields last +18 over its ready, so if ready at target 150, last highTime 168. OK. The earlier worst all same ready time was because loaded simultaneously, but robot loads sequentially 16s, so not simultaneous. However oven parts start heating when slot occupied, which occurs at end of load job. If we start load jobs consecutively, slot occupation times also staggered by 16s (load duration 16). Yes. So ready times staggered 16s. Good. But what if we fill slots over time, then unload in order of highest highTime. The order of highTime may be same as load order. If load intervals 16s, unload intervals 22s, lag increases by 6s per part. After 4, last lag 18s. If target 150, last highTime 168. OK. If there are sends interleaved, unloads separated more, could overbake. Need avoid delaying unloads by sends/loads. Our priority unload over send/load, so once first due, robot will unload due parts continuously (if rack empty) without sends/loads. Good. If no rack empty, send first, delaying; could overbake. Need ensure rack empty. We reserve.

But what if parts have different types, ready times not staggered enough? E.g., type1 loaded after type3, but type1 ready much later? We choose urgent by highTime, not ready time. If multiple highTime due, their highTime values differ. The one with highest highTime unloads first. This should minimize overbake. If two parts have highTime 150 and 151, unload 151 first. The other waits 22, becomes 172. OK. If four parts all highTime around 150, the lowest may become 168 after 3*22. OK. If target 150, max margin 42. If sends delay, maybe. Use target 140 to give more margin? For sequential, if target 140, last 158. Min margin 20. Max margin 52. Better. Let's set UNLOAD_TARGET := 140.0. Emergency 195.0. Then even if 4 parts simultaneous, last highTime 174? Wait if all same highTime 140 at same time, last after 66 =206 (near max). But load stagger 16 gives last 158. If not staggered (e.g., parts already in oven before program? no). If two parts highTime 140 and 140, unload first, second 162. OK. If 4 and unloads delayed by 10s, last 178. OK. Min margin 20. Is 20 enough? Estimation error maybe <10. Use 145? Simultaneous last 211 if delay? Hmm.

We need balance. Since load stagger 16, target 150 okay, but if sends delay or different ready times, risk. Use 140 for safer overbake, but min underbake risk 20s. Estimation error? Could be >20? Let's evaluate. Air sensor noise 0.5C, part temp high threshold. For type1, near 180, part temp error maybe air noise filtered ~0.1C. HighTime error small. Door model D10 actual. 20s likely safe. Use 140. Emergency 190? If min not met? If highTime 190, min met. Use 190 to ensure max margin 20? But if estimate over by 20, actual 170? OK. If estimate under by 20, actual 210 fail. Emergency should be earlier: 185? Normal target 140. Emergency 185 (25s margin). But if normal fails, 185. Use 190? 20s margin. Let's set UNLOAD_TARGET := 140.0; UNLOAD_EMERGENCY := 185.0. Then if highTime reaches 185, unload. Max margin 25. Normal margin to max 70. Min margin 20. Good.

But if a part's highTime is 185 and min 120, safe. If highTime never reaches 140 before 185? impossible.

Could unload at 130? Min margin 10, too risky. 140.

Need adjust load prohibition threshold. If any highTime >= 120? Since target 140, if highTime 130 and we start load (16s), it becomes 146, OK. If highTime 135, load 16 ->151. OK. But if multiple, maybe. Use load prohibited if any highTime >= 120? Once qualified, don't start loads; let robot unload. This may reduce throughput but safe. If highTime 120 and no urgent (target 140), loading could delay 16s, making 136, still before target. But if another part also high, sequential unloads. To be safe, prohibit load if any highTime >= 110? Maybe. 2h enough. Use 120.0: don't load after any part reaches min. This ensures robot available for unloads. But if part reaches min early and then cools below threshold, highTime may not increase; robot may idle if we prohibit load and wait for target 140 that may never come due cooling? Actually if it cools below 180, highTime stops; but oven reheats, it will reach target. Could take time. Prohibiting load may slow. But 2h likely. Maybe use 130.0 to balance. If highTime 130, target 140 in 10s; load 16 would delay but still 146. OK. Use 130.

Need consider that if highTime >=130 but no empty rack? send. OK.

Now, sequential unloads with target 140 and load stagger. Suppose 4 same type loaded at 16s intervals. Ready times staggered 16. If first highTime reaches 140 at t. Second ready at t+16, so at t+16 its highTime 140? Actually if first ready t, second ready t+16. At time t, second highTime 124 (if it has been high for 16s less). First unloads 22s, second start t+22, highTime 146. Third start t+44, highTime 144? Let's compute: third ready t+32, at t+44 highTime 144. Fourth ready t+48, start t+66, highTime 138. Wait order by highest highTime: at t, first 140, second 124, third 108, fourth 92. Start first. At t+22, second 146, third 130, fourth 114. Start second. At t+44, third 152, fourth 136. Start third. At t+66, fourth 158. All <185. OK. Good.

If unloads delayed by send 12s: fourth 170. OK. Delay 30s: 188 emergency maybe. Reserve rack avoids.

What if types differ: a fast part loaded after slow. Slow may be highTime 130, fast not high. We may prohibit load if slow highTime>=130, so wait. Good.

Need maybe unload order by highest highTime, not oldest. Good.

Now, another issue: The bake time counts while part temperature >=180. If part temperature drops below 180 due door opening after it has accumulated 140, highTime stops. It may not reach 180 again soon. Our target 140 might be met, then we unload. Good. If we don't unload immediately because robot busy, highTime may not increase, so max less risk. But min already met. Good.

Need ensure if highTime target met but rack empty, we unload. If robot busy, wait. If highTime stops due cooling, it may stay below max. OK.

Need consider if a part's highTime target met but temp is low, and another part higher; we choose higher. The one with 140 may wait; if temp low, highTime not increase, no overbake. If temp high, may increase. OK.

Now, rack cooling and send. Need ensure parts sent <=50. Use pyrometer. But what if pyrometer reads low before part on rack? D4x maybe 0 or room? We require rackOcc true. Good.

Need maybe if rack place occupied but rackIn false (unexpected), send loop ignores, could never send. But should not. Could recover by treating X20-X25 occupied as rackIn true? If rackIn false but X true, we don't know type but for send we don't need type. We can send based on X and pyrometer even if rackIn false? Safety: sending from an empty place; X true means not empty. Process: part on rack. We can send. We don't need internal rackIn. For completion, if X false. Maybe we should use X occupancy as authoritative for send and for empty rack count, and rackIn only for tracking? We can allow send if rackOcc AND (rackIn[r] OR maybe true). But if rackOcc true and rackIn false due bug, sending it would complete part. Could be safe. But if rackOcc true is sensor? It's input. Use X. To be robust, send selection can use rackOcc AND rackIn[r]? If internal missing, stuck. Better: send selection use rackOcc AND (rackIn[r] OR NOT anyInternal? Hmm). Since we know all parts we unloaded, rackIn should true. But for robustness, if rackOcc true and rackIn false, we can set rackIn true? At rack occupancy transition, if X true and NOT rackIn, and no pendingUnload? It could be unexpected; set rackIn true to allow send. But if it's a part we didn't track, still send if cooled. Let's add synchronization:
FOR r: if rackOcc AND NOT rackIn[r] THEN rackIn[r] := TRUE; END_IF.
But be careful: If rackIn false because we just started send and X still true? rackIn true. If rackOcc true from previous, set. This may set rackIn true for a rack place that is occupied by a part that is in robot? X true only when on rack. OK. This helps.
Similarly for oven: if slotOcc AND NOT ovenIn[i], we might set with unknown type. But type needed. Could set to 1? risky. But maybe not. For rack, type not needed. So add rack sync.

For oven, if slotOcc true and NOT ovenIn, could be because pendingLoad not cleared? We'll handle. If unexpected, we could set ovenIn with type=3? Could underbake? If actual fast and we use type3, we delay unload, possible overbake. If type=1, underbake. No good. But should not happen. Could infer type from D0? If it's the waiting part? no. Maybe if slot occupied and no ovenIn, it's a part loaded by previous program state? Not. We'll ignore.

Rack sync:
FOR r:
  rackOcc
  IF rackOcc AND NOT rackIn[r] THEN
    rackIn[r] := TRUE;
  END_IF;
END_FOR;
But if we set rackIn true before send exit, then send exit loop might clear when X false. OK.

However, if we set rackIn true for any X true, then after send job completes and X false, it clears. Good. If a rack place is occupied but not cooled, no send.

Empty rack count should use X, not rackIn. Good.

Oven sync: Could set ovenIn if slotOcc and pendingLoad? already. If slotOcc and not ovenIn and activeJob=1? pending. If slotOcc and not ovenIn and activeJob=0, maybe a part was loaded without tracking. Could set type=1? To avoid stuck, maybe use D0 if X0? no. But if this happens, process likely fail. We can choose type=3 (slow) and temp=25; may overbake if actual fast. But if we don't track, can't know when to unload; maybe use emergency time since slot occupied? We could track time since unexpected occupancy and use worst-case? Not enough. Let's assume no.

Need maybe use D2 to know last job finished and infer type? D2 only job. If last job=1, the part loaded was waiting type D0 at that time. We could record `lastLoadedType` when load commanded. If unexpected, use lastLoadedType? But if multiple? Could maintain `slotType` at load. We do. No need.

Potential issue: We set pendingLoad false when slotOcc true. But what if slotOcc was already true due previous part, and pendingLoad true for another slot? No, load into empty slot. OK.

Need maybe clear pendingLoad if load job finished but slot not occupied (e.g., part not placed). Safety? Could be unsafe? But shouldn't. If not, we clear and maybe D1 still >0, X0 still true? Infeed part maybe lost? Not.

Now, output D22 for load: set 1. But if D22 must be 1..6, OK. For send D21 set 1. Good.

Need maybe set D20/D21/D22 to 0 when Y1 false? Not necessary. But if robot uses rising edge, no. Could set at top D20:=0? If we set D20=0 and then Y1 true same scan? We set later. If we set top D20:=0, D21:=0, D22:=0, then for start set valid. This ensures invalid previous not used. But if D21=0 at top and no start, OK. If a start happens, set. Let's do at top:
Y1 := FALSE;
D20 := 0;
D21 := 0;
D22 := 0;
But wait: Outputs keep value between scans; if we set D20=0 every scan before start, and if we start, set. Good. Does setting D20=0 while Y1 false matter? no. But if robot is busy, D20=0 no issue. However, if we set D20=0 at top, then in the same scan after finishing job we start new job, set valid. Good.

But if we use RETURN after start, D20 valid. Next scan top sets D20=0 before robot maybe still busy? Y1 false, no issue.

Need ensure D21 for send set 1 not 0. We'll set.

Now, ST syntax details:
- REAL literal 0.1 OK? IEC 61131-3 REAL literals like 0.1. Yes.
- ARRAY initial values: `ovenIn : ARRAY[1..4] OF BOOL := FALSE;` I think allowed. If not, can omit initial. But supported with initial values. OK.
- `FOR i := 1 TO 4 DO` END_FOR.
- `CASE pendingLoadSlot OF 1: ... 2: ... ELSE ... END_CASE;`
- Boolean `slotOcc := X10;`
- DINT to REAL: `REAL(D10)` or `DINT_TO_REAL(D10)`. Both supported? It lists `<type>_TO_<type>` conversions. `REAL(D10)` is function? In ST, `REAL(D10)` is cast. Use `DINT_TO_REAL(D10)` to be safe? D10 is DINT. Use `REAL(D10)` likely. The supported functions include conversions; cast syntax maybe. I'll use `REAL(D10)`? In IEC 61131-3, `REAL(D10)` is valid if D10 numeric. But to be safe with compiler? They support `<type>_TO_<type>`, so use `DINT_TO_REAL(D10)`. D10 maybe DINT. D0 DINT. Pyro DINT. Use `DINT_TO_REAL(D10) / 100.0`.
- Comparing D1 > 0: D1 DINT, OK.
- Assign D0 to INT variable: `pendingLoadType := D0;` D0 DINT to INT? Might need conversion. Use `pendingLoadType := INT(D0);` or `DINT_TO_INT(D0)`. Since D0 valid 1..3. Use `DINT_TO_INT(D0)`.
- Assign slot/rack to D21/D22: D21 DINT, INT variable, implicit? Use `D21 := INT_TO_DINT(urgentSlot);` or just `D21 := urgentSlot;` IEC allows implicit? To be safe use `D21 := DINT(urgentSlot);` but cast? Use `DINT_TO_INT` not. For output DINT, assigning INT may be implicit? ST allows integer type coercion? Not always. Use `D21 := DINT(urgentSlot);`? The conversion function would be `INT_TO_DINT(urgentSlot)`. Supported. Use that.
- For constants: `D20 := 1;` OK literal DINT? Might need `DINT`? Usually OK. Could use `D20 := 1;`.

Need maybe no `:=` for D devices? Yes.

Potential issue: `RETURN` inside PROGRAM after setting Y1. It will exit, but local variables? OK. But if we use `RETURN`, the scan finishes. Good.

Could avoid RETURN by using ELSIF to structure. But RETURN simpler. Ensure no code after needed. We'll use `RETURN;`.

Need maybe if canStart false but we still need to update outputs? Y1 false, D20 0 top. OK.

Now, detailed robot state completion. Let's write carefully.

At top after Y1/D20 zero, air filter, transitions? Maybe robot state before transitions? Let's order to avoid clearing pending too early.

Suggested order:
1. Reset outputs.
2. Air filter update.
3. Robot state progression (state1->2, state2->0) BUT do not finalize pending? We need finalize based on X. If we clear activeJob before transitions, pending flags still. Transitions use pending flags. OK. But if state2->0, activeJob set 0; then load decision can start new job same scan. But transitions for completed job (rack/slot) should happen before starting new? If we start new load same scan, and also send exit clears rack? It's OK. But for unload completion, rackIn set when X true; if we start new unload same scan? It can only if canStart and urgent. But if robot just finished, X1 false. We can start new job. If we start new load while previous unload's rackIn not set? Transitions pendingUnload maybe still true. Could conflict. Better complete finalize before decisions. Robot state completion should set pending flags? But we also have transition blocks. Let's define a robust order:

- Update air.
- Handle robot busy state: if state1 and X1 -> state2; if state2 and NOT X1 -> job finished. But finalization of physical states can be based on X and pending flags, independent of activeJob. We can do before or after. If we do before, activeJob still nonzero. Then clear activeJob. Then decisions.

Let's do:
A. Air.
B. Robot state: if state1 and X1 -> state2; if state2 and NOT X1 -> set jobFinished flag? Maybe don't clear yet.
C. Transitions using current X and pending flags (pendingLoad/Unload/Send) and ovenIn/rackIn.
D. If job finished (state2 and NOT X1) then finalize/clear pending and activeJob/robotState.
E. Start decisions.

But if job finished in B, C will use pending flags. D clears. Good.

Implement:
jobFinished := FALSE;
IF robotState = 1 THEN
  IF X1 THEN robotState := 2; END_IF;
ELSIF robotState = 2 THEN
  IF NOT X1 THEN
    robotState := 0;
    jobFinished := TRUE;
  END_IF;
END_IF;

// transitions
// pendingLoad entry (if X true)
// oven slot exit (if X false and ovenIn)
// rack arrival (if X true and pendingUnload)
// rack sync (if X true set rackIn)
// rack exit (if X false and rackIn)

// if jobFinished:
IF jobFinished THEN
  CASE activeJob OF
    1:
      pendingLoad := FALSE;
      // if slot occupied, ensure ovenIn (transition already did if pending)
    2:
      // ensure rackIn if rack occupied (transition did)
      pendingUnload := FALSE;
      // if slot occupied? should not; if ovenIn for slot? maybe clear? But if slot X false, cleared. If X true due weird, maybe keep? But job done, part should not be in slot. Clear ovenIn for pendingUnloadSlot? Could be dangerous if sensor. But use X.
      IF pendingUnloadSlot <> 0 THEN
        // if not occupied, ensure ovenIn false; if occupied, maybe clear to avoid stuck? Safety? Better not clear if occupied? But job done. I'd clear internal to sync.
      END_IF;
    3:
      pendingSend := FALSE;
      rackIn[pendingSendRack] := FALSE;
  END_CASE;
  activeJob := 0;
END_IF;

But in D, if we clear pendingUnload, then later? OK.

However, transitions before D include `IF pendingUnload AND rackOcc THEN rackIn := TRUE; pendingUnload := FALSE; END_IF;` So D just clears. Good.

For send exit transition `IF rackIn[r] AND NOT rackOcc THEN rackIn[r] := FALSE; END_IF;` So D not needed.

For oven slot exit, transition clears. D for unload could clear ovenIn if still.

Need define `jobFinished` variable.

But if robotState=1 and X1 false (waiting start) and we just started previous scan, jobFinished false. OK.

What if robotState=1 and X1 false for many scans, activeJob nonzero, canStart false. Stuck. Trust.

Now, start decisions after D. `canStart := (activeJob = 0) AND (robotState = 0) AND (NOT X1);` If X1 true but activeJob 0 (robot busy unexpectedly), no start. Good.

Need if X1 false but robotState=1 (waiting start) activeJob nonzero, canStart false. OK.

Now, transition details with CASE repeated. We can create local variables.

Pseudo code in ST:

// --- physical helpers repeated
// pendingLoad entry
IF pendingLoad THEN
  CASE pendingLoadSlot OF
    1: slotOcc := X10;
    2: slotOcc := X11;
    3: slotOcc := X12;
    4: slotOcc := X13;
    ELSE slotOcc := FALSE;
  END_CASE;
  IF slotOcc THEN
    IF NOT ovenIn[pendingLoadSlot] THEN
      ovenIn[pendingLoadSlot] := TRUE;
      ovenType[pendingLoadSlot] := pendingLoadType;
      ovenTemp[pendingLoadSlot] := 25.0;
      ovenHighTime[pendingLoadSlot] := 0.0;
      ovenHighFlag[pendingLoadSlot] := FALSE;
    END_IF;
    pendingLoad := FALSE;
  END_IF;
END_IF;

// oven exit
FOR i := 1 TO 4 DO
  CASE i OF ... slotOcc
  END_CASE;
  IF ovenIn[i] AND NOT slotOcc THEN
    ovenIn[i] := FALSE;
    ovenHighFlag[i] := FALSE;
  END_IF;
END_FOR;

// rack arrival
IF pendingUnload THEN
  CASE pendingUnloadRack OF ... rackOcc
  END_CASE;
  IF rackOcc THEN
    rackIn[pendingUnloadRack] := TRUE;
    pendingUnload := FALSE;
  END_IF;
END_IF;

// rack sync
FOR r := 1 TO 6 DO
  CASE r OF ... rackOcc
  END_CASE;
  IF rackOcc AND NOT rackIn[r] THEN
    rackIn[r] := TRUE;
  END_IF;
END_FOR;

// rack exit
FOR r := 1 TO 6 DO
  CASE r OF ... rackOcc
  END_CASE;
  IF rackIn[r] AND NOT rackOcc THEN
    rackIn[r] := FALSE;
  END_IF;
END_FOR;

But rack sync before rack exit: If rackOcc true, set true. If false and rackIn true, clear. Good.

Potential issue: If pendingUnload false but rackOcc true for a place where we started send and rackIn true, sync keeps true. OK.

JobFinished block:
IF jobFinished THEN
  CASE activeJob OF
    1:
      pendingLoad := FALSE;
      // If the slot is occupied, but ovenIn not set? maybe set? We don't know type if pendingLoad false? pendingLoadType still? pendingLoadSlot. Could if X true and NOT ovenIn, set with pendingLoadType.
      IF pendingLoadSlot <> 0 THEN
        CASE pendingLoadSlot OF ... slotOcc
        END_CASE;
        IF slotOcc AND NOT ovenIn[pendingLoadSlot] THEN
          ovenIn[pendingLoadSlot] := TRUE;
          ovenType[pendingLoadSlot] := pendingLoadType;
          ovenTemp[pendingLoadSlot] := 25.0;
          ovenHighTime[pendingLoadSlot] := 0.0;
          ovenHighFlag[pendingLoadSlot] := FALSE;
        END_IF;
      END_IF;
    2:
      pendingUnload := FALSE;
      // ensure rackIn if rack occupied
      IF pendingUnloadRack <> 0 THEN
        CASE pendingUnloadRack OF ... rackOcc
        END_CASE;
        IF rackOcc AND NOT rackIn[pendingUnloadRack] THEN rackIn[pendingUnloadRack] := TRUE; END_IF;
        // ensure ovenIn false if slot not occupied? already. If slot occupied? clear? maybe:
        CASE pendingUnloadSlot OF ... slotOcc
        END_CASE;
        IF NOT slotOcc AND ovenIn[pendingUnloadSlot] THEN ovenIn[pendingUnloadSlot] := FALSE; END_IF;
      END_IF;
    3:
      pendingSend := FALSE;
      IF pendingSendRack <> 0 THEN rackIn[pendingSendRack] := FALSE; END_IF;
  END_CASE;
  activeJob := 0;
END_IF;

But note: In jobFinished for load, if slotOcc true and ovenIn already set, OK. If slotOcc false, pendingLoad false, no ovenIn. Good.

For unload, if slotOcc true after job finish? Shouldn't. If it is true and ovenIn true, clearing may lose part. But job finish means robot took part? Actually part leaves slot at 13, job finishes at 22; slot should false. If sensor true, maybe keep? But internal could stuck. I'd not clear if slotOcc true; but then later oven exit when false clears. OK. So don't clear if slotOcc. The transition already clears if false.

For send, if rackOcc true after send finish? Shouldn't; if true, rackIn true; next scan rack exit not clear. But send job done, part should be gone. If sensor true, stuck. Could clear internal anyway to sync? If sensor true but part gone, rackIn false prevents send; emptyRackCount uses X true so thinks occupied, stuck. But sensor should. If sensor false, clear. OK.

Now, temp update after jobFinished? If jobFinished for load and slotOcc true, we set ovenIn before temp update. Good. If jobFinished for unload and slot false, ovenIn false, no update. Good.

Need compute `jobFinished` after robot state but before transitions? We do. But if robotState=2 and NOT X1, jobFinished true. Then transitions clear. Good.

Now, selection for unload should consider parts that may have highTime target but are in slot. Use ovenIn and slotOcc. We can compute in a loop with CASE.

Need maybe if a part's highTime is 0 but slot occupied and ovenIn false (unexpected), not unloading. Stuck. Assume no.

Load condition with emptyRackCount >= 2. Need compute emptyRackCount using X. If rackOcc true but sensor false? no.

Need maybe if no parts left to load (D1=0) and no oven/rack, idle. OK.

Now, think about process rule max high time. We unload when highTime >= 140 or >=185. But what if highTime is not increasing because part temp below 180, and it's 185? It will unload. If highTime is 139 and part temp high, next scan 139.1. OK.

What if highTime target met but robot is busy with a send that was started just before because send priority? Our priority in start decisions: unload first, then send. If robot idle and both urgent and send available, unload. If robot busy with send, can't change. We should avoid starting send if an oven part is close to target. We have load prohibition, but send? If an oven part highTime >= 130, and a rack part cooled, should we send or wait for unload? Priority if idle would choose unload if urgent (>=140). If highTime 135, not urgent, send could be started (12s), delaying unload by 12s. That may be OK (135+12=147). But if multiple parts, maybe. To be safe, prohibit starting send if any oven part highTime >= 130? Since send duration 12. If highTime 130, send 12 ->142, still target. If highTime 135 ->147. OK. If highTime 140, unload priority, so no send. Use same threshold: if any highTime >= 130, don't start load or send? But send frees rack; if highTime 130 and no urgent, sending 12s okay. If highTime 135 and rack full? Need send to free rack for urgent. Prohibiting send when highTime>=130 could leave rack full and overbake. So don't prohibit send if no empty rack? Actually if rack full, need send. But if highTime near target and rack full, urgent will happen soon; need send. So send should be allowed even if highTime>=130, especially to free rack. But starting send when rack not full and highTime close could delay. We can allow send always; priority unload if urgent. 12s delay acceptable. To be safer, if any highTime >= 135 and emptyRackCount > 0? Maybe don't send unless emptyRackCount = 0? Hmm.

We need ensure when urgent (140) occurs, there is empty rack. Reserve ensures. Starting send 12s before urgent may free rack, good. If rack already empty, send not needed but could delay. If urgent occurs during send, it will wait 12s. HighTime target 140 + 12 =152, still safe. For 4 parts, if all high, robot would unload sequentially, no sends. If only one urgent, send delay 12 OK. Use priority: if urgent, unload; else send. If highTime 135 and no urgent, send 12 ->147, then unload. OK.

Load delay 16s. If highTime 135 and load, ->151. OK. If multiple, maybe. Prohibit load if any highTime >= 130 to be safe. Send allowed.

What about starting load when no oven parts high but a part will reach high during load? If highTime 120, load 16 ->136. OK. If highTime 125, 141. Maybe. Prohibit at 130. Good.

Need maybe prohibit load if any ovenIn part has ovenTemp >= 180 but highTime <130? That implies recently reached high. If highTime 100 and temp high, load 16 ->116, OK. No.

Now, outfeed temp: We send when <=49.5. But if part is at 49.5 and pyrometer noise, actual could be 50.1? Safety by pyrometer? It says by its pyrometer, so if pyrometer <=50, maybe actual not considered? "A part may go to the outfeed only at 50 C or less (by its pyrometer)." So use pyrometer. Use 49.5 for margin. If pyrometer reads 49.6, wait. OK.

Need maybe if pyrometer D4x is 0 while occupied? Could send if <=49.5. If sensor not ready, 0 false low, unsafe? But X20 true when part on rack; pyrometer should read. At first scan after rack occupied, D4x maybe valid. Could be 0? To avoid sending on 0, require D4x > 0? But if part cool, pyrometer maybe >0. 0 could mean no part. Since X true, maybe sensor. Use `pyroD > 0`? If actual below 0? no. To be safe, require `pyroD >= 0`? 0 would send, potentially if sensor not ready. Could require `pyroD >= 2500`? But part must cool to 50; before it's hot. If sensor reads 0, invalid. Let's require `pyroD > 0` and `pyroD <= 4950`. But if part actually at 0? no. Use `pyroD > 0`. However if pyrometer can read room temp 25C =2500, OK. If it reads 0 while occupied, wait until >0. Good. Add `pyroD > 0 AND tempC <= 49.5`.

What if pyrometer reads negative? no.

Now, time limit 2h. Our algorithm may idle if emptyRackCount <2 and no send because part not cooled. Could stall. But likely cooling. To avoid too conservative, maybe use emptyRackCount >= 1 for load if no oven part highTime >= 120? But we already prohibit load if high>=130. If rack empty count 1 and oven high<130, loading might lead to rack full after 4 unloads? Let's analyze. If we allow load with emptyRackCount >=1, max rack can become 6. Suppose rack 5, oven 4, no high. Can't load (no empty slot). If rack 5, oven 3, load allowed (empty slot, empty rack1) -> rack5 oven4. Then an unload -> rack6 oven3. No empty rack. If urgent, stuck. But if oven high<130, urgent not yet. But as 3 oven parts bake, they may become urgent while rack full. No send if not cooled. Could overbake. So require >=2. If cooling slow, may idle but safe. 2h likely.

Could use >=1 but if rack count 5, only load if oven has no parts? If oven empty and infeed, loading 1 part will require one rack, empty rack1 enough. After unload, rack6, oven0, then send needed. If no cooled, stuck but only one part on rack hot? Actually rack6 includes 5 old +1 new. If no cooled, overbake? The new part will be in oven, maybe high later while rack full. Bad. So >=2.

Now, what if there are more than 6 parts and cooling is slow, max rack 5 may bottleneck. But 2h enough? Let's approximate worst cooling time unknown. If cooling to 50 takes e.g. 2000s (33min), 12 parts. Rack capacity 5, oven 4. Throughput limited by cooling: need 12*2000/5=4800s plus robot, <7200. OK. If 3000s, 7200 exactly. Maybe. Reserve 2 max rack5. If cooling 3600, 12*3600/5=8640 fail. But "still air" cooling from 180 to 50 likely less. Could be time constant ~600s? To cool to 50 from 180: T=25+(180-25)exp(-t/tau). Need 50=25+155 exp => exp=25/155=0.161, t=1.83tau. If tau 600, 1098s. Rack5 throughput 12*1098/5=2635s. OK. If tau 1000, 1830*12/5=4392. OK. So fine.

Now, potential issue: We don't model rack cooling, only pyrometer. If pyrometer stays >50 for long, we wait. OK.

Need maybe choose send order coldest to free places? Coldest likely ready. Good.

Need maybe choose unload rack place first empty. Could choose a place with lower pyrometer? Empty has no part. No.

Now, let's think about exact grading of bake time: "Time counts while the part's own temperature is at 180 C or more; it is graded when the part leaves its slot." It doesn't say accumulated time can pause? It counts while at >=180, so if temp drops, stops. Our highFlag hysteresis may count some when below. But margins.

Could we avoid hysteresis and simply count when estimated temp >=180.0? Simpler, less overcount. Noise might cause false counts. But part temp estimate smooth, noise small. Use raw threshold? If air noise 0.5, part temp noise maybe 0.1-0.2. Could count occasionally. 20s margin. Maybe okay. Hysteresis latch 180.5 delays start, hold 179 may overcount dips. Which is safer? For min, overcount dangerous; for max, undercount dangerous. I think simple threshold 180.0 with filtered air is fine. Filtering reduces noise. Use `IF ovenTemp[i] >= 180.0 THEN highTime += 0.1 ELSE highTime unchanged`. No hysteresis. But if temp oscillates around 180 due noise, highTime may be inflated. Filter alpha 0.05 (2s) air, part tau large, temp smooth. Use simple. Maybe add small epsilon: count when >= 180.0. Good.

But when part first reaches 180, if estimate lags, highTime starts late -> overbake? Filtering lag. Use smaller filter tau 0.5s? Alpha 0.2. Noise reduction less but 0.5C noise random, part temp still smooth. Let's use filter time constant 0.5s: alpha = 0.1/0.5 = 0.2. This tracks air drops quickly. Sensor noise 0.5C; part temp response averages. Good. Use alpha 0.2.

Air filter initialization: if D10=0? At start, D10 might be 0 because inputs start 0? Plant writes inputs each scan; maybe D10 actual from first scan. If D10=0, airFilter=0, part temp cools to 0, bad. But plant likely provides. To be safe, if airC < 10.0 (implausible) keep previous or set 205? D10 in 0.1C, room 25=2500. 0 invalid. Use if airC >= 10.0 then filter, else if not airInit set 205? Could do:
IF airC < 10.0 THEN
  IF airInit THEN airFilter := airFilter; ELSE airFilter := 205.0; END_IF;
ELSE
  IF NOT airInit THEN airFilter := airC; airInit := TRUE; END_IF;
  airFilter := airFilter + (airC - airFilter)*0.2;
END_IF;
This avoids zero. But if oven air truly below 10? no. Use 100.0? D10 0.1C, 10C=1000. Room 25C=2500. Door open might drop to room 25, not 10. So if airC < 100.0 (10C), ignore. But if D10=0 initial, set 205. Good.

However, if plant uses D10=0 for no data? Probably not. Use guard.

Part temp update: if airFilter < 20? set 20? Maybe.

Need maybe clamp airFilter to 0..250.

Now, consider D10 sensor noise "about 0.5 C" means 50 units. Our filter 0.5s reduces but not eliminates. Part temp tau min 150s, so part temp noise very small: random air noise passed through 1st order with dt? Variance ~ sigma^2 * dt/(2 tau) =0.25*0.1/(300)=0.000083, std 0.009C. So part temp stable. Good.

Now, need maybe use `LIMIT` to clamp temp? Not necessary but can use IF.

Now, ST code with many repeated CASE. Need ensure variable `slotOcc` and `rackOcc` not conflicting. OK.

Let's think about possible scan watchdog: loops bounded 4/6. OK.

Now, let's test state transitions with a simple sequence.

Initial: all false, activeJob 0, airInit false. Scan1: Y1=0, D20=0. airC maybe 20500 -> airFilter 205. robotState 0. transitions none. rack sync none. temp none. jobFinished false. canStart true. emptyRack 6. urgent 0. send 0. load: X0 true D1 6 D0 1 emptyRack>=2, emptySlot 1, loadOK (no high). start load slot1. Y1 true, activeJob1, robotState1, pendingLoad slot1 type1. RETURN.

Scan2: top Y1 false D20=0. air. robotState1, X1 true -> state2. transitions pendingLoad: X10? load job started, door opens at 6s, slot not occupied yet. slotOcc false. ovenIn false. oven exit none. rack sync none. jobFinished false. canStart false (activeJob). No start. temp none.

Scan160? At t=16s after start? Scans count 0.1. X10 true. pendingLoad entry sets ovenIn[1]=true, temp25, high0, pendingLoad false. temp update same scan: tau150, air maybe lower? temp 25.016? OK.

Robot X1 true until 16s? If job duration 16, at scan after 16 X1 false. jobFinished true. activeJob1. jobFinished block pendingLoad false, if slotOcc true ovenIn already. activeJob0. canStart true. It may start next load (slot2) if infeed. Good. Note: At the scan where X1 false (t=16), pendingLoad may have cleared earlier when X10 true (maybe same scan? If X10 true at t=16 and X1 false at t=16, transition sets ovenIn, jobFinished clears activeJob. OK).

Load next. Good.

Unload sequence: Suppose ovenIn[1] highTime 140, slotOcc true, rack empty. canStart true, urgentSlot1, start unload. Y1 true, activeJob2, robotState1, pendingUnload slot1 rack1. RETURN.

Scan next X1 true state2. pendingUnload: rackX? false until 22. ovenIn1 remains true, temp update. At t+13, slotOcc false. oven exit loop clears ovenIn1. highTime final. pendingUnload still true. At t+22, rackOcc true, X1 false. robotState2 -> jobFinished true before transitions? Order: robot state sees X1 false, jobFinished true. transitions: pendingUnload sees rackOcc true, sets rackIn1 true, pendingUnload false. oven exit maybe already. jobFinished block pendingUnload false, activeJob0. canStart true. Good.

But note: We compute robot state before transitions. At scan t+22, X1 false, rackOcc true. jobFinished true. Transitions set rackIn. Good.

Send: rackIn1 true, rackOcc true. Later canStart, sendRack if pyro <=49.5. Start send. activeJob3, pendingSend. At t+12, rackOcc false, X1 false. robot state jobFinished. transitions rack exit: rackIn1 AND NOT rackOcc -> false. jobFinished block rackIn false. activeJob0. Good.

Now, what if rackOcc becomes true before X1 false? It says reaches rack at 22 and job probably finishes at 22. If rackOcc true while X1 true, pendingUnload sets rackIn true. OK. At X1 false, jobFinished. Good.

What if slotOcc false before X1 false, ovenIn cleared. OK.

Now, potential bug: In jobFinished block for unload, we set `pendingUnload := FALSE;` but transitions may have already. OK.

Potential bug: In rack sync, if rackOcc true and rackIn false, set true. This could set rackIn true for a rack place that is occupied by a part that is currently being unloaded but pendingUnload false? OK. If a part is on rack but we didn't track, it can be sent. Good.

Potential bug: In oven exit loop, if ovenIn[i] true and slotOcc false, clear. But what if slotOcc false because we just started load? ovenIn false. OK. What if slotOcc false during unload but part still in robot; clear. OK.

Potential bug: If a part is in oven and robot is unloading it, ovenHighTime continues to update while slotOcc true. At slotOcc false scan, we clear before temp update (since transitions before temp). Thus we do not add 0.1 for that scan. If part left at beginning of scan, correct. If part left at end of previous interval, previous scan counted. Good.

Potential bug: If part enters slot at beginning of scan, transitions set ovenIn, then temp update adds 0.1. If part entered at beginning, correct. If entered at end of previous interval, previous scan didn't count. Good.

Now, think about load door cooling and part temp initialization. If slotOcc true at t=16, airFilter maybe low due door. Part temp starts 25 and updates with low air. Good.

Now, scheduling of loads: We load when idle, no urgent, no send, infeed, empty slot, emptyRack>=2, no high>=130. This may load parts one at a time. But what if robot just finished load, X1 false, same scan can start next load. It will. Good. It will fill 4 slots with back-to-back loads (16s each). There is no idle. Door openings: each load opens door 6-16. While loading second, first part in oven (if slot occupied at end of first? Wait first load finishes at 16, second load starts immediately at 16. Door for first closed at 16, door for second opens at 22? Job2 start 16, door 22-32. So first part experiences door open from 22-32. OK. Load intervals 16.

Could there be overlap door? No robot one job.

Now, need consider that oven air after each load door open recovers. D10 tracks.

Now, possible improvement: Stagger loading not immediate? Immediate gives 16s stagger. Good.

Now, if infeed part waiting but D0 changes? It should be current part. We use D0 at load. Good.

Now, if D1 decrements after load command or after job complete? It says parts still to load, including waiting one. Plant likely updates when part loaded? If X0 becomes false at job start or completion? We don't rely except X0. If X0 becomes false during load job, our load condition won't start new load until X0 true. If next part not waiting, OK. If X0 false but D1>0, maybe next part will arrive later. Wait.

Now, completion: When all parts sent, X0 false, D1=0, oven slots false, rack places false. canStart true, no jobs. Idle. Good.

Now, safety: "A job the cell cannot do (empty slot, occupied place, robot busy) is refused as unsafe." We must not start. But what about starting unload when slot occupied but part not baked? It's a process rule, not "cannot do"? It says process rules graded same way; any breach fails. So we must ensure baked. We do.

What about starting send when rack occupied but part >50? Process rule. We do.

Now, possible hidden requirement: The robot job is refused as unsafe if empty slot, occupied place, robot busy. It might also refuse if D20/D21/D22 invalid. We set valid.

Now, think about exact durations and X1. Load duration maybe not 16? It says load opens door from 6 to 16 after start. It doesn't explicitly say load takes 16s, but likely. Unload total 22 (part reaches rack at 22). Send 12. We rely on X1 for busy, not durations. Good.

Now, possible issue: D2 last job finished could be used to know when part leaves slot? But X slot enough.

Now, need maybe track oven highTime for parts that are in oven but slot X false due pending load? Not.

Now, let's consider using `D2` to confirm job completion instead of X1 to avoid stuck if X1 glitches. But X1 is reliable. Could combine: robotState=1: if X1 OR D2=activeJob? But old D2 risk. We can record `d2AtCommand`? If D2 changes to activeJob, job finished. But not needed.

Could use `D2` in state1 to detect if job finished without X1 (e.g., if X1 didn't turn true). But old D2 risk. We can store `lastD2` when command? If D2 equals activeJob and D2 !== lastD2? If old equals, no change. Use `d2Prev`? Overkill. Trust X1.

Now, ST variable declarations: We need include all locals. Let's list final variables:
PROGRAM THM_O02
VAR
  // persistent
  ovenIn : ARRAY[1..4] OF BOOL := FALSE;
  ovenType : ARRAY[1..4] OF INT := 1;
  ovenTemp : ARRAY[1..4] OF REAL := 25.0;
  ovenHighTime : ARRAY[1..4] OF REAL := 0.0;
  rackIn : ARRAY[1..6] OF BOOL := FALSE;
  pendingLoad : BOOL := FALSE;
  pendingLoadSlot : INT := 0;
  pendingLoadType : INT := 1;
  pendingUnload : BOOL := FALSE;
  pendingUnloadSlot : INT := 0;
  pendingUnloadRack : INT := 0;
  pendingSend : BOOL := FALSE;
  pendingSendRack : INT := 0;
  robotState : INT := 0;
  activeJob : INT := 0;
  airFilter : REAL := 205.0;
  airInit : BOOL := FALSE;
  // locals
  i : INT := 0;
  r : INT := 0;
  slotOcc : BOOL := FALSE;
  rackOcc : BOOL := FALSE;
  pyroD : DINT := 0;
  tempC : REAL := 0.0;
  airC : REAL := 0.0;
  alpha : REAL := 0.2;
  tau : REAL := 150.0;
  emptyRackCount : INT := 0;
  firstEmptyRack : INT := 0;
  urgentSlot : INT := 0;
  bestHigh : REAL := 0.0;
  emptySlot : INT := 0;
  sendRack : INT := 0;
  bestPyro : REAL := 1000.0;
  canStart : BOOL := FALSE;
  loadAllowed : BOOL := FALSE;
  highTooClose : BOOL := FALSE;
  jobFinished : BOOL := FALSE;
END_VAR

Need maybe `ovenHighFlag` if using hysteresis. If simple threshold, no. We can remove. If we want hysteresis, include. Let's decide. Simple threshold with filter. Use no flag. Then ovenHighTime only increments when temp>=180.0. Good.

But if temp dips due noise, highTime stops; may undercount min, causing delayed unload, overbake risk? Undercount makes us wait longer, overbake. But if dip is noise and actual still high, undercount. Filter smooths. Could use hysteresis to avoid false dips. Which is safer? For overbake, avoid undercount. Hysteresis hold at 179.0 prevents stopping on small dips. For underbake, hysteresis latch at 180.5 delays start and hold counts below 180.0. Trade. Since overbake max critical, hysteresis that overcounts a bit may be safer. Min margin 20s. Use hysteresis with latch 180.0? Hold 179.5? Let's design:
- highFlag false.
- If highFlag false and temp >= 180.0 THEN highFlag := TRUE.
- If highFlag true and temp < 179.5 THEN highFlag := FALSE.
- Count when highFlag true.
This avoids false dips below 180 but still counts small dips to 179.5. It doesn't delay start (latch 180). Overcount if actual 179.7 and estimate 179.6? Not count. If estimate noise 0.1, small. Use this. It may count when actual just below 180 for short dips. Margin 20s. OK. Add ovenHighFlag array.

If temp starts 25, highFlag false. When reaches 180, true. If door cooling drops to 179.6, remains true, counts. If actual below 180, overcount maybe. But door cooling real; if actual 179.6, not high, but close. Overcount could lead to underbake if prolonged below 180 while counting. Door cooling events last ~60s; if part hovers 179.6, overcount could be significant. But if actual 179.6, it's not high, and may take time to reach 180. Counting it as high could cause min underbake. However, our target 140 with 20 margin. If overcount 20s, actual 120? Could fail. Hmm.

Maybe simple threshold is more accurate. Filter reduces noise. Use simple threshold. Undercount risk from noise small. Let's use simple threshold to avoid overcount. But if estimate oscillates around 180 due air noise, simple threshold may count only half, undercount, delaying unload (overbake). Hysteresis would count more, safer for max. Which risk larger? Part temp estimate stable due large tau, air filter. Oscillation around 180 unlikely except when slowly crossing. If slowly crossing, counting when >=180 is correct. Noise 0.1C, threshold maybe. Use simple.

Let's use simple threshold but with a small epsilon: count when `ovenTemp[i] >= 180.0`. No flag. Then highTime can increase/decrease? It only increases; if temp drops, no increment. If later temp rises, continues from previous (accumulated). That matches "time counts while at 180 or more" (cumulative). Good.

No ovenHighFlag needed.

But if temp estimate has a false spike above 180 early, highTime increments a bit. Filter prevents. OK.

Now, constants in code: Use literal numbers. Could define `targetUnload := 140.0; emergencyUnload := 185.0; loadHold := 130.0; sendTemp := 49.5;` as VAR constants? We can just use literals.

Need maybe if ovenHighTime exceeds 210 due algorithm fail. Could force unload even if no rack? Cannot if no rack. But if no rack, unsafe? We reserve. If it happens, program may fail. Could maybe when highTime >= 200 and no rack, stop? no.

Now, let's refine loadAllowed highTooClose. We need check any ovenIn part with slotOcc and ovenHighTime >= 130.0. If true, don't load. But what if highTime >=130 but part will not reach target soon because temp low? Still robot should be free to unload if target; loading could delay. OK.

What if highTime >=130 but there are multiple parts and one target, priority unload. Load prohibited anyway.

Send: We might start send if no urgent. But if highTooClose and emptyRackCount > 0? Send 12s delay. OK. Could also if highTooClose and sendRack exists, maybe send to free rack. Good.

Now, compute urgentSlot: Eligible if ovenHighTime >= 140.0 OR >= 185.0 (140 enough). Use `ovenHighTime[i] >= 140.0`. But emergency 185 not needed. However if highTime 180 but no rack? no. Use 140. Maybe add emergency condition if highTime >= 185.0 even if? same. Use 140.

But if highTime is 139.9 and will be 140 next scan, no urgent. OK.

Now, what if highTime is 140 but ovenTemp is low and highTime not increasing; unload now. OK.

Now, what if highTime is 140 but slot occupied sensor false? ovenIn should false. No.

Now, selection of bestHigh: Initialize 0. If eligible and highTime > bestHigh, choose. If highTime exactly 140 and best 0, choose. If multiple same, first. OK.

Now, load empty slot: choose first empty per X. But if pendingLoad true? canStart false if activeJob. OK.

Now, emptyRackCount: If firstEmptyRack 0 but emptyRackCount >0? set. OK.

Now, send selection: Use `rackOcc AND rackIn[r] AND pyroD > 0 AND tempC <= 49.5`. Choose lowest temp. If two, lowest. If pyroD=0, skip. If tempC NaN? no.

Now, if rackOcc true but rackIn false, rack sync sets true before send selection? We have rack sync in transitions before start. So rackIn true. Good.

Now, if a rack place is occupied but not tracked, rack sync sets true, send possible. Good.

Now, if a rack place is empty but rackIn true (sensor false), rack exit clears before start. Good.

Now, if an oven slot is occupied but ovenIn false, not unloading. Could maybe set a "time since occupancy" and use emergency based on D10? Not. But rack sync analog for oven? Could we infer type from D0 of last loaded? We can maintain `lastLoadType` and `lastLoadSlot`? If unexpected occupancy, maybe use lastLoadType if no pending. But if multiple unexpected? Not. Let's add a fallback: If slotOcc true and NOT ovenIn[i] and NOT pendingLoad (or pending slot different), we can set ovenIn[i] with type=3? But risk. Maybe better to set type=1? Which is safer? If actual type3 and we use type1, we will unload too early -> underbake. If actual type1 and we use type3, we may unload too late -> overbake. Overbake maybe more likely? Both fail. But unexpected shouldn't happen. Could avoid setting, but stuck. If stuck, fail completion. Maybe set with type=3 and also highTime=0; will take long. If actual fast, overbake. Set type=1 could underbake. No win. Could use a middle type=2. If actual 1, delay by 250 vs150, overbake? Actual fast might overbake. If actual 3, earlier than 400, underbake? Type2 might be balanced. But no.

Could track occupancy time and air temperature to estimate type-independent highTime? We can track part temp with all three types? Not know. Maybe use most conservative for min? For process, we need ensure min. If unknown, assume slowest to avoid underbake, but overbake. Assume fastest to avoid overbake, but underbake. Since max window 210, min 120. For type1, total ~416; type3 ~910. If unknown and we assume type1, a type3 part would be unloaded at ~416, underbake. If assume type3, a type1 part may overbake if held until type3 ready. But if we also unload when highTime (estimated with type3) target, for actual type1 its estimated highTime will be much lower? Let's see: actual type1 temp follows tau150, but we simulate tau400. Our estimated temp will be lower than actual, highTime delayed. We might hold actual type1 too long, overbake. So assume slow is unsafe for fast. Assume fast unsafe for slow. No good.

But unexpected should not happen. We'll not fallback.

Need ensure pendingLoad type stored correctly. D0 is type of waiting part. If D0 changes before job completes? It should not. We store.

Now, possible issue: D0 is input type of waiting part; if X0 false, D0=0. We check D0 1..3.

Now, code style: Need no trailing commas. Use semicolons after statements. In ST, array initialization with `FALSE` for whole array? `ovenIn : ARRAY[1..4] OF BOOL := FALSE;` I think allowed. If not, could write `ovenIn : ARRAY[1..4] OF BOOL;` and initialize in code at start? But outputs/internal keep; initial all false anyway. Everything starts at FALSE/0. So we can omit initial values to be safe. But supported with initial values. Omitting simpler. For ovenTemp, default 0, but we set when part loaded. airFilter default 0 but we set. No need initial. But `airFilter` default 0; if D10 invalid, use guard. OK. We can declare without initial values. However, `ovenType` default 0; when part loaded set. OK.

But `airInit` default FALSE. OK.

Let's declare:
VAR
  ovenIn : ARRAY[1..4] OF BOOL;
  ovenType : ARRAY[1..4] OF INT;
  ovenTemp : ARRAY[1..4] OF REAL;
  ovenHighTime : ARRAY[1..4] OF REAL;
  rackIn : ARRAY[1..6] OF BOOL;
  pendingLoad : BOOL;
  ...
  airFilter : REAL;
  airInit : BOOL;
  ...
END_VAR

Everything starts FALSE/0. Good.

Need maybe `ovenTemp` default 0, but when set to 25.

Now, guard for air:
airC := DINT_TO_REAL(D10) / 100.0;
IF airC < 10.0 OR airC > 250.0 THEN
  IF airInit THEN
    // keep previous
  ELSE
    airFilter := 205.0;
    airInit := TRUE;
  END_IF;
ELSE
  IF NOT airInit THEN
    airFilter := airC;
    airInit := TRUE;
  ELSE
    airFilter := airFilter + (airC - airFilter) * 0.2;
  END_IF;
END_IF;
// clamp
IF airFilter < 0.0 THEN airFilter := 0.0; END_IF;
IF airFilter > 250.0 THEN airFilter := 250.0; END_IF;

If D10=0 first, airFilter 205. If later D10=0, keep previous. Good.

But if oven air legitimately drops to 25, airC=25 >10, OK. If room 20, >10. Good.

Now, part temp update: use `dtTau := 0.1 / tau;` But 0.1/tau REAL. OK.

If tau=0? We set for type else 250.

Case type:
CASE ovenType[i] OF
  1: tau := 150.0;
  2: tau := 250.0;
  3: tau := 400.0;
  ELSE: tau := 250.0;
END_CASE;

Now, highTime increment:
IF ovenTemp[i] >= 180.0 THEN
  ovenHighTime[i] := ovenHighTime[i] + 0.1;
END_IF;

Should we cap highTime at 300? Not needed.

Now, robot state and jobFinished. Need define `jobFinished` local.

At top after air:
jobFinished := FALSE;
IF robotState = 1 THEN
  IF X1 THEN robotState := 2; END_IF;
ELSIF robotState = 2 THEN
  IF NOT X1 THEN
    robotState := 0;
    jobFinished := TRUE;
  END_IF;
END_IF;

But if robotState=1 and X1 true for first scan, state2. If X1 remains true. Good.

What if robotState=2 and X1 false at the same scan we start a new job? We start after this block. OK.

Now, transitions. Need maybe use `pendingLoadSlot` after jobFinished? In jobFinished block, activeJob still old. Good.

Let's write CASE for slotOcc repeated. To reduce code, could use IF chain. CASE OK.

Pending load entry:
IF pendingLoad THEN
  CASE pendingLoadSlot OF
    1: slotOcc := X10;
    2: slotOcc := X11;
    3: slotOcc := X12;
    4: slotOcc := X13;
    ELSE: slotOcc := FALSE;
  END_CASE;
  IF slotOcc THEN
    IF NOT ovenIn[pendingLoadSlot] THEN
      ovenIn[pendingLoadSlot] := TRUE;
      ovenType[pendingLoadSlot] := pendingLoadType;
      ovenTemp[pendingLoadSlot] := 25.0;
      ovenHighTime[pendingLoadSlot] := 0.0;
    END_IF;
    pendingLoad := FALSE;
  END_IF;
END_IF;

Oven exit:
FOR i := 1 TO 4 DO
  CASE i OF
    1: slotOcc := X10;
    2: slotOcc := X11;
    3: slotOcc := X12;
    4: slotOcc := X13;
  END_CASE;
  IF ovenIn[i] AND NOT slotOcc THEN
    ovenIn[i] := FALSE;
  END_IF;
END_FOR;

Rack arrival:
IF pendingUnload THEN
  CASE pendingUnloadRack OF
    1: rackOcc := X20;
    2: rackOcc := X21;
    3: rackOcc := X22;
    4: rackOcc := X23;
    5: rackOcc := X24;
    6: rackOcc := X25;
    ELSE: rackOcc := FALSE;
  END_CASE;
  IF rackOcc THEN
    rackIn[pendingUnloadRack] := TRUE;
    pendingUnload := FALSE;
  END_IF;
END_IF;

Rack sync:
FOR r := 1 TO 6 DO
  CASE r OF
    1: rackOcc := X20;
    2: rackOcc := X21;
    3: rackOcc := X22;
    4: rackOcc := X23;
    5: rackOcc := X24;
    6: rackOcc := X25;
  END_CASE;
  IF rackOcc AND NOT rackIn[r] THEN
    rackIn[r] := TRUE;
  END_IF;
END_FOR;

Rack exit:
FOR r := 1 TO 6 DO
  CASE r OF ... rackOcc
  END_CASE;
  IF rackIn[r] AND NOT rackOcc THEN
    rackIn[r] := FALSE;
  END_IF;
END_FOR;

JobFinished block:
IF jobFinished THEN
  CASE activeJob OF
    1:
      pendingLoad := FALSE;
      IF pendingLoadSlot <> 0 THEN
        CASE pendingLoadSlot OF
          1: slotOcc := X10;
          2: slotOcc := X11;
          3: slotOcc := X12;
          4: slotOcc := X13;
          ELSE: slotOcc := FALSE;
        END_CASE;
        IF slotOcc AND NOT ovenIn[pendingLoadSlot] THEN
          ovenIn[pendingLoadSlot] := TRUE;
          ovenType[pendingLoadSlot] := pendingLoadType;
          ovenTemp[pendingLoadSlot] := 25.0;
          ovenHighTime[pendingLoadSlot] := 0.0;
        END_IF;
      END_IF;
    2:
      pendingUnload := FALSE;
      IF pendingUnloadRack <> 0 THEN
        CASE pendingUnloadRack OF
          1: rackOcc := X20;
          ...
        END_CASE;
        IF rackOcc AND NOT rackIn[pendingUnloadRack] THEN
          rackIn[pendingUnloadRack] := TRUE;
        END_IF;
      END_IF;
    3:
      pendingSend := FALSE;
      IF pendingSendRack <> 0 THEN
        rackIn[pendingSendRack] := FALSE;
      END_IF;
  END_CASE;
  activeJob := 0;
END_IF;

Note: For jobFinished unload, if pendingUnloadSlot part still ovenIn and slotOcc false, oven exit already cleared. If slotOcc true, keep. OK.

Now, temp update after jobFinished:
FOR i := 1 TO 4 DO
  IF ovenIn[i] THEN
    CASE i OF ... slotOcc
    END_CASE;
    IF slotOcc THEN
      CASE ovenType[i] OF ... tau
      END_CASE;
      tempC := ovenTemp[i] + (airFilter - ovenTemp[i]) * (0.1 / tau);
      IF tempC < 0.0 THEN tempC := 0.0; END_IF;
      IF tempC > 250.0 THEN tempC := 250.0; END_IF;
      ovenTemp[i] := tempC;
      IF ovenTemp[i] >= 180.0 THEN
        ovenHighTime[i] := ovenHighTime[i] + 0.1;
      END_IF;
    END_IF;
  END_IF;
END_FOR;

If ovenIn true but slotOcc false (shouldn't), no update. It will be cleared next? It was cleared before. OK.

Now, start decisions. Need compute emptyRackCount and firstEmptyRack. Could compute before urgent? Order doesn't matter. Use rackOcc.

emptyRackCount := 0; firstEmptyRack := 0;
FOR r := 1 TO 6 DO
  CASE r OF ... rackOcc
  END_CASE;
  IF NOT rackOcc THEN
    emptyRackCount := emptyRackCount + 1;
    IF firstEmptyRack = 0 THEN firstEmptyRack := r; END_IF;
  END_IF;
END_FOR;

canStart := (activeJob = 0) AND (robotState = 0) AND (NOT X1);

Urgent:
urgentSlot := 0; bestHigh := 0.0;
FOR i := 1 TO 4 DO
  CASE i OF ... slotOcc
  END_CASE;
  IF ovenIn[i] AND slotOcc AND ovenHighTime[i] >= 140.0 THEN
    IF ovenHighTime[i] > bestHigh THEN
      bestHigh := ovenHighTime[i];
      urgentSlot := i;
    END_IF;
  END_IF;
END_FOR;

If canStart and emptyRackCount > 0 and urgentSlot <> 0, start unload. But what if urgentSlot's slotOcc true but rack firstEmpty empty. OK.

Set D21 := INT_TO_DINT(urgentSlot); D22 := INT_TO_DINT(firstEmptyRack); D20 := 2; Y1 := TRUE; activeJob := 2; robotState := 1; pendingUnload := TRUE; pendingUnloadSlot := urgentSlot; pendingUnloadRack := firstEmptyRack; RETURN;

Need ensure if firstEmptyRack=0? emptyRackCount>0 implies. OK.

Send:
sendRack := 0; bestPyro := 1000.0;
FOR r := 1 TO 6 DO
  CASE r OF
    1: rackOcc := X20; pyroD := D40;
    2: rackOcc := X21; pyroD := D41;
    ...
  END_CASE;
  IF rackOcc AND rackIn[r] AND pyroD > 0 THEN
    tempC := DINT_TO_REAL(pyroD) / 100.0;
    IF tempC <= 49.5 THEN
      IF tempC < bestPyro THEN
        bestPyro := tempC;
        sendRack := r;
      END_IF;
    END_IF;
  END_IF;
END_FOR;

If canStart and sendRack <> 0, start send. But should we send if there is an urgent but no empty rack? The previous unload block would have found emptyRackCount=0, so no. Then send. Good.

D20:=3; D21:=1; D22:=INT_TO_DINT(sendRack); Y1:=TRUE; activeJob:=3; robotState:=1; pendingSend:=TRUE; pendingSendRack:=sendRack; RETURN;

Load:
emptySlot := 0;
loadAllowed := X0 AND (D1 > 0) AND (D0 >= 1) AND (D0 <= 3) AND (emptyRackCount >= 2);
IF loadAllowed THEN
  highTooClose := FALSE;
  FOR i := 1 TO 4 DO
    CASE i OF ... slotOcc
    END_CASE;
    IF ovenIn[i] AND slotOcc AND ovenHighTime[i] >= 130.0 THEN
      highTooClose := TRUE;
    END_IF;
  END_FOR;
  IF highTooClose THEN loadAllowed := FALSE; END_IF;
END_IF;
IF loadAllowed THEN
  FOR i := 1 TO 4 DO
    CASE i OF ... slotOcc
    END_CASE;
    IF NOT slotOcc AND emptySlot = 0 THEN emptySlot := i; END_IF;
  END_FOR;
END_IF;

If canStart AND loadAllowed AND emptySlot <> 0:
  D20:=1; D21:=INT_TO_DINT(emptySlot); D22:=1; Y1:=TRUE; activeJob:=1; robotState:=1; pendingLoad:=TRUE; pendingLoadSlot:=emptySlot; pendingLoadType:=DINT_TO_INT(D0); RETURN;

Need if D0 DINT to INT: `pendingLoadType := DINT_TO_INT(D0);`.

Potential issue: If D1 > 0 but X0 false, no load. If X0 true but D1=0, no.

Now, if no start, program ends. Y1 false from top.

Need maybe set D20/D21/D22 to 0 at top; if we RETURN after start, they set. Good.

Now, consider if `canStart` true but `X1` false and `activeJob=0`, but `robotState` maybe 1? We set robotState 0 when finish. If state1 stuck, activeJob nonzero. OK.

Now, potential bug: At top we set D20:=0; D21:=0; D22:=0. If robot is busy and Y1 false, OK. But if robot uses D20 value while Y1 false? no. If it requires D21 1..4 even when Y1 false? no.

Now, check ST syntax for `D0 >= 1`: D0 DINT, 1 INT, OK.

Now, maybe IEC 61131-3 doesn't allow `AND` with mixed BOOL and expression? It does. `loadAllowed := X0 AND (D1 > 0) AND ...;` OK.

Now, possible issue: `DINT_TO_INT(D0)` if D0 is DINT. OK.

Now, possible issue: `REAL(D10)` vs `DINT_TO_REAL(D10)`. Use `DINT_TO_REAL`.

Now, possible issue: `0.1 / tau` where tau REAL, 0.1 REAL literal? In IEC, `0.1` is REAL. OK.

Now, possible issue: `1000.0` literal. OK.

Now, possible issue: CASE with multiple assignments in one branch: `1: rackOcc := X20; pyroD := D40;` OK.

Now, possible issue: `ELSE` in CASE for pendingLoadSlot. OK.

Now, possible issue: Variable `alpha` not used if hardcode 0.2. Remove or use. We can just hardcode 0.2.

Now, let's think about if D10 air temperature is in 0.1C, so 205C = 20500. `DINT_TO_REAL(D10)/100.0` gives 205.0. Good.

Pyrometer 50C = 5000. 49.5C = 4950. We use tempC <=49.5. If pyroD=4950, tempC=49.5. OK.

Bake 180C = 180.0.

Now, maybe part temperature inside oven should be estimated using oven air temperature in D10 directly in 0.1C to avoid conversion? We use C.

Now, consider door cooling effect on part during unload: The part leaves slot at 13s. The job opens door 6-16. The part is in oven during door open 6-13. Our X slot true until 13. AirFilter drops. Part temp updates. Good.

Now, one subtle issue: When we start an unload, the part remains in slot until 13s. Our highTime may reach 140 at job start, but during door open, air drops, part temp may fall below 180, highTime stops. It may not overbake. Good. If highTime was 185, it unloads; during door open maybe below. OK.

Now, another subtle issue: The oven air temperature D10 may be affected by the presence of parts? Not specified. Use given.

Now, think about verifier's 5 conditions with varying device parameters/timings. They may change robot job durations, door open times, cooling rates? It says device parameters, timings and sequence vary inside ranges: 6-12 parts, time limit. Maybe door open durations vary? We rely on X and D10, not exact. But we assume unload part leaves slot when X false; grade at that time. Good. We assume load slot occupied when X true. Good. We don't rely on 6/16/22. Send duration not relied. Good.

What if robot load duration differs, slot X true at different time. We adapt.

What if oven controller heating rate differs? D10 adapts.

What if part time constants differ? Spec says types fixed 150/250/400. Device parameters vary? It says device parameters, timings and sequence vary inside ranges: maybe only counts, types order, time limit. It says parts types D0 1,2,3. Tau likely fixed. OK.

What if oven air setpoint 205 varies? D10.

Now, potential issue: Our estimate of part temperature uses airFilter, which is a filtered version of D10. If the plant's part temperature model uses actual air without noise, filtering improves. But if D10 is the actual air (noise just quantization), filtering may lag. Alpha 0.2 0.5s. OK.

Now, maybe scan is 0.1s plant time, but our program executed once per scan. We use 0.1 increments. Good.

Now, need ensure no unbounded while. None.

Now, could there be a scan where `airC` is NaN? no.

Now, let's consider if D10 is 0 for first many scans until oven heats? It says oven controller holds 205, D10 about 205. If D10=0 initial, our airFilter 205. If actual 0, our estimate wrong high. But plant likely not. Guard only <10. If actual oven off 0, part won't bake; but completion? Not.

Now, maybe room temperature 25C, door open air falls toward room with tau 60s. D10 could drop to 25. >10. OK.

Now, potential issue: We use `airC > 250.0` as invalid. Oven max 205, maybe sensor noise <210. If device parameter setpoint higher? Spec 205. OK. If airC=300 invalid, keep. Fine.

Now, let's think about using all 4 slots and rack 6. Our load condition requires emptyRackCount >=2. Suppose there are 6 parts, all type1. Load 4, unload 4 to rack (rack4), load 2 (rack4, oven2) because emptyRack>=2? After unloading 4, rack4, oven0, infeed 2. emptyRack=2, load allowed. Load 2, oven2 rack4. Then unload them, rack6. No oven. Then sends. Good. Max rack6? Wait after first batch rack4, load 2, then unload 2 -> rack6. But our rule before unload? We allow unload regardless. So rack can become 6. But when rack6, oven0, no urgent. Then sends. If oven not empty, rack6 risk. Could happen: rack4, oven4, no empty? emptyRack=2, can load? oven full no. Unload one -> rack5 oven3. emptyRack=1. No load. Unload another -> rack6 oven2. Now oven parts may become urgent while rack full. But can this happen? Let's simulate with first batch 4 type1, second batch 2. After first batch unloads, rack4, oven0. Load 2, oven2 rack4. Those 2 will unload after ~450s. During that time, first rack parts may send. If sends keep up, rack not 6. But if sends not keep up, rack4 + 2 unloads = rack6 while oven0. No urgent. OK.

Could rack6 occur while oven>0? Suppose rack4, oven4, emptyRack2. We don't load (full). Unload one -> rack5 oven3, empty1. We cannot load. Unload another -> rack6 oven2, empty0. Now oven2 may be urgent. If no rack part cooled to send, overbake risk. But why rack4 before unloading? Rack4 from previous batch not sent. If sends slow, possible. Our reserve before load prevented rack5 when oven4? Wait sequence: rack4, oven4, empty2. We didn't load because full. But rack4 already. If we allow unload, rack can go to 6 while oven2. To prevent rack full while oven parts, we might need limit rack occupancy before allowing unloads? Can't unload into occupied. We could avoid having rack4 and oven4 by reserving more empty before loading? If we required emptyRackCount >=3 before load, then with 4 slots max rack? Let's analyze.

We need ensure that even if all oven parts unload before sends, there is always an empty rack for the last urgent. Since max oven 4, we need at least 4 empty rack places when 4 parts are in oven that may unload before sends? Or at least enough to unload all without send? But sends will occur. To guarantee no overbake, we need an empty rack whenever a part becomes urgent. If rack becomes full and no send, fail. We can prevent by limiting rack occupancy based on number of oven parts. For N oven parts, if none of them can be sent to outfeed? Actually rack parts may need send. To be safe, require emptyRackCount >= N_oven + 1? But that may be too conservative. With 4 oven, need 5 empty, rack max1. Not enough throughput.

But we can rely on sends. Need ensure send rate. But to be safe, maybe reserve 2 empty (emptyRack>=2) before load, but as seen rack can still fill to 6 if we started with rack4 oven4. To avoid starting with rack4 oven4, require emptyRackCount >= (number of empty oven slots?) Hmm.

Let's model maximum rack occupancy under our load rule emptyRack>=2. It can reach 6 while oven2 as above if rack4 oven4. How did rack4 oven4 arise? It could arise from previous batch while loading second batch: rack4, oven0, empty2, load 4? But infeed only 2 in this example. For 12 parts, after first batch rack4, oven0, load 4 (emptyRack=2) -> rack4 oven4. Yes! Then unloads can fill rack6 while oven2. This is a real risk if sends don't free rack before the second batch parts become urgent. But sends from first batch should free rack as they cool. If first batch parts cool to 50 quickly, rack empties. If not, risk.

We need a more robust rack management to ensure at least one empty rack when oven parts urgent. Perhaps use a policy: do not allow rack occupancy to exceed `6 - ovenCount`? That would keep all unloading possible without sends. But ovenCount up to4, rack max2? Too conservative. Maybe `rackOccupied <= 4` always (empty>=2) before loading, but after unloads it can exceed. We could also delay unloads? No, urgent. We could prioritize sending when rackOccupied >=4, before unloads become urgent. Our send priority only when no urgent. If rack4 and oven4, no urgent yet, we will send cooled parts (if any) before loading? Actually load only when idle. If robot idle and rack4, oven not full? It may send if cooled. If no part cooled, it may load? loadAllowed requires emptyRack>=2, so with rack4 empty2, load allowed. That could lead to rack4 oven4. Maybe we should require emptyRackCount >= 3 before loading (rack max3) to give more buffer. Then rack4 oven4 cannot arise. Max rack? If rack3, load 4 -> rack3 oven4. Unload all before sends -> rack7 impossible (only 6). It will reach rack6 oven1. Empty0. Still risk with oven1 urgent. But need 4 empty to unload 4 without sends. Reserve 3 gives empty3, after 3 unloads rack6 oven1. If that one urgent and no send, fail. Reserve 4 (empty>=4) -> rack2 oven4, after 4 unloads rack6 oven0. No oven urgent. But throughput? Max rack2, maybe too low. But 12 parts, 2h? If cooling slow, maybe fail.

Alternative: Track number of oven parts and their highTime; if rack empty count is insufficient to unload all currently oven parts before sends, maybe don't load more. But sends will happen. Need dynamic.

Could use a "rack reservation" for urgent parts: If there are k oven parts with highTime >= 120 (qualified), ensure at least k empty rack places? Because they may need unload soon. If not, prioritize sends. But if no empty and no send, can't. We can avoid loading when rack empty count is low relative to oven parts.

Let's define a safe load condition: `emptyRackCount >= ovenOccupiedCount + 1`? That would require enough empty rack to unload all current oven parts plus one? With 4 oven, need 5 empty (rack max1). Too conservative. But maybe we don't need to unload all before sends; sends can happen concurrently. However, to guarantee without modeling cooling, yes. But 2h may still be enough? Max oven4, rack1. Process 12 parts: load 4, rack1 max. You can only have 1 part cooling at a time? Send robot, but rack1. Cooling sequential; 12*cooling time. If cooling 1000s, 12000 >7200. Not enough. So too conservative.

Need balance with process rules and time limit. The spec says 2h enough for sensible schedule. A sensible schedule likely uses 6 rack places, not 1. So we can't over-reserve. We need rely on cooling being sufficient. The safety rules include process rules; if cooling too slow, any schedule might fail? But verifier conditions likely designed so sensible schedule passes. We need sensible.

What is sensible? Use all 6 rack places, send as soon as <=50. Our policy with emptyRack>=2 is reasonable. The risk of rack full while oven urgent only if cooling is too slow or sends delayed. But if cooling is slow, maybe still pass because oven parts take long. The 2h limit chosen enough. We can improve by prioritizing sends when rack occupancy high, even if urgent not yet. Our current priority: unload if highTime>=140, else send. If rack has 4 occupied and oven 4, and no urgent, it will send cooled parts before loading (but load not needed if oven full). If rack 4 oven0, it will send if cooled before loading. Good. If no part cooled, it may load, leading risk. But if no part cooled, cooling slow. Maybe we should not load if rack occupancy >=4 and no rack part cooled? That would idle, maybe fail time. But to avoid overbake. Hmm.

Maybe use a dynamic rule: Don't load if `emptyRackCount < 2` (already). Also if `emptyRackCount == 2` and `ovenOccupiedCount >= 3` and no rack part cooled? Could still. But not necessary?

Let's estimate worst with emptyRack>=2 and cooling. Suppose cooling time to 50 is 1800s. 12 parts. Batch1 4, unload at ~1000 (type3). Rack4. They will send over time: first at 1000+1800? Actually parts reach rack at unload ~1000, send at 2800. Meanwhile batch1 oven empty. We can load batch2 at t=1000 (emptyRack=2, rack4). Batch2 ready at 2000. Rack4. Unload batch2 between 2000-2100, rack reaches 6 around 2100, oven maybe 0. Batch1 sends start 2800, so no oven urgent at rack full. OK. If batch2 ready sooner (type1 450), sequence: batch1 type1? Let's worst: batch1 type1 ready 450, rack4 by 500. Batch2 type3 loaded at 500, ready 1500. Rack4. Batch2 unloads at 1500, rack6 by 1600, oven0. Batch1 sends: if cooling 1800, first send 2300, after rack full. OK. If batch2 type1 too, ready 950, rack6 by 1000, oven0. Batch1 sends maybe 2300. No oven urgent at full. The risk is if second batch has parts still in oven when rack full. That happens if unloads of second batch happen while some still in oven and rack already 4. Rack full occurs after 2 unloads if rack4+2=6, leaving 2 in oven. For second batch 4, yes. If those 2 are urgent soon, but they just unloaded? Wait rack full after 2 unloads, 2 remaining. If they were ready at same time, they will be urgent within 66s, and rack full. But sends from first batch may not have started. Could overbake. However, if second batch parts are ready, first batch rack parts were loaded earlier, likely cooled and sent before second batch ready if cooling < (second ready - first unload). If cooling very long, second batch might be type3 long, first batch type1, gap large. If second batch type1, gap 450s. Cooling maybe >450. Then rack full while 2 type1 urgent. Overbake risk.

Example: 8 parts type1. Batch1 4 ready ~450, rack4. Batch2 4 loaded at 500, ready ~950. If cooling to 50 takes 1000s, no sends until 1450. Batch2 unloads at 950-1020, rack reaches 6 at 1020, 2 oven parts remaining with highTime ~140-170. Rack full, no sends until 1450 -> overbake. A sensible schedule would send? Can't, parts hot. But could avoid loading batch2 until some batch1 parts cool, even if oven idle. That adds idle but safe. Time limit? 8 parts, cooling 1000: batch1 450, wait until one cools at 1450 (send 12), then load batch2? Could load 4 while rack3? Maybe. Total maybe 450+1000+? <7200. For 12 parts, maybe OK. So we should delay loading when rack is nearly full and no sends available. Our emptyRack>=2 allowed loading at rack4 (empty2) before any sends, causing risk. Maybe require emptyRackCount >= 3 before loading (rack max3). In example, after batch1 rack4, cannot load until one sends (rack3). That waits. Safer. Max rack3 before load; after unloads can reach 7? Rack3 + 4 =7 but capacity 6, so it will reach 6 with 1 oven left. If 1 oven urgent and no send, fail but less. If cooling 1000, gap: batch1 ready 450, wait send 1450, load batch2, ready 2450, unloads reach rack6 at 2520 with 1 oven left, batch1 other sends at 2450? Actually first send at 1450, rack3. Load 4, rack3 oven4. Batch1 parts at rack: 3 remain, each ready to send at 1450+? They are on rack, send one at 1450, second at maybe 2450? If cooling 1000, second send 2450. Batch2 unloads 2450-2520, rack full with 1 oven left, second send at 2450 frees rack just in time. OK.

Require emptyRack>=3 seems safer. What about throughput? Max rack before load 3, but can be 6 during unload. 12 parts, cooling 1800. Batch1 ready 1000, rack4? Wait if load rule empty>=3, initial rack0 load 4. Unload batch1 -> rack4. To load batch2, need rack<=3, so wait until one sends (t=1000+1800=2800). Load batch2 at 2800, ready 3800. Rack3+? After loading 4, rack3 oven4. Batch1 remaining 3 will send at 2800,3800,4800. Batch2 unloads 3800, rack reaches 6 at 3866 with 1 oven left, second send at 3800 frees rack. OK. Total last ready 3800, last send maybe 3800+1800=5600. <7200. For type3 3 batches, maybe: batch1 ready 1000, wait send 2800, load batch2, ready 3800, wait? batch2 unload 3800, rack full, need send batch1 at 2800/3800/4800. Last send 5600. Total maybe 5600. OK.

If cooling 3000: batch1 ready 1000, send 4000, load batch2 4000, ready 7000, time limit 7200 tight but maybe. But 2h enough for sensible? Maybe cooling not that slow.

Require emptyRack>=3 may be safer. Could require emptyRack>=4? Max rack2 before load. Throughput lower. For 12 type3 cooling 1800: batch1 ready 1000, wait two sends? rack2 before load: batch1 rack4, need rack<=2, wait two sends (t=2800,3800), load batch2 3800, ready 4800, last send 6600. OK. Cooling 3000: wait two sends 7000, load 7000, ready 8000 fail. So >=3 better.

Let's adopt `emptyRackCount >= 3` for load. This means max rack occupancy 3 when loading. It reserves 3 empty rack places for current/future oven. Is that too many? 6 places, 3 reserve. Still 3 rack cooling concurrent. Throughput maybe OK.

But consider initial: load 4 with empty6. Unload 4 -> rack4. Need send one before next load. OK.

What if only 1-2 parts? No issue.

Could make dynamic: require emptyRackCount >= MAX(2, ovenCount)?? For oven0, 2; for oven4, 4? But before loading, ovenCount maybe 0. In example, after batch1 oven0 rack4, empty2. If require >=2, load. To prevent, require >=3 regardless. Simple.

Maybe require `emptyRackCount >= 3` only if there are at least 2 oven parts? But before loading oven0. We want delay if rack4. Use >=3.

Now, send priority: If emptyRackCount <3 and no urgent, send if possible. Good.

What if no part cooled and emptyRack<3, load prohibited. May idle. Safe.

Now, what if oven has 4 parts and rack3, empty3. They may unload to rack6 while oven0? Rack3+4=6, OK. If one oven part urgent after 4 unloads? oven0. Good. If unloads not all before urgent? They are sequential; rack6 after 3 unloads? Wait rack3 + 3 unloads =6, leaving 1 oven. The last one may be urgent. But the rack3 parts may be sent concurrently. If no sends, overbake last. But rack3 parts were loaded earlier; if cooling slow, maybe. Need reserve 4 to guarantee no oven with rack full. But time. We'll trust cooling.

Could add dynamic: If emptyRackCount == 3 and ovenCount == 4 and no send available? Unloads will fill to 6 with 1 left. If that one urgent and no send, fail. But if no send available, maybe we should not have loaded? But oven already. Could prioritize sends even if not urgent. We do send if no urgent. If no cooled, can't. Could wait before unloading? But urgent will come. No solution. So assume cooling.

Now, maybe outfeed temp threshold can be relaxed to 50 exactly to allow sends sooner. Use 49.5 margin. If cooling near 50, delay. Maybe use 50.0 to improve throughput. Safety says by pyrometer at 50 or less. If pyrometer reads 50.0, sending is allowed. If noise, maybe. Use 50.0? The safety rule: any part outfeed >50 fails. If pyrometer is the grading instrument, sending at 50.0 should pass. But if pyrometer noise, actual? It says by pyrometer. Use 50.0 to avoid delaying. But to be safe against pyrometer reading 50.1, use 49.5. Which is more likely to fail? If part cools slowly, using 49.5 may delay and cause overbake/rack full. Using 50.0 may send a part that pyrometer reads 50.0 (pass) or 50.0 but actual? Grader by pyrometer? I think pass. Use 50.0. But if pyrometer has noise, could read 50.0 when actual 50.5? It says by pyrometer, so maybe not. To maximize throughput, use `tempC <= 50.0`. Safety: "at 50 C or less (by its pyrometer)" So if pyrometer <=50, OK. Use 50.0. Could add small epsilon? `<= 50.0`. If pyroD=5000, send. Good.

If we want margin, 49.9? Use 50.0.

Now, bake thresholds: Use 140 target. If estimation error, maybe. Could use 135? Sequential risk? Let's keep 140.

Now, load prohibition highTooClose threshold. If target 140, use 125? To avoid delaying unloads. If highTime 130, load 16 ->146, OK. If highTime 125, 141. OK. Use 125? It may reduce idle. But if multiple parts, load delay plus sequential? If one part high 125, load 16, then it becomes urgent after load, OK. If two parts high 125/130, after load 16, both 141/146, robot unloads. OK. Use 125.0. If highTime 130 and robot busy load, 16s delay; max margin. OK. Let's set loadHold := 125.0. But if highTime 125 and part temp low, highTime may not increase, no issue. Use 130? Simpler. 130.

Now, send priority: If highTime >=140, unload. If no, send. If highTime 135 and send 12 ->147, OK. If highTime 139, send 12 ->151. OK. If multiple, maybe. Fine.

Now, need compute `ovenCount`? Not necessary. But maybe for load rule? We use emptyRackCount >=3.

Could also not load if `emptyRackCount >=3` but `D1` remaining parts > emptyRackCount + 4? No, future.

Now, let's think about time limit with emptyRack>=3. 12 parts all type3, cooling maybe 1800. Batch duration 910. Batch1 unload at 910, rack4. Need one send before batch2 load: send at 910+1800=2710. Load batch2 at 2710, ready 3620. Rack3 (one sent). Batch1 remaining sends at 3620? Actually second rack part sent at 3620, third 4530, fourth 5440. Batch2 unload 3620, rack from 3 to 6 by 3666, with one oven left. Second send at 3620 (just before/after) frees. Last batch2 part highTime maybe 140 at 3666, rack empty? send freed at 3620, yes. Load batch3? After batch2 unload, rack maybe 3? Let's approximate last sends 5440, 6350, 7260 >7200? Hmm. 12 parts type3 with cooling 1800 and reserve3 may exceed 2h? Let's calculate more carefully.

Assume type3 total from load to unload = 910 (to high 140? Actually highTime 140 after reach 180: total 790+140=930). Unload job 22 each, 4 parts ~988. Cooling time 1800 from rack to send. Send job 12 each.

Batch1 loaded at 0, unloads 930-1000, rack 4 at 1000.
Rack1 send at 930+1800=2730 (plus send 12). At 2730, rack3.
Load batch2 at 2730, unloads 3660-3732.
Rack1 (from batch2) send at 3660+1800=5460.
But batch1 rack2,3,4 were placed at ~952,974,996; send at 2752,2774,2796? Wait they all placed within 100s, cooling 1800, so sends at 2752,2774,2796, not 3620/4530. I mistakenly serialized cooling; cooling concurrent. Send robot serial 12s. So batch1 sends: 2730,2742,2754,2766. All done by 2766. Then load batch2 at 2766. Batch2 unloads 3696-3768, rack4. Batch2 sends at 5496-5556. Batch3 load when? After batch2 unloads, rack4, need one send before load? Batch2 first send at 5496. So load batch3 at 5496, unloads 6426-6498. Batch3 sends at 8226 >7200. Fail! But completion only every part sent, not baked. If cooling 1800, 12 type3 with 4 slots sequential batches and cooling serial? Actually batch3 parts sent at 8226, >2h. Is there a better schedule? 12 type3: bake time 930 per part. With 4 slots, 3 batches. If cooling is 1800, parts can cool in rack concurrently. Batch1 4 cool 1800, send 48s, done 2780. Batch2 can load at 1000? Wait rack capacity 6. Batch1 rack4. We can load batch2 at 1000 without waiting for send if rack has 2 empty. That's our original empty>=2. Then batch2 unloads 2000, rack6, batch1 sends at 2800-2850. Batch2 cool until 3800. Batch3 load? After batch2 unloads, rack maybe 2 (4 batch2 +? Let's simulate with empty>=2: Batch1 load 0-48, unload 930-1000, rack4. Load batch2 1000-1048, unload 2000-2072, rack6 (4 batch1 +2 batch2), oven2 batch2. Batch1 sends 2800-2850, rack2 (batch2). Load batch3 2850-2898, unload 3780-3852, rack6 (2 batch1? no batch1 sent all? batch1 all sent by 2850, so rack from batch2 4 + batch3 2 =6), oven2 batch3. Batch2 sends 3800-3850, rack2 batch3. Batch3 sends 5650-5700. Total <7200. Good! So empty>=2 passes for cooling 1800. empty>=3 would fail as above because waited for batch1 send before batch2, making batches serial. Thus empty>=3 too conservative for 2h.

We need allow loading when rack4 empty2 to pipeline. But then risk of rack full while oven urgent if cooling slow. However, in the above, cooling 1800, rack full at 2072 with 2 oven batch2. Batch1 sends at 2800, so oven urgent? Batch2 parts unloaded at 2000-2072, remaining 2 unloaded by 2072, oven0? Wait batch2 4: unloads start 2000, 2022, 2044, 2066, all done by 2072. Rack full after 2 unloads at 2044? Let's sequence: rack4. Unload b2 part1 at 2000 -> rack5. part2 at 2022 -> rack6. part3 at 2044 -> cannot? Wait emptyRackCount for unload requires >0. At 2044, rack6 empty0, but robot wants to unload part3? Our priority unload requires emptyRackCount>0. At 2044, rack full, no send (batch1 hot until 2800). It will idle, overbake part3/part4! Ah! Critical. In my earlier simulation, I assumed unloads continue to rack6 with 2 oven left, but robot cannot unload into occupied rack. It will be blocked at rack6 after 2 unloads, leaving 2 oven parts. They may overbake before batch1 sends. With empty>=2, we allowed loading batch2 when rack4, but then cannot complete all 4 unloads until a batch1 part sends. If cooling 1800, batch1 sends at 2800, while batch2 remaining parts highTime: unloaded at 2000,2022; part3 ready at 2044, part4 2066. At 2800, highTime for part3 ~1856? Huge overbake. Fail.

Thus we must avoid loading batch2 until rack has enough empty to unload all 4 batch2 parts before any send? Or until sends can keep up. With rack4, need 2 empty to unload 2? Actually to unload 4 parts, need 4 empty rack places, but sends can free. If no sends before batch2 parts become urgent, need 4 empty. At batch1 rack4, empty2. Loading batch2 creates 4 oven parts that will need 4 rack places. With only 2 empty, robot can unload 2 then block. So empty>=2 insufficient. Need either delay loading until rack has 4 empty (i.e., rack0) or ensure sends occur before block. In example, sending one batch1 part at 2800 is too late for batch2 urgent. If we load batch2 later, maybe.

We need a safe rack loading policy: Before loading, ensure enough empty rack places to handle the parts currently in oven plus new parts until sends can free? Since sends depend on cooling. A conservative policy: require emptyRackCount >= ovenOccupiedCount + 1? Let's analyze.

If currently N oven parts, and we load M new parts (up to 4-N), total N+M. To be able to unload all without sends, need emptyRackCount >= N+M. But sends may occur. For safety without modeling cooling, require emptyRackCount >= N+M. With N=4, no load. With N=0, require empty>=4 to load 4. This means after batch1 rack4, cannot load batch2 until 4 sends (rack0), which is very conservative. But maybe 2h? For type3 cooling 1800, batch1 sends 2730-2766, load batch2 2766, batch3 load after batch2 sends 5500, fail. So too conservative.

Need use cooling estimates? We have pyrometer, can predict when rack parts will be sendable. We can decide to load if rack parts will send before oven parts become urgent. We can estimate cooling? Not given, but we can observe pyrometer and maybe estimate time to 50. We can use current rack temperatures to predict. But spec doesn't give cooling dynamics. Could use simple linear? Risky.

Alternative schedule: Don't load full batch2 while rack4. Instead load only as many parts as empty rack can handle before unloading. With rack4 empty2, we can load up to 2 parts? If we load 2, total oven2, need 2 empty; can unload them to rack6, block? Actually rack4 + 2 unloads =6, oven0. OK. Then load no more until sends. This pipelines: batch1 rack4, load 2 batch2, unload to rack6, oven0. Then wait sends. This avoids overbake because no oven parts when rack full. For 12 parts, process in waves of 2? Time maybe longer but 2h? Let's estimate type3 cooling 1800. Batch1 4 ready 930, rack4. Load 2 (not 4) at 1000, ready 2000, unload 2000-2044, rack6. Wait sends batch1 at 2800-2850, rack2. Now load? rack2 oven0, empty4. Could load 4? rack2+4=6, oven0 after unloads, OK. Load 4 at 2850, ready 3780, unload to rack6. Wait sends batch2 (2 parts) at 3800-3850, rack2. Load last 2? rack2 empty4, load 2 at 3850, ready 4780, unload 4780-4802, rack4. Wait sends batch3 (4) at 5650-5700, then last 2 send 6580-6620. Total <7200. Good. This policy: limit number of oven parts such that current rack occupied + max oven parts <= 6 (i.e., emptyRackCount >= ovenCountAfterLoad). But we can load multiple; before loading, ensure emptyRackCount >= ovenOccupiedCount + 1? Let's derive.

If current oven count N, rack occupied R, empty E=6-R. If we load k parts, new oven N+k. To be able to unload all new and existing oven parts without sends, need E >= N+k. But existing oven parts may already be qualified; however if they need unload, they also need rack. For absolute safety, require E >= N+k. But if N=4, E=2, k=0. If N=0, E=2, require k<=2. So load up to 2. This policy ensures no oven parts when rack full. It may be safe and still pass 2h? Let's test worst type3 12, cooling maybe 1800, we saw OK ~6620. If cooling 3000, maybe: batch1 ready 930, rack4, load2 1000, ready2000, unload rack6. Wait sends batch1 3930-3954, rack2. Load4 3954, ready4884, unload rack6. Wait sends batch2 (2) 5000-5022, rack2. Load2 5022, ready5952, unload rack4. Wait sends batch3 (4) 7854 >7200. Fail. But if cooling 3000, maybe 2h not enough even with best schedule? Let's see best schedule 12 type3 bake 930, 4 slots. If cooling 3000, parts on rack 4 at 1000, send at 4000. You can load next 4 at 1000 (if rack capacity 6? rack4 empty2, cannot unload all 4; but if you only load 4, you need 4 rack places. Could unload 2 then block. But you could load 4 and unload 2, then the first rack part sends at 4000, unload third at 4000, fourth 4022, oven0. Remaining oven parts highTime? They were ready at 2000, by 4000 overbake. So must not load 4. Load 2, rack6, oven0. Then wait send. So throughput limited by cooling: 12 parts, 6 rack places, cooling 3000 => 12*3000/6=6000 plus bake 2 batches? Maybe 7000. Our conservative policy loaded 2,4,2 batches, last send 7854, maybe too slow. Better: load 2, then as soon as one send, load 2? Let's optimize: batch1 4 rack4 at 1000. Load 2 -> rack6 at 2000, oven0. First send at 4000, rack5. Could load 1? N=0, E=1, k<=1. Load1, ready5000, unload rack6. Second send 4012, rack5, load1, ready6000, unload rack6. Etc. This pipelines with rack6, oven1 max, no overbake. Total maybe: 12 parts, 6 rack capacity, cooling 3000, bake 930, robot. It might fit 7200. Our simple `E >= N+k` with k=1 when E=1 would allow. We can choose k = MIN(empty slots, empty rack count) if oven empty? More generally, choose number of parts to load such that `R + (N+k) <= 6`? That is `k <= 6 - R - N = E - N`. But E=6-R. If N>0, E-N may be less. However, existing N oven parts may not all need rack immediately; but safe.

Maybe policy: Only load if `emptyRackCount > ovenOccupiedCount`? For k=1, require E > N? If N=0, E>=1. If R=5, E=1, load1. If R=6, E=0, no. If N=4, E=2, require 2>4 false no load. If N=2, R=4 E=2, require 2>2 false no load. But if N=2, R=3 E=3, 3>2 true can load1 (new oven3, rack after unloads 6). OK. This ensures after loading one, R + (N+1) <=6? Since E > N => 6-R > N => R+N <6. After k=1, R+N+1 <=6. Good. For k multiple, require E >= N+k. We can load up to `MAX(0, emptyRackCount - ovenOccupiedCount)` parts, also limited by empty slots and D1. This ensures even if no sends, all oven parts can be unloaded to rack without blocking. Is this too conservative? It allows loading when oven0 and emptyRack=6: up to6 but slots4. When rack4 empty2, oven0: load up to2. When rack5 empty1, load up to1. When oven2 rack3 empty3: load up to1 (3-2=1). Good. This seems a sensible safety rack capacity policy. It may still pass 2h for reasonable cooling. Let's test type3 cooling 1800: batch1 rack4, load2, rack6, oven0. First send 2800, rack5, load1? oven0 E=1 => load1. But maybe we can load1 at 2800, ready3730, unload rack6. Second send 2812, load1, ready3742, unload rack6. Continue. This pipelines with rack6, oven1. Total last send? Let's approximate: 12 parts, 6 rack slots, bake 930, cooling 1800. This is like a pipeline with capacity 6, processing time bake+unload ~1000, cooling 1800. Throughput maybe 1800/6=300 per part, total 3600 plus initial. OK. Much better than waiting rack0.

For cooling 3000, throughput 500 per part, total 6000 plus initial, OK. So policy `loadCount <= emptyRackCount - ovenOccupiedCount` may be safe and efficient. It ensures rack never full while oven parts? Let's verify: Invariant before load: R + N <= 6? Actually E = 6-R. Load allowed if E > N (for at least1). After load k<=E-N, new R same, N' = N+k <= E. Thus R + N' <= 6. During unloads, R increases, N decreases. Max R when N=0 is 6. When R=6, N=0. So no oven parts when rack full. Great. If a part becomes urgent, if N>0 then R+N <=6 => R<6, so at least one empty rack? If N>=1, R <=5. But to unload all N sequentially without sends, need R+N <=6, yes. Robot can unload all N to rack, ending R+N=6, N=0. No overbake due rack block. Perfect safety without relying on cooling, except time limit. This is a strong invariant.

Can we maintain it initially? R=0,N=0, load k<=6 -> up to4. R=0,N=4 => R+N=4<=6. Unloads: as robot unloads, R increases, N decreases, sum constant <=6. If send, R decreases, N unchanged, sum <6. If load, we require new sum <=6. Thus invariant. Then robot can always unload any oven part because when N>0, R<=5? If sum<=6, R=6-N, so empty = N. At least one. And sequential unloads of all N won't block. Great! This solves rack overbake due capacity.

So implement load selection with maximum load count? Robot one part at a time. We can just before each load check if loading one more would maintain `rackOccupied + ovenOccupied + 1 <= 6`, i.e., `emptyRackCount > ovenOccupiedCount`. But careful: `rackOccupied` from X, `ovenOccupied` from X (or internal). Use physical X counts. If `emptyRackCount > ovenCount`, we can load one. Because new sum = R+N+1 <=6. If equality, no load.

Let's test: R=4,N=0,E=2 >0 load. New N=1, sum5. Next load? R=4,N=1,E=2 >1 load. New N=2 sum6. Next load? E=2 >2 false. Good. So load up to 2.
R=5,N=0,E=1 >0 load -> N=1 sum6. Next no.
R=6,N=0,E=0 no.
R=3,N=2,E=3 >2 load -> N=3 sum6. Next no.
R=2,N=2,E=4 >2 load -> N=3 sum5; next load? R=2,N=3,E=4 >3 load -> N=4 sum6; next no. Good.

This invariant ensures no rack block. It may still allow overbake due robot busy sending? If N>0 and R+N<=6, empty rack N. If robot busy sending, it doesn't affect oven highTime. Could overbake if send delays unloads too long. But send only occurs when no urgent. If highTime target 140, and robot busy send 12s, highTime increases 12. With max margin, OK. If multiple urgent, robot unloads sequentially; sum invariant gives empty rack. No load started when high>=130. Good.

Thus use load condition `emptyRackCount > ovenCount` instead of >=2/3. Also require infeed, empty slot. This is more principled.

Need compute ovenCount from X10-X13 (physical). Use X, not internal. `ovenCount := 0; FOR i if slotOcc then ovenCount+1`.

Load allowed if `X0 AND D1>0 AND D0 valid AND emptySlot<>0 AND emptyRackCount > ovenCount`. Does this always ensure at least one empty slot? yes. If ovenCount=4, emptyRackCount <=2, condition false. If ovenCount=0, need emptyRack>0. Good.

This policy may load one part at a time, with robot idle if condition false. It can maintain pipeline.

Now, with this invariant, max rack 6 only when oven0. Then no overbake. Great.

Need adjust load highTooClose? Still keep to avoid delaying urgent. If highTime>=130, don't load even if rack capacity. Good.

Now, send priority: If no urgent, send. Sending reduces R, making capacity for load. Good.

Now, time limit with invariant and efficient send: Should pass. It is a sensible schedule: keep total WIP (oven+rack) <=6, i.e., never have more than 6 parts in cell downstream of infeed. Since 6 rack + 4 oven, but sum<=6 limits oven+rack. Is that too conservative? It means max WIP 6, not 10. For 12 parts, processing times: bake ~ up to 1000, cooling maybe. 2h enough? Let's estimate worst type3, cooling 1800, 12 parts. Pipeline with WIP max6. Bake+unload 1000, cooling 1800. Throughput maybe max(1000/4? no WIP). We can simulate roughly: 4 initial in oven, 0 rack. At t=1000, 4 rack, 0 oven. Load? emptyRack=2 > oven0, load 2 (slots2). At t=2000, 6 rack, 0 oven. Send 4 initial over 48s starting at 2800 (cooling). At 2800, rack5, load1; at 2812 rack4 load1; etc. The two loaded at 1000 unload at 2000,2022, rack6. They send at 3800,3822. The one loaded at 2800 unloads at 3800, rack6, sends at 5600. This pipeline: 6 rack places, cooling 1800, so one send every ~300s after initial? Actually 6 parts cooling concurrently, send serial 12s, so send rate limited by cooling 6/1800=1 part/300s. Bake pipeline can keep up: 4 slots, bake 1000, 2 parts loaded at 1000, then one every? It can load as rack frees. Total 12 parts: initial 4 sent by 2850, next 4 by 5650, next 4 by 8450? Hmm maybe not. Let's more systematically: WIP max6, cooling time 1800 means average part in rack 1800. 12 parts * 1800 / 6 =3600s rack time. Bake+unload for 12 parts: 4 slots, 12*1000/4=3000s. Overlap, total maybe 3600+? Initial oven 1000 before rack. Maybe ~4600. Not 8450. My rough was off.

Let's use flow: 6 places rack, cooling 1800, so max flow rate 1/300s. 12 parts need 3600s of flow. Initial 4 in oven take 1000, then can start cooling. Last part loaded? With WIP6, can keep 4 in oven and 2 rack? Actually invariant R+N<=6. To maximize flow, keep R=2,N=4 or R=4,N=2 etc. Cooling rack 2 only if N=4, but sends need rack4? The limit is total WIP6. Processing oven 4 parallel, rack 2? If N=4, R=2, only 2 parts cooling, send rate 2/1800=1/900s, too slow. If R=4,N=2, cooling 4, oven 2, send rate 4/1800=1/450s, oven rate 2/1000=1/500s, bottleneck rack. If R=6,N=0, no bake. Optimal maybe R=4,N=2. Total WIP6. Throughput min(oven 2/1000=0.002, rack 4/1800=0.00222) =0.002, 12 parts 6000s plus initial. OK. If cooling 3000, rack 4/3000=0.00133, oven 0.002, throughput 7500s >7200. But maybe cooling not that slow. The spec says 2h enough for sensible schedule; with 6 rack, 4 oven, likely cooling faster. Our WIP6 policy may be slightly conservative vs using 10 WIP, but safe. Could we allow WIP up to 6 while oven parts have empty rack equal N? That's exactly invariant. It may be the safest without cooling model. Is 2h enough for all conditions? Need infer. If cooling to 50 in still air from ~180 to 50 maybe time constant 300s? Then fine. If 1000s, fine. If 3000s, maybe borderline. But "parts cool in still air" likely a few minutes, not 50 min. 2h for 12 parts with bake ~15min each, 3 batches ~45min, cooling maybe 10min. OK.

Could we relax invariant using pyrometer predictions? Maybe not needed. Keep WIP6 for safety. But is WIP6 "sensible"? It uses 6 total downstream, not all 10. With 6-12 parts, 2h. I think yes.

Need adjust load condition to maintain `ovenCount + rackCount <= 6` after load. Use physical counts. `rackCount = 6 - emptyRackCount`. `loadAllowed := X0 ... AND (ovenCount + rackCount + 1 <= 6)`. Equivalent `emptyRackCount > ovenCount`. Use explicit for clarity:
IF ovenCount + rackCount + 1 <= 6 THEN ...
Compute rackCount.

But note: `ovenCount` from X includes parts currently in oven, including one being unloaded? During unload job, slot X false after 13, so ovenCount decreases before rackCount increases at 22. During the 9s robot transfer, WIP sum may be lower (part in robot). Load not allowed because robot busy. OK.
During load job, part in robot, slot X false, rack unchanged. WIP sum maybe lower; but robot busy. After load, ovenCount increases. The check before load ensures after load sum<=6. Good.

What about pending load: We start load when canStart, check ovenCount/rackCount. Then robot busy 16s; no other loads. OK.

Now, with WIP invariant, rack block impossible. Good.

Need update load highTooClose: If ovenCount + rackCount +1 <=6 but highTooClose, don't load. OK.

Now, send selection: If no urgent, send. Sending reduces rackCount, allows loads. Good.

Now, potential issue: WIP invariant uses physical X counts, but during unload job before slot clears, ovenCount includes part; rackCount not. Sum<=6. After slot clears, ovenCount decreases; sum lower. After rack arrives, rackCount increases; sum back. During this time, robot busy, no load. OK.

Now, can robot be busy with load while ovenCount/rackCount sum maybe 5; after load sum6. OK.

Now, if a rack part is being sent, rackCount still includes it until X false at end. Sum may be 6, no loads. After send, rackCount decreases. OK.

Now, time limit: Need maybe not too conservative with highTooClose. If highTime>=130, no load. Could reduce WIP and slow. But 130 close to target 140. OK.

Now, let's revisit unload target with WIP invariant. Since no rack block, overbake only due robot busy sending/loads or estimation. We can use target 150? With WIP, if 4 parts in oven and rack2 (sum6), they can all unload sequentially without block. Load stagger. Target 150 gives max margin 60. Sequential with load stagger 16: last highTime 168. If send delay 12: 180. Still <195. If multiple sends delay? Priority unload if target. If highTime 150, robot will unload, not send. If robot busy sending when target occurs, delay at most 12. OK. If highTime 150 and two parts, sequential 22. Last 184. OK. If four parts with load stagger, last 180. OK. If no load stagger (all ready same) last 216, but load stagger. Could there be all ready same if parts loaded not back-to-back? If oven has 4 parts loaded at different times due WIP, ready times may not be staggered 16? They are loaded at times when robot idle; could be separated by sends, increasing stagger, which helps? If separated by sends, ready times more spread, but unloads sequential 22; if ready spread >22, lag decreases. Worst is loaded back-to-back 16s apart. OK. Target 150 safe. But if a part was loaded earlier and delayed in ready due door cooling, while others loaded later ready later? The one with highest highTime unloads first. OK.

Could use target 150 to improve min safety. But max margin 60. Sequential last 180, send delay 12 ->192, close to emergency 185. If target 140, last 170, send delay 182, safer. Use 140. Min margin 20. With WIP no rack block, estimation error likely <20. Good. Keep 140.

Load highTooClose threshold: If highTime>=130, no load. If target 140, 10s margin. Load duration 16; if highTime 130 and load, it becomes 146 before unload, still OK. But to be safe, 130. Could use 120. Use 130.

Now, send delay: If highTime 139 and robot starts send 12s, becomes 151, then unload. OK. If multiple, maybe. Priority: if highTime>=140, unload. At 139, no urgent, send. 12s ->151. OK. If highTime 139 and 4 parts all 139, send 12, then unloads sequential: first 151, second 173, third 195, fourth 217? Wait if all 4 highTime 139 at same time, send 12 ->151 all? But load stagger means not all same. If all same and send delay, last 151+66=217 over. Could this happen? All 4 same highTime if loaded same time, but robot loads 16s apart. However, if part temperatures delayed due door cooling, ready times might converge? Possibly. To be extra safe, avoid starting send if any highTime >= 130? But sending may be needed to free rack. With WIP invariant, if highTime 130 and no urgent, there is capacity. Starting send 12s could delay. If all 4 high 130, send then unloads: last 130+12+66=208, close. If target 140, they would become urgent during send. But if high 130, not urgent. To reduce risk, we could prioritize unloading any part with highTime >= 120 (min) if there is empty rack, rather than target 140. But min margin then 0, underbake risk. Could use 130 as unload threshold? Then min margin 10. Maybe too low. But overbake risk with multiple? If threshold 130, last 130+66=196, send delay 208. Still. If no send delay, 196. Emergency 185 would catch earlier? If threshold 130, no need emergency. Min margin 10.

Maybe use dynamic unload threshold based on number of eligible parts. If multiple parts are high, unload at lower threshold. For N parts in oven with highTime >=120, the last unload will occur after (N-1)*22 plus current. Need start first at H such that H + (N-1)*22 <= 210 - margin. If H is the minimum highTime among them? We can choose to unload when the highest highTime reaches a threshold that depends on count of parts that will need unload. Simpler: if there are k oven parts with ovenHighTime >= 120 (qualified), and robot idle, unload the one with highest highTime if its highTime >= 120 + (k-1)*22? Hmm.

We can compute a dynamic unload trigger: Let due parts be those with ovenHighTime >= 120.0 (min). Suppose there are m such parts. If we start unloading now the highest, the last of the m (if we unload them back-to-back) will be delayed by (m-1)*22. To avoid overbake with margin 20, require maxHighTime? Actually the last part's highTime at its start will be roughly its current highTime + (m-1)*22 (if all current highTimes similar). To ensure <=190, we need current highTime of the lowest? Use worst-case: If we start now, the last will have highTime at least maxCurrent? No, current highTimes differ. A safe condition: for each part, if we delay it by d = (number of due parts with higher priority before it)*22, its highTime will be current + d (if temp high). Need current + d <= 190. If not, we must start earlier? But if current + d >190 and part not yet unloading, overbake risk. The only way is to have unloaded earlier. So our trigger should be earlier when multiple due.

We can set unload trigger as: If any oven part has `ovenHighTime[i] + 22 * (rank - 1) >= 120`? Not.

Maybe simpler: Use threshold 120 (min) for unload when there is more than one part close to high. Since min margin 0 unsafe. Use 130. Then last 130+66=196. With margin 14. If send delay, risk. Use 130 and no send if any highTime >=120? We can prohibit send if any highTime >=120 and there are multiple? Hmm.

Given load stagger, all 4 same highTime unlikely. The worst sequential with target 140 and load stagger last 158 (not 206). I earlier computed all same highTime, but load stagger prevents. Let's verify with load stagger and WIP: 4 parts loaded back-to-back: load slots at t=0,16,32,48 (slot occupation at 16,32,48,64 maybe). Their ready times (highTime 0) are 16s stagger. If first highTime 140 at t, second 124, third108, fourth92. Unload sequence as above last 158. Good. If part temperatures affected by door cooling differently, stagger could be less? Door openings occur at load times and unload times. Later loaded parts experience fewer door openings before ready? Earlier parts experience more cooling, may delay ready. This could reduce stagger or even reverse? Earlier part ready delayed, later part ready maybe earlier? The order of highTime may not match load order. But the one with highest highTime unloads first. The spread in highTime at any time is related to actual temperature differences. Could two parts have highTime 140 simultaneously? Yes, if earlier part delayed by door cooling and later part fast. But highTime is accumulated at >=180; if both 140, they reached 180 at different times? highTime 140 means they've been high for 140s. If both highTime 140 at same time, they crossed 180 at same time (if no dips). Could happen if door cooling delayed earlier and later fast? Maybe. If 4 parts highTime 140 simultaneously, last unload 206. Overbake. Is that possible with different types? If types differ, crossing times differ. For same type, stagger likely. For different types, fast later could catch up to slow earlier? Slow earlier highTime might be 140 while fast later just 140? They could both be high. Example type3 loaded early, type1 loaded late. Type3 highTime 140 at t, type1 highTime 140 at t? Type1 reaches 180 much faster, could have been high for 140 at same time if loaded at right time. If 4 parts of different types loaded back-to-back, highTime values may not be staggered; they could cluster. Worst: all types such that at some time all have accumulated 140. Then sequential unloads risk.

We need handle multiple parts with similar highTime. Use dynamic threshold based on number of parts with highTime >= some value.

Let's design robust unload trigger:
We want to start unloading as soon as the *earliest* of the group reaches min, but not overbake. Since robot unloads 22s each, if there are K parts that will need unload before sends/loads, the Kth will be delayed. We can ensure that when we start, the maximum projected highTime <= MAX - SAFETY.

At any scan when robot idle, consider all oven parts that are not yet unloaded. We can simulate unloading them in order of current highTime descending (most urgent first). For each part, projected highTime at start = current highTime + delay (if temp remains high). But if part temp below 180, highTime may not increase; using current + delay is conservative (overbake safe, but may delay unload). To avoid overbake, we can require that for all parts, projected highTime <= EMERGENCY (e.g., 190). If some part's projected >190, we must unload now even if its highTime <140? But if its highTime <120, unloading would underbake. However, if projected >190 before min, something wrong (it has been high long enough? projected uses delay, current could be <120 but delay >70? If K>3 and current 118, delay 66 ->184, min not met for first? Actually if current 118, min not met; unloading now underbake. But if it reaches min after 2s, and delay? We can wait 2s. Need not overcomplicate.

Maybe use a lower target when multiple parts are close: `unloadThreshold := 140.0 - 22.0 * (dueCount - 1)`? For K=4, threshold 140-66=74, too low (underbake). Need floor 120. So if 4 due, threshold 120. If 3 due, 118 floor120. This means as soon as any part reaches min and there are multiple due, unload. Min margin 0. Could use 125. For K=4, threshold 125. Last projected 125+66=191. OK. Min margin 5. Maybe too low. But if due count high, overbake risk; min margin small. Estimation error? Could fail underbake. Need balance.

Maybe use threshold = MAX(130.0, 140.0 - 22.0*(dueCount-1)). For K=4, 130. Last 196. Min margin 10. K=3, 132? 140-22=118 ->130. K=2, 130? K=1,140. This limits. Use dueCount = number of oven parts with ovenHighTime >= 120.0? If K=4, threshold 130. If a part highTime 130 and three others 120, unload highest. The last projected? Others 120+44/66=186. OK. Min for last maybe 120. Good.

But if dueCount=4 and threshold 130, and highest 130, others 125, last projected 125+66=191. OK. If others 120, 186. Good.

If dueCount=4 and highest 129, no unload; next scan 129.1. OK.

If dueCount=4 and highest 130 but min margin 10. Estimation error? Maybe acceptable. Could use 135 for K=4? Last 201, max margin 9. Too risky. Use 130.

If dueCount=5 impossible (4 slots). K=3 threshold MAX(130,140-22)=130. K=2 threshold MAX(130,118)=130. K=1 140. So effectively if more than 1 part has highTime>=120, threshold 130; if only 1, 140. Simpler: If number of oven parts with highTime >= 120 is >=2, unload any with highTime >=130; else unload any with highTime >=140. This gives min margin 10 for multiple. Is 10 enough? Maybe. Could use 135 for multiple? Last 201, max margin 9, too risky. 130.

What if dueCount>=2 but the part with highTime 130 has temp below 180 (not increasing), unloading at 130 safe (min met). Others may not be high. OK.

If estimation error overcounts by 10, actual min 120? If highTime 130 estimated, actual 120, unload at 120, just min. OK. If undercounts, delay, overbake? But margin to max with multiple: estimated 130, actual maybe 120, last actual 186. OK. If actual 140 but estimated 130? undercount by10, last actual 206, close. But undercount unlikely with filter? Could be. Use 135? Hmm.

Maybe use 135 for multiple and rely on load stagger? But dynamic. Let's choose 130 for safety overbake. Min 10. With filter, error <10. OK.

We can implement:
dueCount := 0;
FOR i: IF ovenIn[i] AND slotOcc AND ovenHighTime[i] >= 120.0 THEN dueCount+1.
END_FOR;
IF dueCount >= 2 THEN unloadThreshold := 130.0; ELSE unloadThreshold := 140.0; END_IF;
Urgent if ovenHighTime >= unloadThreshold.

But if dueCount=4 and threshold 130, what if no part reaches 130 because they are all 129? next scan. OK.

Could also use emergency 185: If any highTime >=185, unload regardless threshold. But if dueCount and threshold 130, won't get to 185 unless blocked. Add anyway: eligible if highTime >= threshold OR highTime >= 185.0.

Now, load highTooClose threshold: If any highTime >= 120? Since multiple threshold 130, loading delay 16 could make last? If dueCount multiple and highTime 125, loading 16 ->141, but threshold 130, they become urgent. Load delay could cause last projected 130+16+66=212? Let's compute if 4 parts high 125, load 16 ->141, then unloads last 141+66=207. Over risk. So prohibit load if any highTime >= 120 when multiple? To be safe, don't load if `dueCount >= 2 AND ovenHighTime[i] >= 120`? More generally, if any highTime >= 120, maybe don't load. Once any part reaches min, robot should be free to unload (multiple threshold 130). Loading 16s could delay. Use loadAllowed false if any ovenIn highTime >= 120.0. This may reduce throughput but safe. If one part min, wait until unloaded. Since unload target 140 for single, could wait 20s. OK. If multiple, wait until 130. 10s. Good. Use `highTooClose := any highTime >= 120.0`.

But if part highTime 120 and temp low, it may take long to reach 130/140; no load. Could idle. But once min met, it's qualified; holding it while loading others risks. Safe. 2h likely.

Could use 125. But use 120 for safety.

Now, send: If any highTime >=120, should we send? If no urgent, sending 12s could delay. If multiple and highTime 125, send 12 ->137, then unloads last 203. Risk. If single highTime 125, send 12 ->137, then unload 137, OK. For multiple, avoid send if any highTime >=120? But sending frees rack; with WIP invariant, rack capacity okay. Delaying send might cause WIP full and no load, but safe. To avoid overbake, prioritize unloads. If highTime >=120 and no urgent, maybe don't send if there are multiple high parts? But if rack full and high parts in oven, sending needed to free? WIP invariant ensures if oven parts>0, rack not full. But to unload multiple, need rack empty equal count; if rack has R=6-N. If we don't send, still enough to unload all N. No need to send for capacity. So we can delay sends while any highTime >=120. This may slow but safe. However, if highTime 120 and temp low, it may stay for long, delaying sends and loading, time limit. But if highTime 120, min met, we can unload at threshold 130/140; no need send. Let robot unload. If multiple, unload all, then sends. This seems safe.

But what if highTime 120 for a part that is not going to reach 130/140 soon because temp low, and rack full? WIP invariant: if oven N=1, rack R<=5. We can wait. Time maybe. OK.

Thus add condition: `processActive := any ovenIn highTime >= 120.0`. If processActive, do not start send or load. Only unload. This ensures robot dedicated to unloading once parts qualify. This may be conservative but safe.

But if a part qualifies at 120 and then cools below 180, highTime stops. It may never reach 130 if oven cold? Oven will heat, but door? It will. Could be long. Meanwhile robot idle, no sends/loads. Time limit? If oven air drops due door? But no door while idle. It will heat. For type3 near 180, if temp 179, highTime 120, heating to 130 maybe a few seconds/minutes. OK. If temp 170, highTime 120? It could have accumulated 120 earlier, then cooled to 170. It has min met. We could unload it immediately at 120 to avoid risk, rather than wait for 130/140. Maybe once highTime >=120, and processActive, we should unload the part with highest highTime as soon as there is empty rack, regardless of threshold 130/140? That would ensure min just met, and avoid delaying. Min margin 0, but if estimate accurate, pass. Estimation error could underbake. But overbake risk with multiple. Which is more critical? We need both. Maybe unload at 120 + small margin 5: threshold 125. For multiple, 125. Last 191. Min margin 5. Too small.

Given no plant sim, margins important. I'd keep threshold 130 for multiple, 140 single, and no sends/loads when any >=120. The robot will wait up to 10-20s. OK.

Now, if any highTime >=120 but no empty rack? WIP invariant says if oven part exists, rack empty = at least 1? Actually R+N<=6, if N>=1, R<=5, empty>=N>=1. So unload possible. Good.

Now, compute `qualifiedCount` (highTime >=120). If >0, set `bakeActive := TRUE`.

Start unload if canStart and (emptyRackCount>0) and (urgentSlot based on threshold or emergency). Since if qualifiedCount>0 but no urgent (highTime 120-129), robot idle (no send/load). It waits. OK.

Start send if canStart and NOT bakeActive and sendRack<>0.
Start load if canStart and NOT bakeActive and WIP capacity and infeed.

This is simpler and safe.

Need ensure if bakeActive due highTime 120 but part is not actually in oven? ovenIn and slotOcc. OK.

Now, what if highTime 120 but ovenTemp low, and another part not qualified. Robot idle until highTime reaches 130/140. Could be long if oven air low. But oven air should recover. If air low due door? no door while idle. It will heat. OK.

Now, emergency: If highTime >=185, urgent even if threshold. OK.

Now, dynamic threshold:
qualifiedCount := 0;
FOR i: IF ovenIn[i] AND slotOcc AND ovenHighTime[i] >= 120.0 THEN qualifiedCount+1; END_IF;
END_FOR;
IF qualifiedCount >= 2 THEN threshold := 130.0; ELSE threshold := 140.0; END_IF;
Urgent if highTime >= threshold OR highTime >= 185.0.

If qualifiedCount=1 but highTime 180, threshold140 urgent. OK.
If qualifiedCount=4 threshold130. OK.

Could use threshold = 135 for qualifiedCount>=2? Last 201, max margin 9. Too risky. 130.

Now, send/load inhibited if qualifiedCount > 0. But if qualifiedCount>0 and highTime 120, no urgent, no start. Good.

Now, WIP load condition: `ovenCount + rackCount + 1 <= 6`. Need compute counts before decisions. Use physical X.

Pseudo after temp update:
// counts
ovenCount := 0;
FOR i: slotOcc; IF slotOcc THEN ovenCount+1; END_IF;
rackCount := 0; emptyRackCount := 0; firstEmptyRack := 0;
FOR r: rackOcc; IF rackOcc THEN rackCount+1; ELSE emptyRackCount+1... END_IF;
END_FOR;

qualifiedCount and urgent:
qualifiedCount := 0; urgentSlot:=0; bestHigh:=0;
threshold := 140.0;
FOR i: slotOcc; IF ovenIn[i] AND slotOcc THEN
  IF ovenHighTime[i] >= 120.0 THEN qualifiedCount+1;
END_IF;
END_FOR;
IF qualifiedCount >= 2 THEN threshold := 130.0; END_IF;
FOR i: slotOcc; IF ovenIn[i] AND slotOcc AND (ovenHighTime[i] >= threshold OR ovenHighTime[i] >= 185.0) THEN ... urgentSlot
END_FOR;

canStart := activeJob=0 AND robotState=0 AND NOT X1.

IF canStart AND emptyRackCount > 0 AND urgentSlot <> 0 THEN start unload.

Else IF canStart AND qualifiedCount = 0 THEN
  // send
  compute sendRack; IF sendRack<>0 start send;
  // load
  IF X0... AND ovenCount + rackCount + 1 <= 6 THEN
    find emptySlot; IF emptySlot<>0 start load;
  END_IF;
END_IF;

If qualifiedCount >0 but no urgent, do nothing (wait). This means no send even if rack full? But WIP invariant ensures if qualified oven parts, rack not full enough to block unloads. But what if rack full and qualifiedCount>0? Invariant should prevent, but if violated, no send because qualifiedCount>0, and no unload because emptyRack=0 -> stuck. To be safe, if qualifiedCount>0 AND emptyRackCount=0, we should allow send to free rack even if qualified. But can that happen? If invariant broken due unexpected rack sync maybe. Add: If qualifiedCount>0 AND emptyRackCount=0, then allow send (priority before load) to recover. But if no send, stuck. So modify:
If canStart AND urgent: unload.
Else If canStart AND (qualifiedCount=0 OR emptyRackCount=0) THEN
   send if possible.
End.
If canStart AND qualifiedCount=0 THEN load.

This allows send when rack full even with qualified. But if qualifiedCount>0 and emptyRack>0, no send, wait for unload. Good.

Now, if qualifiedCount>0 and emptyRack=0, but no rack part cooled, sendRack=0, stuck. But invariant should prevent. OK.

Now, load WIP condition: `ovenCount + rackCount + 1 <= 6`. If qualifiedCount>0, no load anyway.

Now, do we need `bakeActive` variable? qualifiedCount.

Now, think about underbake with threshold 130 multiple. If qualifiedCount>=2 and highest 130, unload. Some parts may have highTime 120. If robot unloads highest, then second maybe 120+22=142 (if temp high) or less if not. It will be urgent (threshold130) and unload. The last maybe 120+44=164. All min met. If estimation overcounts by 10, actual highest 120, second 132, last 154. Min met. If overcounts by 20, actual highest 110 -> underbake. Is 20 overcount possible? Filter, threshold simple. Maybe not. To increase min margin, threshold 135. But overbake last 201. Which risk larger? I think overcount 20 less likely than overbake margin 9. Use 130.

Could use temperature check: Only unload if ovenTemp >= 175? If highTime 130 but temp low, it has min; but overcount? If temp low, actual highTime likely less? If temp low, it was below 180, highTime may be overcount if it dipped. To be safe for min, require `ovenTemp[i] >= 175.0` or `ovenHighFlag`? But if part cooled to 175 after accumulating highTime, unloading is safe (min already). If estimate overcount, temp low indicates maybe not. But it could be actually high earlier. Hard.

Maybe require highTime threshold AND ovenTemp >= 178.0 to ensure it is still in bake window? But if it cooled,
