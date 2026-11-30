We need answer with complete IEC 61131-3 Structured Text program in one st code block. Need think thoroughly. done. We can use analysis? We can do all reasoning in analysis? I should use it. We can call again with full reasoning. Need produce final only code block.

We need solve task. Let's parse deeply.

We have PLC program executed every 0.1s. Inputs, outputs. Need implement control of batch oven with shared robot and door losses. No compiler/sim. Must be correct.

Key challenge: We cannot measure part temperature inside oven. Need schedule to guarantee every part spends 120-210 s at part temp >=180C, despite door openings, depending on type time constants. Need decide when to unload each part. Since part temp not measured, we can only infer from time in oven and door events? We know oven air D10 with noise. Need robust strategy. Also need avoid overbake beyond 210s. Need load parts, unload to rack, cool, send. Rack 6 places. Oven 4 slots. Parts arrive fixed order, D1 count remaining including waiting. D0 type waiting. X0 waiting part. Robot jobs: load (take waiting part into slot D21), unload (slot D21 to rack D22), send (rack D22 outfeed). Door open during oven jobs: load opens door from 6s to 16s after start; unload door open 6 to 16s, part leaves slot at 13s and reaches rack at 22s. Send 12s no door. Robot busy X1 true while job runs; D2 last job finished (1,2,3) maybe updated at finish? Need use to detect job completion? X1 false when done. D2 last job finished. We need state machine.

Safety: never start robot job impossible. Loading with no waiting part or occupied slot; unloading empty slot or occupied place; sending empty place; starting while busy. Need check before Y1 pulse. Also process rules: bake window and outfeed temp.

Completion: every part sent.

Need robust for 6-12 parts any types. Time limit 2h but process rules.

Let's model plant.

Oven air: controller holds 205 C, heats max 0.6 C/s. Door open: loses heat fast: falls toward room with tau ~60s, roughly 3 C/s at 205C, controller heats back up to 0.6 C/s after door closes? "While door is open oven loses heat fast: air falls toward room temperature with time constant about 60s (roughly 3C/s at 205C) and controller then heats it back at up to 0.6C/s." Likely when door open, heating may be off or ineffective, after close heats. Door open 10s during load/unload. At 205C, cooling rate ~ (205-25)/60 = 3 C/s; over 10s drop maybe ~26 C if no recovery? But controller maybe still? It says loses heat fast, controller then heats back. We can estimate. Door open causes oven air lower. Parts inside cool according to air temp first-order lag.

Part temp first-order lag to oven air with tau type: 150, 250, 400 s. Enters at 25C. Oven air ~205 when closed.

Need ensure part at >=180 for at least 120, at most 210. Since part temp not measured. We can maybe hold in oven until estimated temp reached and time-in-window count via air temperature? Need count time part's own temp >=180. We don't know exactly, but can bound. Could use conservative schedule: let part bake for enough time after door effects, unload before max. Need guarantee under ranges? Device parameters, timings and sequence vary inside ranges. What ranges? They gave approximate dynamics. Need program right before runs, verifier likely uses deterministic model within ranges. Need design that passes all 5 conditions. We need infer expected solution: use conservative time in oven, maybe don't rely on exact part temp; wait until air high enough and time. But overbake limit 210s at >=180. If we leave too long fails. Need precise enough.

Maybe can exploit batch oven: load multiple parts, but door openings cool all. To guarantee window, perhaps process one part at a time? Oven 4 slots, robot load/unload. If one part at a time: load part, door open 10s, bake, unload door open 10s. Part time at >=180 maybe around? Let's simulate approximate.

Type 1 tau=150 to air 205, starting 25. Part temp T(t) = 205 + (25-205) e^{-t/tau} if air constant. Reaches 180 when e^{-t/150} = (205-180)/(180)?? Wait formula: T = 205 -180 e^{-t/tau}. >=180 => -180 e^{-t/tau} >= -25 => e^{-t/tau} <= 25/180=0.1389 => t >= -tau ln(0.1389)=150*1.974=296s. That's much larger than max window 210s! That can't be. Wait part enters at 25C, air 205, tau 150s, after 210s T=205-180*e^{-1.4}=205-180*0.2466=205-44.4=160.6C, below 180. So one part alone with constant 205 cannot reach 180 within 210s for type 1? That contradicts operating spec. Maybe time counts while part's own temp >=180; must spend at least 120s. If it only reaches 180 after 296s, by 210s max it cannot. Something off: Maybe part temperature follows oven air as first-order lag with time constant 150/250/400 s, but oven air 205 C, part enters 25. Yes. To get 180 need large. If tau=150, 120s at 180 requires total maybe 416s. Max 210 impossible. Unless "Time counts while the part's own temperature is at 180 C or more; at most 210 s" means total time in oven? No: "must spend at least 120 s at 180 C or more inside the oven, and at most 210 s (over-baked beyond that). Time counts while the part's own temperature is at 180 C or more". Impossible with given constants if starting 25 and air 205? Check type3 tau=400: reach 180 t=400*1.974=790s. No.

Maybe I misread: Part temperature follows oven air as first-order lag with time constant of 150s (type1), 250 (type2), 400 (type3). Could be time constant in tenths? No. Maybe oven air 205, part enters 25, to reach 180: for tau=150, 296s. Window 120-210 at >=180 impossible. Unless parts are preheated? It says enters at 25 C. Maybe the oven controller holds air at 205 but heats at most 0.6 C/s; initially? Maybe oven starts at room temp? But can be preheated before? Everything starts 0, but D10 input maybe plant writes; maybe oven initially 205? Not specified. Even if preheated, part lag impossible.

Maybe "time counts while the part's own temperature is at 180 C or more" but threshold maybe 80? No text says 180. Could be 180 C is oven air? No.

Maybe time constant 150 s means part temperature follows air with 10% of difference after 150s. Yes.

Could there be batch oven 4 slots, and parts share heat? No.

Maybe the 120-210s is total time inside oven, not at 180? But text explicit. Maybe verifier uses different dynamics: part temperature maybe oven air minus small? Or time constant 15s? But says 150. Need adapt? We can't change spec. Need find feasible interpretation. Let's examine: At 205C, part type1 after 210s 160C. So never qualifies. Unless the part is not first-order from 25 to 205 but "its temperature follows the oven air as a first-order lag with a time constant of 150 s" maybe derivative dT/dt = (T_air - T_part)/tau, yes. Impossible. Did I compute threshold wrong? To be at 180, difference to 205 is 25. Initial difference 180. Ratio 25/180=0.1389. Time=150*ln(180/25)=150*1.974=296. yes.

Maybe overbaked beyond 210s total time at >=180; but if it never reaches 180, fails min. So no solution. There must be nuance: door openings cool parts, making even harder.

Could "at least 120 s at 180 C or more" mean the oven air is at 180 or more and part inside? But then "part's own temperature" contradicts. Maybe in verifier, part temp is estimated as oven air? But then easy. However part types and pyrometers suggest part temp matters on rack. Maybe inside not measured but we can infer.

Maybe parts are not starting at 25; infeed part temperature D0 only type; maybe it enters at 25. yes.

Maybe oven air is 205 C, but part must spend 120s at 180C or more; with tau 150, possible if oven air is higher? Max maybe much higher? It says holds at 205. no.

Maybe time constant is in minutes? 150 s? no.

Maybe units 0.1 C? D10 0.1C. no.

Let's consider if there is a trick: The process rules are graded, but if impossible maybe we need choose schedule that minimizes? But task asks pass. There must be an intended feasible model. Could the threshold be 80 C? If threshold 180 but air 205, part time constants 150,250,400 impossible. If threshold 80, type1 reaches 80 after? 205 -180e^-t/150 >=80 => e>=125/180=0.694 t=62s, okay. But text 180.

Maybe "time constant of 150 s" for part temperature *inside oven* but oven air 205; maybe part starts at 180? No.

Could the 120-210s count time at *oven air* >=180, not part. But part types then irrelevant for bake? They would affect ramp but maybe still need not overbake? If count air, part type irrelevant except cooling? Rack cooling uses pyrometer. But spec says part's own temp. Yet impossible otherwise.

Maybe I need design program assuming verifier actually counts time inside oven (not at 180) or uses part temp with different tau? Need infer from challenge name: THM-O02: Batch oven with shared robot and door losses. Hard. Thermal process. It emphasizes door losses, parts bake at different speeds depending on door used. That implies we need estimate part temperature/time at 180. The constants should make feasible. Let's recalc if air 205, threshold 180, time to threshold for tau=15 is 29.6s, feasible. Maybe typo: time constants 15s, 25s, 40s? But text says 150, 250, 400. Could be "time constant of 15.0 s"? It says 150 s. Maybe scan 0.1s, tau in scans? 150 scans = 15s? Ah! Important: scan is 0.1 s. Maybe time constants given in scans? It says time constant of 150 s (type 1), 250 s, 400 s. But if they meant 150 scans = 15 seconds? The problem states scan 0.1s, and device parameters timings vary. It explicitly says time constant of 150 s, not scans. But maybe original challenge uses DINT registers and scan time, time constants in "0.1s units"? D10 0.1C. D0 type. If tau=150 (in 0.1s?) then 15s. That would make feasible: type1 reaches 180 in 29.6s, type2 49.3s, type3 79s. Then need 120-210s at >=180: total in oven around 149-239 for type1 etc. Door losses important. Rack cooling pyrometer from ~205 to <=50. Still air cooling maybe not specified exactly. Need handle.

Could be the intended: time constants are in *hundredths?* Let's examine: It says "time constant of 150 s (type 1), 250 s (type 2) or 400 s (type 3)". If scan 0.1, these are long. But maybe part thermal time constants indeed minutes? 2.5, 4 min. Then 120s at 180 impossible. A batch oven baking parts maybe needs 2-4 min, not 15s. But window 120-210s at 180 means total bake 3.5-7 min, plausible for tau 150-400s? Actually to get 120s at 180, total ~416-910s, 7-15 min. Overbake 210s at 180 total ~506-1000s. Time limit 2h for 12 parts maybe plausible. So constants plausible for bake durations, but window min 120 and max 210 at 180 impossible due to low air 205. If air 300, type1 reach 180 after 150*ln(275/120)=121s, feasible. But air 205 too low. Maybe threshold is 80? For batch oven 205C, parts need 120s at 80C? plausible. But text says 180.

Maybe part enters at 25, oven air 205, but part temperature follows air with *negative* time constant? no.

Maybe "spend at least 120 s at 180 C or more inside the oven" means the *oven* must be at >=180 while part inside, and max 210s inside? Door open makes oven cool below 180 sometimes. Then part types irrelevant for bake except maybe part temp not measured but not graded? But then why type time constants? They affect part temp on rack/outfeed? Outfeed only <=50; rack cooling depends on initial part temp, which depends on type and oven time/door. Need know part temp at unload to decide cool time? We can measure rack pyrometer once on rack, so no need type. But type needed maybe to estimate bake? Hmm.

Let's inspect safety process rules: "Bake: every part must spend at least 120 s at 180 C or more inside the oven, and at most 210 s (over-baked beyond that). Time counts while the part's own temperature is at 180 C or more; it is graded when the part leaves its slot." This is precise. It must be part's own temp. Could be that the air is 205 C but part temp can exceed air? No, first-order lag to air, max air.

Maybe there is radiation/oven controller can exceed 205? "Its own controller holds the air at 205 C" maybe setpoint 205, but can overshoot? Not enough.

Maybe D10 is oven air temp in 0.1C, about 0.5C noise. It may be much higher? It says holds at 205 C. no.

Could it be that 180 C threshold in Fahrenheit? 180C is 356F. no.

Let's not get stuck; maybe we need implement a general estimator and schedule that would satisfy if model is as described? But if impossible, no program can pass. There must be a hidden interpretation or verifier is lenient? We need produce best possible.

Let's think of expected solution for such challenge. We need write PLC no simulator. The hard part is scheduling with unmeasured part temperatures and door losses. We can use oven air D10 and part type tau to estimate part temperature by integrating first-order ODE. We can track each slot: part type, entry time/temperature, estimated current temp, time at >=180. Because part temp not measured but we can estimate from known air history and type. Need handle noise and uncertainty. Then unload when estimated time >=120 but before overbake. Also ensure outfeed <=50 via rack pyrometer. Need manage robot busy, slots, rack.

Maybe the time constants are in *scans* in the actual verifier? If we implement continuous-time integration using seconds, with scan 0.1, and use tau=150s, our estimates show no unload within 210s at 180. We could instead use tau in scans (15s) to make feasible. Which one to code? Need decide.

Given problem explicitly: scan is 0.1s. It says time constant of 150 s. If they wanted scans, they'd say 150 scans or 15 s. But maybe they use "s" for "scans"? No, they use TIME literals seconds. It says door from 6 s to 16 s, job send 12 s, time limit 2 h. So s = seconds. So tau=150s.

Could the 180 threshold be in D10 units? D10 0.1C, so 1800? No, says 180 C.

Let's calculate if part temp can reach 180 if oven air maybe 205 but part enters not 25 but maybe already 180? Infeed waiting part could be at 25. no.

Maybe "part temperature follows oven air as a first-order lag with time constant ..." means T_part(t+1) = T_part(t) + (T_air - T_part)/150 per *scan*, i.e. time constant 150 scans = 15s. In discrete PLC, if no explicit dt, plant might update each scan with normalized tau in scans. They gave scan time to allow this. The text "time constant of 150 s" may be a mistake by problem generator? But many PLC tasks use scan 0.1s and time constants in scans? Let's inspect: Oven door losses time constant 60s. They explicitly say 60 s, roughly 3C/s at 205. That's continuous seconds. Part time constants 150,250,400 s. If continuous seconds, impossible. Maybe they didn't notice? But challenge likely generated with hidden verifier; must align with verifier. If verifier uses same physical model, no pass. Could be they expect recognizing impossibility? But asks write program. Maybe hidden conditions use part temp threshold 80? Need robust.

Let's search memory: THM-O02 maybe from some benchmark? "THM" thermal? Batch oven with shared robot and door losses. Could be generated task with parameters. Maybe intended solution: conservative schedule using only time in oven, not exact. The numbers might be chosen: oven 205C, part threshold 180C, tau 150s? Wait if part is a thin part, maybe time constant 150 *scans* = 15s. The 120-210 s at >=180 then total bake ~150-240s. Time limit 2h for 12 parts: with robot jobs 16s/22s/12s, oven 4 slots, can do ~ (12 parts * 200s)/4 = 600s plus door etc < 2h. If tau continuous 150s, total ~500-1000s each, 12 parts /4 = 1500-3000s ~ 42-83 min, still <2h. So both possible time limit.

Rack cooling: from maybe 200C to 50C in still air. If tau cooling maybe? Not specified. Pyrometer measured. We can just wait until pyrometer <=50. If part unloaded at high temp, may take time. Rack 6 places. Need not overcool? no max cool.

Robot door losses: If multiple parts in oven, every load/unload opens door and cools all, so parts bake at different speeds. We need account by estimating air history. If we use exact air D10, can estimate each part temp. But part temp not measured, estimator must be accurate enough. The verifier likely simulates hidden part temp with some noise/uncertainty; our schedule must guarantee. We can be conservative: require estimated temp high and time margin. But if model impossible, no.

Let's design a general state machine with estimator, robust, maybe can adapt if threshold impossible? We could choose to unload after certain oven air time not based on part temp? Need pass process rules. We need maximize chance under likely verifier.

Maybe the verifier grades "bake window" using a simplified rule: count time while oven air >=180, not part temp. But text says part. If so, part type irrelevant for grading, but we still need not unload during door open when air drops below 180? Door open 10s drops air maybe below 180, so time at 180 pauses. Need schedule to get 120-210s of air >=180 for each part. If one part at a time, air recovers slowly after door open (0.6C/s), so each door opening interrupts bake. Could be hard but doable. If batch, door openings cool all. Need count per part time inside and air >=180. Could use D10. Part types maybe for cooling? Hmm.

Let's examine door dynamics: At 205, door open 10s, air falls roughly 3C/s initially. Could drop 20-25C, maybe to ~180 or below. After close, heats at 0.6C/s; to recover from 180 to 205 takes 42s. So every robot oven job causes significant delay for bake. If counting air >=180, need avoid unloading while air <180? Maybe.

But spec: part temp first-order. Door losses affect part temp slowly due to tau. If tau 150s, a 10s air dip of 25C changes part temp by small? Approx dT = (Tair - Tpart)/tau dt. If Tair drops 25 below Tpart, part cools ~ (25/150)*10 =1.7C. Not huge. If tau 15s, drop 15C, significant.

Need infer intended from "every opening of the door cools the oven and every part inside it, so the parts bake at different speeds depending on how the door was used." If part tau long, door effect small; if tau short, significant. They emphasize shared robot and door losses; likely need estimate part temp and schedule batch loads to minimize door openings? But with 4 slots and 6 rack, can batch to reduce openings. But robot must load each part individually (job 1 per part). Door opens for every load and unload. Can't avoid if multiple parts. But can group loads before bakes? Load all parts at start (4 door openings) then let bake, unload maybe staggered. Parts in oven experience door openings from loading other parts and unloading others. Their bake time at >=180 differs. Need schedule to fit windows.

If tau continuous 150s, door effect small but still maybe. If tau 15s, door effect significant. The challenge hard likely because need manage unmeasured temps with batch and door events.

Let's consider possible robust strategy: Process parts one at a time to simplify door effects: Load part, wait until estimated done, unload, wait rack, send. But with 4 slots, one at a time wastes capacity but maybe pass. Need compute bake duration to guarantee 120-210 at >=180. If tau continuous impossible; if tau 15s feasible. We can derive hold times. One at a time avoids other door losses during bake except its own load/unload door. Load door occurs 6-16s after job start; part in slot? It says load opens door from 6s to 16s after start. Does part enter oven when? Probably robot takes waiting part and puts into slot; door open during that interval. Part is in oven from maybe 13s? For load: "Oven jobs open the door: a load opens it from 6 s to 16 s after the start, an unload from 6 s to 16 s (the part leaves the slot at 13 s and reaches the rack at 22 s). A send takes 12 s." For load, part probably reaches slot at 16s? Or during door open. Need know when part is in oven? X10 slot occupied likely becomes true when part placed? Maybe at 16s? The door open while loading, part in oven? It says load opens door from 6 to 16 after start. Probably part enters at end. Unload: part leaves slot at 13s, reaches rack at 22s; door open 6-16. So part in oven until 13s. We can use X10/X20 to know occupancy.

If one at a time, we can start load when X0 and slot empty, robot free. Job duration maybe 22s? It says send takes 12s; unload reaches rack at 22s, likely job complete at 22s and X1 false. Load job complete maybe 16s? Or 22? Not specified. X1 busy while job runs; D2 last job finished. We can detect finish by X1 false or D2 change. Use X1 false after start. Need not know exact duration except for scheduling; can wait until X1 false.

For bake estimation, need know when part entered/leafed slot. We can observe X10 transitions. When slot becomes occupied after a load job, we know part entered. When slot becomes unoccupied after unload job, part left. But for time at >=180, part may not be inside before slot occupied? We can use slot occupancy X10. The plant writes inputs each scan; we can detect rising edge of X10 to mark entry, falling edge to mark exit. But X10 might be true before job? no. For unload, part leaves at 13s; X10 falls then. We can record exit time when X10 falls or when job done? Graded when leaves slot. Use falling edge.

Estimator: For each slot, store type, entry scan count, initial part temp maybe 25? But if part loaded after previous? Infeed part at 25. When in oven, integrate: T_est += (T_air - T_est)/tau * dt. T_air = D10/10. Need dt=0.1. tau? Could choose 15.0, 25.0, 40.0 seconds (if tau in scans) or 150,250,400. Need decide. Could maybe make adaptive: estimate using both? We can choose tau such that schedule feasible. If verifier uses continuous 150s and threshold 180 impossible, any tau wrong fails. But maybe if we choose 15s, if verifier actually 150s, our part will be underbaked when we think done, fail min. If choose 150s, if verifier 15s, we will overbake/never unload? We could unload based on rack? No.

Could design to unload only when oven air and elapsed guarantee under both models? If continuous impossible, no. If 15s, we can do. If verifier uses 150s but threshold maybe 80, using 15s might overbake? Let's examine. Need maximize plausible.

Maybe we can avoid relying on part type by using rack pyrometer? No inside not measured. Could unload part and if it is underbaked? It is graded when leaves slot; cannot know. Could maybe leave part in oven until oven air high for a long enough time that under any plausible tau it has 120s at >=180, but not beyond max. If tau 15s, after ~300s it will have >210s at >=180, overbake. If tau 150s, impossible to reach 120. No universal.

Need infer from numbers: The max window 210s at >=180. If tau=15s, time to reach 180 ~29.6s, max total in oven before overbake ~239.6s. If tau=40s, reach 79s, max total ~289s. If we one-at-a-time with 16s load + door + unload 22s, total in oven maybe from slot occupied to slot unoccupied. Load door open 6-16 after start, part enters at 16? Then bake, unload job: door open 6-16, part leaves at 13. So in oven from 16 to 13 after unload start. If start unload immediately after estimated 120 at 180, for type1: entry at 0, reaches 180 at 30, need until 150. Start unload at 150, part leaves at 163? Wait unload job start, part leaves slot at 13s into job. If start unload at estimated T=150 (time since entry), it leaves at 163, but during 150-163 it continues at >=180, so time=163, okay <210. For type3: reach 180 at 79, start unload at 199, leaves at 212, time=212, slightly over 210. Need start earlier? Need ensure min 120: start unload when est time at 180 >=120 - 13? Because it will continue 13s. For type3 at est 120 at time 199, start unload then leaves 212 => over max by 2 if no air dip. Need start at 186? But then leaves 199, time=120 exactly if no dip. But start unload before part has 120; it gets remaining 13s. Need guarantee at least 120 at leave. If we start unload when estimated current time_at_180 >=107 (assuming 13s continuation) and no dips. For type3, time 79+107=186, leaves 199, time=120. But door opening during unload may cool air below 180, pausing or reducing part temp? Part temp may remain >=180? If part temp near 180, air drop could cool below, causing not count some time. Need margin.

If tau continuous 150, type1 reach 296 > max 210, impossible. So I lean verifier likely uses tau in 0.1s or threshold lower. But text says 180; maybe generated error? The safe answer is to implement estimator with tau=15,25,40? But if a human reads, they'd note spec 150s. We need answer code only; maybe they won't judge physically, but verifier will.

Let's inspect "D0 of the waiting part: 1,2,3". "A part enters at 25 C and its temperature follows the oven air as a first-order lag with a time constant of 150 s (type 1), 250 s (type 2) or 400 s (type 3)." If tau=150s, to get 120s at 180 need ~416s; max time at 180 210 means total from 296 to 506. Door losses make air lower, maybe even later. Not impossible if total in oven can be 500s. Wait max 210 is time at >=180, not total. It can stay in oven after 210 at >=180? No overbaked beyond that, fails if time at >=180 >210. So for type1, it can be at >=180 from 296 to 506. That's 210s. It must leave by 506. That's possible! I earlier thought total 210, but no, max time at threshold is 210. It can take 296s to reach threshold, then 120-210s at threshold. Total in oven 416-506s for type1. Type2: reach 180 at 493s, window until 703s. Type3: reach 790s, window until 1000s. Time limit 2h (7200s), 12 parts type3 sequential would be 12000s >2h, but batch 4 slots could 3 batches *1000=3000s. Feasible. Ah! I mistakenly used max 210 total. So continuous tau is feasible! Great. Door losses delay reaching 180; need unload before 210 at >=180. Need estimate. Type3 requires ~790s to reach 180, total ~1000s. 12 parts /4 batches = 3*1000 + door = <2h. Good.

So original numbers make sense. Need robustly track time at >=180 for each part. Need ensure at least 120 and at most 210. Since part temp not measured, estimate from air history and type. Need schedule.

Key: part temp follows air first-order lag tau 150,250,400. Oven air D10 noisy. Need estimate current part temp and accumulated time >=180. We can integrate continuous ODE with air temperature history. But part temp not measured; initial at 25. We can use D10 each scan. Need account for door open times? D10 already reflects actual air, including door losses. We don't need model door; just use measured air. However D10 noise ±0.5C. Part temp threshold 180; noise in air may affect estimate. Need robust margin.

We can track per slot:
- occupied bool (from X10)
- type (1/2/3) known from D0 when loaded
- T_est (REAL, C)
- time_hot (REAL, s) maybe DINT scans? Use REAL or DINT? D registers DINT, but internal VAR can be REAL. We can store arrays of REAL? VAR blocks support REAL. Yes.
- state maybe.
- maybe hot_time estimated with hysteresis.

At each scan, for occupied slots, update T_est: T_est = T_est + (T_air - T_est) * dt / tau. dt=0.1s. tau from type (150,250,400). If T_est >= 180 + margin? For accumulating time, we need approximate true part temp. Could use threshold with noise margin. Since verifier likely uses same ODE with maybe exact air? D10 noise. We need guarantee. Use conservative: count time_hot when estimated T >= 180 + safety margin (e.g., 1C) to avoid undercount? But if we wait longer, risk overbake. Need balance.

Could instead use analytic bound: Given measured air history, estimate min/max part temp. But simpler: use estimator with small margin and unload when hot_time >= 120 + continuation margin. Need account for unload job: part remains in oven for 13s after unload start, during door open. It will continue heating/cooling. We should predict hot_time at slot exit. Use current estimate plus predicted integration over next 13s with predicted air? We can approximate by continuing to integrate until X10 falls. We can decide unload when predicted hot_time at exit between 120 and 210. We can simulate future 13s using current air or assume air will drop? Door open during unload will lower air, maybe reducing part temp. If part is well above 180, still count. Need ensure min. Could require current estimated hot_time + conservative continuation >=120. Continuation could be 0 if air low and part near threshold. Simpler: wait until current estimated hot_time >= 120, then start unload. But then it will get extra 13s, possibly overbake. For type near max, overbake. Need start before 120 to account for 13s. But if we start too early and door cooling pauses, may under. Need predict.

We can compute predicted hot_time at exit by running ODE for 13s with a conservative air temperature model for unload door. We know door open 6-16s, part leaves at 13s. During 0-6s after unload start, door closed; 6-13s door open. Air will fall. We can approximate air during unload: start at current D10 (maybe 205). Door opens at 6s, cooling tau 60s to 25. Need simulate air over 6-13s. But D10 will actually update; we can't use future. For decision, can model. Or simpler: require current hot_time >= 120 + 13? Then even if no additional time, ok; but extra 13 may overbake. Instead require current hot_time >= 107 and current T_est high enough to guarantee remains >=180 for 13s. If T_est >= 180 + margin for cooling. Door cooling may lower part temp by some amount. We can estimate max drop during unload: air drop maybe 10-25C over 7s; part drop = integral (T_air - T_part)/tau dt. If T_part ~185, T_air maybe 180, drop small. For tau 150, 7s drop maybe <1C. For type3 tau400, even less. So if T_est >= 182, likely remains >=180. Then start unload at hot_time 107-110. Need avoid overbake: extra 13s. If max 210, start when predicted exit hot_time <=210. If we start at hot_time 107 and it adds 13 =>120, safe. But if it was already near 210? We should not start too late. We can trigger when hot_time reaches a target (e.g., 105) and T_est high. Then it will exit at ~118-120. That is early but safe min. Why not wait for 120? Because extra time. Target 110 maybe. For all types, once hot_time reaches 110 and T_est >= 181, start unload. Then exit hot_time likely 123, within window. But if door cooling causes pause, could be 110+less than 13. Need margin. Use target 112? Need guarantee >=120. Let's analyze worst-case during 13s: if part temp just above 180 and air drops to <180, time_hot may not increase, or part may fall below 180, so hot_time could stay 110. Fail min. Need ensure part temp sufficiently above 180 that even with air drop, it stays >=180 for 13s, or if falls below, accumulated already >=120. Since we can't guarantee part temp high for type3 near 180? It will be near 180 when hot_time small; at hot_time 110, T_est maybe? Let's compute constant 205: T at time = 180+110 = type1 406s: T = 205 -180 e^{-406/150}=205-180*0.068=192.8C. Type2 at 603s: T=205-180 e^{-603/250}=205-180*0.089=189.0C. Type3 at 900s: T=205-180 e^{-900/400}=205-180*0.105=186.1C. So part is 6-13C above threshold. Door drop maybe up to 2C for 13s? Type1 tau150: if air drops 20C below part, dT/dt=-20/150=-0.133C/s; 13s drop 1.7C. If air drop 30, 2.6C. Type3 drop <1C. So T remains >183. Thus will count full 13s. Good. If air had been low due to previous door and part not much above 180? But hot_time 110 implies it has been >=180 for 110s; with tau long, temp likely >180. However if air fluctuates around 180, part could hover. But oven setpoint 205; only door opens drop. We can require T_est >= 183 or 184 to be safe. At hot_time 110, should be >183 if air mostly 205. If not, delay until T_est high or hot_time higher.

But we need not just one at a time; oven 4 slots. We can batch to improve throughput. But scheduling batch with different types and door losses: each part has its own estimator. We can simply load parts as slots empty and robot free, maybe all waiting. Then each part has different entry times; unload each when its estimated hot_time reaches target (~110-120) and rack available. This will naturally batch. Need ensure no overbake: If a part's hot_time reaches target, we must unload promptly. But robot may be busy with other loads/unloads/sends. If robot busy, part continues baking; could overbake if delay > max margin. Need schedule to avoid delays. We can prioritize unloading parts that are close to overbake. Robot one job at a time. Need ensure no part waits beyond 210 at >=180.

Because parts have different types, unload times differ. If we load 4 parts simultaneously, type1 reaches hot_time 110 at ~406s after entry, type2 at 603s, type3 at 900s. Large spread. We can unload type1 much earlier, then type2, type3. Robot busy with unloads maybe short. Loading next parts can happen before unload? Door openings during loads will cool existing parts, affecting estimates (via D10). That's okay. But loading new parts into empty slots while old parts baking may increase door losses. Could overbake old if robot spends time loading? Need manage. Maybe better: load a batch, then unload as they finish, and load new parts only when slots free and robot free, possibly while other parts still baking. Door losses from loading new parts cool old parts; estimator handles. But if old part near overbake, we should not start a new load that opens door and delays its unload? However load door 10s might drop air, maybe slow old part, could help avoid overbake but may under? It also makes robot busy 16s, during which we can't unload old if it triggers. Need schedule priority: If any part requires unload soon (predicted exit hot_time near max), do not start other jobs, especially loads. We can hold loads until no part within e.g. 30s of overbake.

Alternatively, process one part at a time to simplify and guarantee no overbake. With 4 slots but use one slot. Time for type3: total in oven ~900s (to hot 110) + unload 13 = 913? Actually hot_time target 110 occurs at 900s, leaves at 913. Load job 16s before entry? If part enters at 16 after start, hot_time starts then. Total from job start to unload start ~916, plus unload 22 = 938s. 12 parts sequential ~11256s >2h? 12*938=11256s = 3.13h, too long. But 6-12 parts, worst 12 type3 one-at-time fails time limit? They say time limit 2h enough for sensible schedule; process rules decide pass? "Time limit 2 h, enough for any sensible schedule; the pass is decided by the process rules." Maybe timeout not fail? It says run passes if completion with no safety violation. Time limit maybe just cap, but 2h enough. One-at-time might exceed for 12 type3. Need batch to use 4 slots. 12 type3 batch 4: each batch ~913s, 3 batches ~2740s plus rack etc, fine. Need schedule multiple slots.

We need robust batch scheduling. Let's design state machine.

Inputs:
X0 waiting part; D0 type; D1 remaining including waiting.
X1 robot busy; D2 last job finished.
X10-X13 slot occupied.
X20-X25 rack occupied; D40-D45 pyrometer.
D10 oven air temp 0.1C.
Outputs: Y1 start robot job rising edge. D20 job, D21 slot, D22 rack.

We need use M bits and D regs internal. We can declare VARs internal. Device outputs keep value. We can use M bits for state. Need one file.

We need detect job start/finish. We will generate Y1 rising edge. We can set a flag Y1 true for one scan then false. Need ensure not start while X1 busy. But there may be latency: after Y1 rising, robot busy X1 may not become true until next scan? Plant reads outputs and moves on; likely X1 becomes true same or next scan. Safety: don't start while busy. We can check X1 false and a local "pending" to avoid double. After issuing job, set pending_job, ignore until X1 false (job done) or maybe D2 changes? If X1 busy true immediately next scan. But if X1 false at same scan after Y1? We can set M_Pending true and not issue another until pending cleared when X1 becomes false after having been busy? Need detect finish. Use job_started flag. When Y1 pulse, set job_in_progress true. Each scan if job_in_progress and X1 false (and maybe after at least one scan) then job finished. But if X1 false during first scan before robot acknowledges? Plant writes inputs then program runs. If we output Y1, plant reads and job starts; next scan X1 should be true. So if X1 false on same scan after pulse, we shouldn't clear. We can require a counter >0 or use F_TRIG on X1? Better: When issue, set job_wait_busy TRUE. Next scan if X1 TRUE, set job_busy_seen TRUE. If X1 FALSE and job_busy_seen, finish. If X1 never true (bug), maybe after timeout? But plant should. We can also use D2 last job finished changes: but D2 is input last job finished; may be 0 initially. Could detect D2 != last_D2 and X1 false. But job types 1/2/3, D2 may repeat. Use X1.

However, if we output Y1 and X1 becomes true on same scan? Execution order: plant writes inputs, program runs, plant reads outputs and moves on 0.1s. So X1 input for current scan is before our output. So it won't reflect job until next scan. So need busy_seen.

Job duration: load maybe X1 true until complete; slot X10 may become true before X1 false? It might be placed at 16s and job complete? Could be X10 true while X1 still true? We need track occupancy from X10 directly, not job.

Robot job selection:
Jobs:
1: load waiting part into slot D21. Valid if X0 TRUE, D1 >0? D1 includes waiting, D0>0, slot D21 empty (X10.. false), robot free. Also maybe infeed waiting part is at 25; D0 type. After job done, X0 likely false, D1 decremented, D0 0 until next part appears? Parts arrive fixed order; D1 parts still to load including waiting. X0 indicates waiting. We can only load when X0 true.
2: unload slot D21 to rack D22. Valid if slot occupied, rack place empty, robot free. Also maybe process target for that part? We can choose to unload only when needed; but if slot occupied and rack empty, job possible. Safety just if we start. We can start early? Process fail if underbaked. So only when estimated okay.
3: send rack D22 outfeed. Valid if rack place occupied, robot free. Can send only when pyrometer D4x <=500? Since 0.1C, <=50C => <=500. Must be <=50 by pyrometer. Could be noise; require <=500? If pyrometer 50.0 exactly okay. Maybe require <=495 for margin? But if wait too long no issue. But if sensor noise 0.5C? It says D40 pyrometer, no noise mentioned? Oven D10 noise. Rack pyrometer maybe accurate. Use <=500. To be safe, <=500 (50.0C). If it reads 50.1 due to noise but true 50? Could fail if send at 50.1? Process rule outfeed only at 50C or less by pyrometer, so use reading <=500. If reading 501 but true <=50, we can wait. Good.

Need manage rack places. 6 places. Use X20-X25 and D40-D45. We can maintain rack_temp array and rack_part maybe not needed for send (just temp). But for unloading, we need assign a rack place. Could use first empty place 1-6. Or round-robin. Need ensure when part on rack, its pyrometer corresponds. We don't need track type. For send, choose an occupied place with temp <=500. If multiple, choose one. If none, maybe do other jobs.

Oven slots: 4. Need track part info per slot. We can use arrays:
VAR
  slotType : ARRAY[1..4] OF DINT;
  slotTemp : ARRAY[1..4] OF REAL;
  slotHot : ARRAY[1..4] OF REAL;
  slotIn : ARRAY[1..4] OF BOOL;
  slotEntrySeen : ARRAY[1..4] OF BOOL;
  slotUnloadNeeded : ARRAY[1..4] OF BOOL;
  ...
END_VAR

But IEC ST: initialize arrays? Can set in code. VAR constants? We can declare internal variables.

Need detect entry/exit. Since X10..X13 inputs. We can each scan set slotIn from inputs. For estimator, when slot becomes occupied, initialize temp=25, hot=0, type from current waiting part? We need know which type was loaded. We can record when we issue a load job: pending_load_slot and pending_load_type. When X10 for that slot rises, assign type. Or simpler: when we see a slot rise and not already tracked, set type to D0? But D0 may be 0 after infeed consumed. Better record pending load.

When we issue load: set Y1, D20=1, D21=slot, D22=0, set load_pending slot/type. Also maybe set slotType[slot]=type immediately? But slot not occupied yet; if X10 false, estimator not update. When X10 true, use stored type. Need handle if load job fails? Safety prevents. Plant will make X10 true at appropriate time.

When slot occupied false (unload done), we can clear info. But need know unload target? When issue unload, set pending_unload_slot, pending_unload_rack. When rack X20.. rises, we know part placed; no need type. For estimator, hot time should stop at slot exit. We can stop updating when X10 false. The final graded time is at leaves slot. We don't need store final. But for process maybe part could be under if our estimate wrong; can't fix.

Estimator update:
Each scan:
T_air := D10 / 10.0; (D10 DINT, 0.1C)
For i=1..4:
  if X10(i) then
    if not slotTracked[i] then
       slotTracked[i] := TRUE;
       slotTemp[i] := 25.0;
       slotHot[i] := 0.0;
       if slotType[i] not 1..3 maybe use pending? 
    else
       tau := 150.0/250.0/400.0;
       slotTemp[i] := slotTemp[i] + (T_air - slotTemp[i]) * 0.1 / tau;
       if slotTemp[i] >= 180.0 then slotHot[i] := slotHot[i] + 0.1; END_IF;
  else
    if slotTracked[i] then
       // part left, maybe clear after job? Keep hot final? Clear.
       slotTracked[i] := FALSE;
       slotType[i] := 0;
       slotTemp[i] := 25.0;
       slotHot[i] := 0.0;
    END_IF
  END_IF;

But if X10 true at start (initial? all false). Good.

Threshold noise: D10 noise ±0.5C. Our estimate may lag. For safety, maybe use T_air filtered? We can use D10 directly or moving average. Noise small. But to guarantee, use threshold with margin for hot counting: count when T_est >= 180.5? This delays hot_time estimate, making conservative for min (we unload later) but could overbake. Need choose.

Instead of using estimated part temp directly, we can compute a lower bound on part temp? If D10 noise can make T_air read low, our T_est may be low. To guarantee true T>=180, require estimated T >= 180 + sensor_margin. Sensor noise 0.5C, estimation error maybe. Use 181? But if true part at 180.5, estimator 180, delay. Overbake risk. Need maybe use 180.0 and rely.

The verifier likely compares true part temp, not our estimate. We need schedule such that true part temp satisfies. If our estimate is close, okay. Use conservative for min: wait until estimated hot_time >= target + margin. For max: don't wait too long. Since target is 120, we can unload when estimated hot_time >= 105 and T_est high. The true hot_time might be slightly less if estimate overestimates. Need margin. We can require estimated hot_time >= 110 (10s margin) and T_est >= 183. Then true likely >=120 at exit. But if estimate over by >10? Unlikely. Could require 112. Need avoid overbake: extra 13s, so exit estimated ~125. If estimate under by 5, true exit 130. Safe. If estimate over by 10, true exit 115, fail min. Need margin maybe 15. Target 115. Then exit ~128. If true is 5 less, 123. Good. But if part already near overbake? We unload as soon as target reached, so not near 210. For type with fast temp? All types target 115 occurs at reach+115. Exit 128. Far from 210. So we can be conservative for min. Great. We don't need precise hot_time near max. We only need ensure not overbake due to delay waiting for robot. If robot delay can be large, part may exceed 210. Need priority to unload promptly once target reached. But if target 115, there is 95s margin to overbake. Robot jobs max 22s? But if queue of multiple parts target near same time, could delay >95? Maybe. With 4 slots, if all same type loaded together, all target same time. Need unload 4 parts sequentially; each unload job 22s? If robot busy, last waits 3*22=66s + maybe sends? If also sending rack parts, could be more. Margin 95s maybe enough, but door loads/sends could add. Need schedule to avoid backlog. We can prioritize unloads over loads/sends. If 4 unloads ready, robot does 4 unloads in 88s; last part extra hot time 66s, exit hot_time 128+66? Wait target current hot_time 115 at first decision. If robot does unload job 1, that part leaves after 13s, but during its 22s job, other 3 parts continue hot. Job 1 duration? X1 busy 22s, part leaves at 13s. For other parts, robot busy entire 22s, cannot start their unloads until job done. So last unload starts 3*22=66s after first. It has current hot_time 115+66=181 at start, leaves 13s later => 194, within 210. Good. If send jobs interspersed, could delay more. We should avoid sending while unload-ready parts waiting. Prioritize unloads. If 4 unloads + maybe sends, last unload delay 66s if no other. 194 safe. If target 120, last exit 199. Target 115 gives more margin for under, less for over. Maybe target 110? Last exit 189. Under margin smaller. Need choose target maybe 112 or 115.

But if robot also needs to load new parts, could delay unloads. We must not start loads if any part is unload-ready and robot free. So unloads go first. Sends can be deferred until no unload-ready. But sending parts on rack may free rack places needed for unloads. If rack full (6 occupied) and no place empty, unloads blocked. We need send rack parts to free places. If rack full and unload-ready but no empty rack, we must send a cooled part even if unload waiting. Priority: if no empty rack and rack has cooled parts, send before unload. But sending takes 12s, delays unload. Need manage rack capacity.

Rack cooling: parts unloaded at ~185-195C? Actually at unload time part temp maybe >180. Rack cooling to <=50 may take time. 6 places. With batch 4, after unloading 4, rack has 4 hot. Need send as they cool. If next batch unloads 4, rack may have 8 >6, so must send at least 2 before next unload batch. Sending 12s each. This can delay. Need schedule.

Maybe use one-at-a-time with rack not full? But throughput. Need robust.

We can implement a simple priority scheduler:
1. If robot free and not in job:
   a. Determine if any oven slot requires unload (unload_needed[slot] true). Also check if rack has empty place.
      - If yes and empty rack place available: issue unload for highest urgency slot (min remaining overbake margin / highest hot_time).
      - If no empty rack place: need free rack by sending a cooled occupied place. If any rack place temp <=500, issue send for one (choose maybe oldest/hottest? any). This is necessary. If no cooled rack, cannot unload; do nothing or load? If rack full and no cooled, oven unload must wait; but oven parts may overbake. Need avoid this by not unloading into rack if no future space? But rack has 6; if we keep at most 4 hot in oven and 2 on rack? We can schedule sends to ensure space.
   b. Else if no unload-needed: maybe send cooled rack parts to keep rack not full? If rack has cooled parts and maybe empty places, send to free rack and outfeed. But sending can delay future unloads? If no unload-needed, okay. However sending a part that is cooled frees rack, good.
   c. Else if robot free and no unload-needed, no urgent send? load waiting part into empty slot if conditions, but only if safe regarding overbake: if any slot's estimated hot_time is approaching max such that a load job (16s) would cause overbake before it can be unloaded? We should avoid starting load if any part is "unload_needed" (we already handle) or "at risk". If a part has hot_time > 210 - (16 + 22 + margin) maybe we should not start load. But if it's not unload_needed yet because target not reached? Actually target 115, at risk for overbake is much later. A load job 16s + possible wait could delay. We can define if any slot hot_time > 190 or predicted exit with a load delay would exceed 210, don't load. Simpler: only load if all occupied slots have hot_time < 150? But if a part is at hot_time 160 and not unload_needed? It should be unload_needed if target 115. So if not unload_needed, hot_time <115 or T_est low. So safe. But if target not met due to T_est low, hot_time could be 114. Loading 16s could push to 130, still safe. If target 115, unload_needed as soon as 115 and temp high. So load only when no unload_needed; then all hot_time <115 (or not hot enough). Load delay 16s, unload start maybe 22s? Total to unload maybe 38s, exit hot_time <115+38+13=166, safe. So okay. But if robot spends multiple loads? It can only start one load at a time. After load, X10 becomes true, part temp starts. Existing parts may reach target while robot busy with load. We should not start another load while a part is unload_needed. Our scheduler checks before each job. If during load job a part becomes unload_needed, robot busy; after load completes, unload priority. Delay limited by load duration ~16s. Existing part hot_time increases 16s, still safe if it was below target before load. If it was just below target, exit maybe target+16+? safe. Good.

But what about door open during load cools oven, may reduce part temp and slow hot_time, not overbake. It could cause under? If part was near target, cooling might reduce temp below 180 and hot_time less, delaying. But target margin maybe enough. Need ensure min. If a part has hot_time 114 and T_est 183, load door drops air, part may fall to 182, still counts. If T_est 180.5, could pause. But target 115 not reached; okay. It will later. Overbake margin large.

2. Need set unload_needed condition. We can compute when estimated part is safe to unload such that at slot exit it will have at least min hot time and not overbake. Since we unload as soon as safe, overbake not issue if prompt.

Condition for unload_needed:
- slot occupied/tracked.
- estimated hot_time >= UNLOAD_HOT_TARGET (e.g., 115.0)
- estimated temp >= 183.0 (ensure will stay hot during 13s exit)
- maybe current oven air? not necessary.
- maybe rack empty or can free.
Also ensure not too close to max? Since target low, no. But if due to robot delay, by the time we issue unload, hot_time might be > 210 - 13 - margin. We should still unload if hot_time >? To avoid overbake, if hot_time >= MAX_HOT - 20 maybe issue even if temp low? But if not yet min? Can't have both >190 and <120? It could if estimate wrong? No. If hot_time > 190, it must have min; we must unload immediately to prevent >210. So condition: if hot_time >= TARGET (115) OR (hot_time >= MAX_HOT - 30 AND hot_time >= MIN_HOT?) Actually if hot_time 190, unload even if T_est not high? If T_est <180, then hot_time could be 190 then fall below; still graded time counts while >=180, if it falls below before exit, final may be <190 but likely >120. Need unload to stop. Use if hot_time >= TARGET and T_est >= 181, OR hot_time >= (MAX_HOT - 25) (185) and hot_time >= MIN_HOT (120). But if hot_time 185 and T_est <180, it may have already been hot 185, final at least 185 if it doesn't count negative; hot_time never decreases. Graded time is accumulated while temp >=180, so final >=185 even if now below. Actually if it falls below, accumulated remains. So safe min. Need unload before accumulated >210. So if hot_time >= MAX_HOT - 25, unload regardless. But if hot_time 185 and min 120, safe. This is a failsafe.

But if estimate overestimates hot_time, true could be 165, still safe if unload. If estimate 210 but true 115? Unlikely. Failsafe may unload underbaked if estimate grossly wrong. Need not.

Maybe use two thresholds: primary target 112 with T_est >= 182. Failsafe if hot_time >= 190 (regardless) to avoid overbake. Since true likely near estimate.

Need account for unload job extra 13s. If primary target 112, exit ~125. If robot delay up to 66s for 4 batch, exit ~191. Safe. If sends delay maybe more, failsafe at 190. But if 4 parts target together and robot must send before due to rack full, delay could exceed 66. Example: 4 parts target, rack full with 6 hot, no cooled, cannot unload until some cool. That's bad: parts in oven overbake. We must prevent rack full when oven unload needed. Need rack management.

Rack capacity 6. We can choose to not unload if rack full? But oven parts need. We need ensure at least some rack space. Since oven can hold 4, rack 6, total WIP max 10. If we load 4, unload 4, rack can have 4. Next load 4, total oven 4 + rack up to? We can unload next 4 only if rack has space; if rack still has 4 hot, only 2 spaces, so can unload 2 of 4; other 2 wait. That might be okay if cooling fast enough? But if not, oven overbake. Need schedule to keep rack space: send parts before they block.

We don't know cooling rate. Parts cool in still air. No parameters. Need robustly use pyrometer; can only send when <=50. If cooling slow, rack may fill. But time limit 2h; rack 6. Need manage WIP. Maybe unload parts sequentially not all at once? If we unload only one at a time and wait for rack space/cooling, but oven other parts continue. Could be okay if batch not all ready at same time? If same type, they ready together. Need send some before unloading all.

We can choose a production pace: load at most 2 parts at a time? Or use oven 4 slots but stagger loads so unload times stagger, reducing rack pressure. But door losses from staggered loads. We can design schedule to keep at most 4 oven + 2 rack? Let's think.

Rack cooling time unknown. But pyrometer measured; we can wait. To ensure no oven overbake, we need guarantee rack space by the time parts need unload. We can proactively send cooled parts whenever available, even if no unload needed. That frees rack. If cooling is slow, there may be no cooled parts. But if no cooled parts and rack full, we cannot unload; oven parts may overbake. How to avoid? Don't load too many such that all need rack simultaneously before any can cool. But if 4 same type, they unload at similar time; rack may already have previous batch not cooled. Need know cooling time. Could be e.g., from 190 to 50 in still air with time constant maybe 300s? 4 parts on rack could take >500s. 6 places enough for 2 batches (8?) no, 6 only 1.5 batches. If cooling slow, need not have >6 in oven+rack. Since oven 4, rack 6, can have 10 WIP. If 12 parts, need throughput.

Maybe process one at a time ensures rack only one part at a time, but time limit maybe? Let's recalc one-at-time with continuous tau: Type3 total in oven to target 115: reach 180 790 +115 =905, leaves 918. Plus load 16? Entry after 16, unload start 905 after entry, job 22, total from load start to part out of oven 941. Then rack cool unknown. 12 type3 sequential: 12*941=11292s (3.1h) >2h. But time limit maybe not fail? It says 2h enough for any sensible schedule; one-at-time maybe not sensible? Need batch.

Can use 4 slots but stagger types. We don't know order. Worst 12 type3. Need 3 batches. For each batch, 4 parts in oven. Rack must handle 4 at a time. 6 places can hold 4. If cooling time < time for next batch (900s), fine. If cooling time >900s, 6 places still can hold 8? No. But 12 parts, after first batch 4 on rack, second batch 4 in oven. If first 4 not cooled, cannot unload second 4 all; but can unload 2 into empty 2, other 2 wait. Wait time maybe > overbake margin. Need cool within ~100s? Maybe still air cooling from 200 to 50 likely not that fast? Let's estimate natural convection: tau maybe 300-600s. 200 to 50: if room 25, tau 300, t=300 ln(175/25)=623s. That's >900? close. If tau 400, t=831s. 6 places can hold 4 first batch while second batch bakes 900s; by end of second bake, first may be ~40-60C, can send. Then rack has second 4 plus maybe first sending. Could work. If 3 batches, first batch has 1800s to cool, enough. The critical is second batch when first still hot. Need unload second 4; rack has 4 first hot + maybe 2 empty? Actually first batch 4, rack has 4, 2 empty. Second batch 4 need 4 spaces; only 2. We can unload 2, wait for first to cool/send 2, then unload remaining 2. The remaining second parts wait in oven. How much? If first parts cool to 50 after ~600-800s from unload. Second batch ready at same time as first unload? Let's timeline: Load batch1 at t=0, ready unload at t=900. Unload 4 over t=900-988. Rack 4 at t~980. Batch2 loaded maybe earlier? We can load batch2 while batch1 baking, e.g., at t=0? Oven has 4 slots, no. Could load batch2 after some batch1 unloads? But batch1 all ready same time. If wait, batch2 ready at 900 + load time + 900 = ~1820. At t=900-988 rack 4. They cool. At t=1820, 840s later, likely cooled (if tau 400: 50 reached at 831). So rack has 2 empty? Actually all 4 may be sendable. We can send them (4*12=48s) before unloading batch2, free 4 spaces. Good. So 2 batches can work if cooling < batch time ~900s. If cooling >900, maybe still 2 empty? If tau 600, t=1000s to 50, at 840s temp ~70C, not sendable; only 2 spaces. Could unload 2 of batch2, wait 160s for 2 to cool, send 2, unload next 2. Batch2 remaining wait ~200s; target margin 95s, might overbake. Need priority and maybe don't load batch2 until batch1 cooled/sent? But oven empty after batch1 unload; we can delay batch2 load to allow rack clear. Time limit still okay? If wait 1000s between batches, total 3*900+2*1000=4700s <2h. So we can be conservative: before loading a new batch, ensure enough rack space/cooling? We can load one at a time when rack has space. This avoids oven overbake? If oven parts ready while rack full, can still wait? Need ensure.

Maybe a simple scheduler with priority and capacity checks will pass if it avoids loading when rack too full and sends as soon as possible.

We need decide loading policy:
- Load waiting part into an empty slot only if robot free, no unload_needed, and enough rack capacity to handle future unloads? For safety, maybe limit total WIP: number of occupied oven slots + number of occupied rack places <= 6? Since rack 6. If total WIP <=6, then when oven parts need unload, rack has at least? If oven has 4, rack 2; when unloading, need 4 spaces eventually, but rack 2 + can send as they cool. If total WIP 6, rack may have 2. Could still block if 4 oven ready and rack 2 full hot. But if total WIP 6, rack count 2, so 4 empty; can unload all 4? Wait rack places 6, if rack count 2, empty 4. Yes. So if before loading ensure rack count + oven count <=6? Then when oven ready, empty rack >= 6 - rack_count. If oven_count=4, rack_count<=2, empty>=4, enough for all current oven. Good! This prevents rack full blocking. But total WIP limit 6 means oven capacity 4, rack at most 2 when oven full. Throughput: 12 parts, 6 WIP. If bake 900s, can have 4 in oven, 2 in rack. After unloading 4, rack 6, oven 0. Need send rack parts to bring rack <=2 before loading next 4? Because total WIP 6: oven 4 + rack <=2. So before loading 4, need rack count <=2. That may require sending 4 rack parts (if all occupied). Sending 4*12=48s after they cool. Cooling maybe ~900s, enough. This seems robust.

Can we implement total WIP limit 6? Count occupied oven (X10 sum) + occupied rack (X20 sum) <=6 before load. But if we load one at a time, after each load WIP increments. We can allow up to 6. If oven empty and rack 2, can load 4 (WIP 6). If rack 4, only load 2 (WIP 6). But if oven 2, rack 4, can load 0. This keeps enough rack empty for oven? Suppose oven 2, rack 4, empty rack 2. If those 2 oven ready, enough. Good. Suppose oven 3, rack 3, empty 3. enough. So invariant: empty rack >= oven_count if total WIP <=6? empty_rack =6-rack, oven=total-rack, total<=6 => empty_rack >= oven. Yes. Thus at any time, there are at least as many empty rack places as oven parts. When all oven parts need unload simultaneously, there are enough rack places to unload all without waiting for sends. Great! This is a strong safety strategy. It may reduce throughput but likely within 2h. Need check worst-case time: 12 parts, total WIP 6. Batches maybe 4 oven + 2 rack. To load next batch, rack must have <=2. If rack 6 after unloading 4, need send 4 to get rack 2? Wait if oven empty, rack 6. To load 4, total WIP before load rack 6 >2, not allowed. Need send until rack <=2, i.e., send 4 parts. They must be cooled. So between batches, wait for 4 parts to cool and send. If 4 parts unloaded at similar time, all cool in parallel. Time to 50 maybe 900s. So batch cycle ~bake 900 + unload 88 + wait until rack<=2 (maybe similar to cooling) + send 48. For type3, ~1000-1100s per batch, 3 batches ~3300s <2h. Good. For type1, bake ~400s, cooling maybe from 190 to 50 maybe 500s, cycle ~600, 3 batches 1800. Good.

But if rack has 2 old parts and we load 4, those 2 may cool and be sent during bake, freeing more. Good.

Could we improve by loading 2 when rack 4, keeping pipeline. But simple load if total WIP <6 and empty slot, no unload_needed. It will load up to 6 WIP. Example: oven 4, rack 2. During bake, rack parts cool/send, rack decreases. We might load? Oven full no empty. After unloading 4, oven maybe 0, rack 6. It will send until rack<=2 before loading. Good.

What if parts have different types, unload times staggered. The invariant still helps: empty rack >= oven_count at all times, so any set of oven parts can be unloaded as they become ready, one by one, because at the moment a part needs unload, oven_count <= empty_rack? If total WIP <=6, empty_rack >= oven_count. Even if some oven parts not ready, the ready one has an empty rack. As we unload, oven_count decreases, rack_count increases, total WIP same; empty_rack decreases, oven_count decreases, inequality empty_rack >= oven_count remains? If total WIP constant T<=6, empty=6-rack, oven=T-rack, empty-oven=6-T >=0. During unload, T constant, so yes. During load, we only load if T<6, after load T<=6. During send, T decreases, empty increases. So invariant holds. Therefore no need to wait for rack space for unloads, as long as we maintain T<=6. Nice.

Thus scheduler can prioritize unloads; rack space guaranteed if invariant. We must ensure we don't load when T=6. Count T from inputs: oven_occupied + rack_occupied. But during transition (part in robot) inputs? Robot job: during load, waiting part becomes slot; X0 false, X10 true at placement. WIP maybe counted by inputs; robot holding part not counted? Infeed part X0 true counts? We don't need include. For load validity, check T < 6? If X0 true and slot empty. If T=6 (oven+rack=6) no load. But if X0 true not counted, T could be 5, load makes 6. Good. If T=6 and slot empty? That means oven_count < rack_count? e.g., oven 0 rack6; empty slot but no rack space enough; don't load. Good.

Need ensure invariant initially T=0. We load only if T < 6. But what if an unload is in progress: slot occupied, rack empty; robot moving part. Inputs during job: X10 true until 13s, X20 false until 22s. T=oven+rack constant? At start unload: T includes slot. During door open, slot true, rack false. At 13s slot false, T decreases by 1 until 22s rack true, T increases by 1. So T can temporarily decrease (part in robot). That's fine; invariant empty_rack >= oven_count may be even better. At 22s, T back. Load: X0 true, slot false. During job, part in robot, T maybe unchanged? At 16s slot true, T increases. If we checked T<6 before job, after job T<=6. Good.

Thus total WIP limit 6 is powerful.

Now scheduling with invariant:
Priority:
1. If robot free:
   - If any slot unload_needed:
       find slot with highest urgency (largest hot_time or closest to max). Issue unload to first empty rack place (guaranteed at least one? If oven_count>0 and T<=6, empty_rack =6-rack >= oven_count? If some slot occupied, oven_count>=1, so empty_rack>=1). Good.
   - Else if any rack place can be sent (temp <=500) AND (rack_count > 2? or T==6? or we want keep rack low). We can send cooled parts to reduce rack count, especially to allow loading. If no unload needed, and rack has cooled, we should send. But sending a part when rack has empty places and no oven unload may delay loading? It takes 12s, but frees a place; likely beneficial. However if T<6 and waiting part available, maybe load now to improve throughput; sending later could free rack. Which priority better? If T<6, loading a new part adds WIP; sending removes WIP. Both. If we send first, may delay load 12s. If we load first, robot busy 16s; sending after. Need maintain invariant. If rack has cooled parts, sending them frees rack; but loading only requires T<6. If T=6 and no unload needed, must send to get T<6 before loading. If T<6, we can load. But if rack has many hot parts not cooled, no choice. If cooled parts exist and T<6, maybe send to keep rack low? Throughput: robot is bottleneck; total jobs fixed. Priority order shouldn't affect total much, but can affect cooling. Sending earlier frees rack, reduces WIP, maybe less oven overbake? But if no unload needed, oven parts are far from target; loading earlier may be better. However sending a cooled part takes 12s; loading 16s. If we load first, robot busy; rack place remains occupied while could have been sent. Not big. Need avoid sending so much that loading delayed and oven underutilized? Time limit okay. Simpler: if no unload_needed, then if T==6 (or rack_count >=4?) send cooled if available; else load. But if T=5 and rack has 3 cooled, loading to 6 may make later need send 4 before next batch; but that's fine. If we send cooled first to T=4, then load. Maybe better to keep rack <=2 before loading batch. We can implement: If no unload_needed:
      - If T == 6 and any sendable rack: send (choose one).
      - Else if waiting part available and empty slot and T < 6: load (choose empty slot).
      - Else if any sendable rack and rack_count > 2: send? To proactively reduce rack. But if T<6 and we just loaded? We'll load repeatedly until T=6 or no waiting. Then send if T=6. This will load up to 6 WIP, then send cooled when no unload needed and T=6. Good.
      - Else if any sendable rack and (rack_count >= 4? or T==6?) send. If T<6 but no empty slot? Then oven full, rack= T-oven; if T=5 oven full 4 rack1, no load. If sendable rack, send to T=4, but no empty slot to load, maybe do nothing. Sending frees rack but not needed. Could do.
   - Else no load (no waiting part or T=6 no sendable) do nothing.

But consider: oven full 4, rack 2 (T=6), no unload_needed yet. Some rack parts cooled. Our rule T==6 send cooled, so robot sends while oven baking. Good, frees rack. After sending 2, T=4, then can load? Oven full, no empty slot, so no. It will wait until oven unloads. Good. If oven has empty slot (e.g., 2 oven, 4 rack T=6), no unload_needed, sendable rack? If T==6, send cooled, reducing rack, then T<6 and empty slot, load. Good.

But what if T==6 and no sendable rack, oven has empty slot (2 oven,4 rack hot). Cannot load, no unload_needed. Robot idle until either oven parts need unload or rack cools. That's okay; prevents overfill.

Need ensure if a slot becomes unload_needed while robot idle and T==6 no sendable? Invariant says if oven_count>0, empty_rack>=oven_count. If T=6 and oven_count=2, rack=4, empty_rack=2, enough. So unload can proceed. Our priority unload first, so okay.

Now need choose rack place for unload. First empty 1..6. Since invariant enough, okay. For send, choose a rack place with X2x true and D4x <=500. Which one? Could choose first sendable. Maybe choose the oldest/hottest? We don't track age. First is fine. To ensure all parts go out, any.

Need choose slot for load. First empty 1..4. But maybe choose slot that minimizes door effect? All same. Could choose slot where part type? We don't know future types? D0 waiting. Maybe load in any. For scheduling stagger, maybe fill slots. First empty.

Need choose unload slot. Urgency: We have slotHot and maybe slotTemp. Need issue when unload_needed. If multiple, choose max (slotHot / (MAX_HOT - slotHot)) or highest hot_time. But if one near failsafe, highest hot_time. Use DINT? REAL. Select slot with slotHot >= needed threshold. Since we issue as soon as needed, all needed maybe similar. Use highest slotHot.

Need avoid starting unload if estimated part not actually in slot? Use X10 true.

Need track type for estimator. When load job issued, we set slotType[slot] := D0. But if X10 already true? Safety ensures empty. If D0 not 1..3, don't load. When slot becomes occupied, if slotType not set, maybe use D0? But D0 may have changed. Use pending_load_slot array? We can set slotType immediately. But if load job is refused? We don't start invalid. Plant will occupy. If for some reason slotType missing, we can default to 2? But should not.

However, X10 might become true not from our load? Initial all false. Only loads. Good.

But there is a nuance: If we set slotType before occupancy, and slot occupancy later, estimator initializes. If slot occupancy falls after unload, clear. If we issue unload, slotType remains until clear. Good.

Need detect job finish and pending. We can use M bits:
M0: robot_start (Y1) maybe.
M1: job_pending (we have started a job and waiting to see X1)
M2: job_busy_seen
M3: load_pending? maybe not needed if set slotType.
M4.. maybe.

But we can just use VAR flags.

Y1 rising edge: We need set Y1 true for exactly one scan. We can use a bool flag robot_cmd_pulse. When schedule job:
  D20 := job; D21 := slot; D22 := place;
  Y1 := TRUE;
  job_pending := TRUE; job_busy_seen := FALSE; job_counter := 0;
Else if not job_pending Y1 := FALSE.
Each scan if job_pending:
  if X1 then job_busy_seen := TRUE; job_counter := job_counter + 1;
  else if job_busy_seen then job_pending := FALSE;
  // timeout safety? If X1 false after 1s maybe finish? But if robot job duration min 12s, if X1 not seen due to issue, could clear too early. We can require job_counter > 100 (10s) and X1 false. But if X1 true for 12s, okay.
Better: after issuing, set job_wait_start TRUE. On next scans:
  if X1 TRUE: job_wait_start := FALSE; job_running := TRUE; job_scan_count := 0;
  elif scan_count > 100 (10s) and X1 FALSE: assume not started? But safety? Could clear to avoid stuck. But if robot failed, maybe no.
When job_running and X1 FALSE: job_pending := FALSE.
Also D2 last job finished could be used: if D2 != last_D2 and X1 false. But X1 enough.

Need ensure not start new job while job_pending. If X1 false before job starts (shouldn't), our pending may block. Use timeout 10s to clear. But if we clear and Y1 remains? Y1 set false after one scan. Fine.

But if we issue Y1 and X1 becomes true on next scan, job_pending true. We should not clear if X1 false on the scan before X1 true? We can use job_wait_start and a counter. Pseudocode:
if Y1_pulse this scan:
  Y1 := TRUE;
  M_job_cmd := TRUE;
  M_job_seen_busy := FALSE;
  M_job_timer := 0;
else if M_job_cmd:
  Y1 := FALSE;
  M_job_timer := M_job_timer + 1;
  if X1 then M_job_seen_busy := TRUE;
  if M_job_seen_busy and X1 = FALSE then M_job_cmd := FALSE;
  if M_job_timer > 1000 and X1 = FALSE and not M_job_seen_busy then M_job_cmd := FALSE; // safety 100s? but job max 22s. Use 300 scans (30s) no busy => clear.
else Y1 := FALSE;

But if job_pending true and X1 true, timer continues. Good.

Need maybe use F_TRIG/R_TRIG? Could simplify: Use R_TRIG on X1 to detect start? But we need know finish. Use manual.

Now estimator details and constants.

Time unit: scan 0.1s. We can use REAL seconds. Or use DINT tenths of second. D registers DINT, but VAR REAL allowed. Use REAL for temp/hot. Conversion from DINT to REAL: REAL_TO? In IEC, REAL(D10) * 0.1. Need supported conversions: <type>_TO_<type>. Use D10_TO_REAL? IEC 61131-3: REAL_TO_INT, etc. But D10 is device, not typed? We can do T_AIR := D10 * 0.1; DINT*REAL? IEC supports mixed? Better: T_AIR := REAL_TO_DINT? Hmm. In ST, arithmetic type rules: DINT and REAL maybe convert? To be safe: T_AIR := D10_TO_REAL(D10) * 0.1; But device D10 is a variable of DINT? The syntax D10_TO_REAL(D10) may work? They support conversions. Or use T_AIR := D10 / 10.0; DINT/REAL yields REAL? Likely. Use `T_AIR := D10 / 10.0;` if D10 DINT. In IEC, division of DINT by REAL should result REAL with implicit conversion? Not sure. Safer: `T_AIR := D10_TO_REAL(D10) / 10.0;` But function name? `<type>_TO_<type>` e.g., DINT_TO_REAL. Use `D10_TO_REAL(D10)`. Similarly D40.

But D10 is an input address, can be passed to function? Yes.

Time constants: tau type 1=150.0, type2=250.0, type3=400.0. dt=0.1.

Threshold: 180.0. Min=120.0, Max=210.0.

Unload target: Need choose constants. Let's analyze with continuous tau and batch invariant.

If we set UNLOAD_TARGET_HOT = 115.0 and TEMP_MARGIN = 183.0. For all types, at hot=115, part temp above threshold as computed if air 205. But door openings during load/unload of other parts may lower air and part temp. Could part temp be lower than 183 at hot=115? Suppose many door openings cool oven; part temp might hover near 180 for a long time, hot_time accumulates slowly. At hot=115, temp could be just 180. If air has been dipping, maybe 181. We require temp >=183, so delay until temp recovers. But if air keeps dipping due to loads/sends, may delay. However no load if unload_needed? We set unload_needed only when temp high and hot target. If not, robot may load (if T<6) causing door drops. Could a part stay at hot~114, temp~181, and robot repeatedly loads other parts, causing door drops and preventing temp>=183, so unload_needed never true, part eventually? Hot_time may pause but robot can only load if T<6 and empty slot. If oven full, no loads. If oven not full, total WIP<6, there is empty slot. It may load new parts, door drops. The part's hot_time might approach 115 but temp not high; robot loads more, WIP=6, oven full. Then no loads; oven air recovers, temp rises, unload_needed. Delay maybe okay. Overbake margin large (target 115). It could take many cycles? If WIP limit 6, at most 4 oven. If one part is slow due to door, others maybe. It will eventually.

But if a part's hot_time reaches 115 but temp only 182.9, we delay; robot may be free, no other load because T=6; it idles, air recovers, temp rises. Good.

Failsafe: if hot_time >= 190.0, set unload_needed regardless of temp. But if temp low and hot_time 190, part has accumulated enough; unload now. During 13s, accumulated stays 190+, final >210? Wait if hot_time estimate 190, plus 13 =203, safe. If estimate over by 10, true 180, plus 13=193. safe. If estimate under by 10, true 200, plus 13=213 overbake. But by 190, overbake margin 20s. Need maybe failsafe at 185 to allow 13 + delays. But if we use primary target 115, we should never reach 185 unless robot blocked. If blocked by no sendable? Invariant should allow unload. Robot might be busy with send (12s) or previous unload (22s). Delay after target maybe up to ? Suppose 4 parts target, robot does sends because T=6 and no unload_needed? But unload_needed priority, so as soon as one true, no sends. If 4 true simultaneously, robot does 4 unloads, last delay 66s. At start last hot=115+66=181, leaves 194. So reaches failsafe 185 maybe not. If sends interspersed? Priority prevents. If robot busy loading when target becomes true, load duration 16s, then unload. Last of 4 maybe 16+66=82 delay, leaves 210? 115+82+13=210 exactly. Could be tight. Need account for load in progress. We can avoid starting load if any slot is close to target. E.g., if any occupied slot has hot_time > 100 and temp high? Or predicted time to target < load duration? We can define "do not load if any slot hot_time > 90" to prevent delay. Since target 115, if load takes 16s, hot becomes 131, still safe. But with 4 queue delay 66, total 82. If start load at hot 90, last exit 90+16+66+13=185. safe. If start load at 100, last 195. safe. If start at 110, last 205. safe but tight. To be safe, don't load if any slot hot_time >= 100 (and maybe T_est > 175). But what if hot_time 99 and temp low, not near target? Could still be 99 accumulated; it must have been hot 99, likely safe. Don't load. This reduces throughput? Only last 15s before target. Fine.

Better: Define `unload_ready` = hot_time >= 115 and temp >=182. `unload_warning` = hot_time >= 95 or temp >=181 and hot_time >=80? If warning, no load. Also no send? Sends could delay; if any unload_ready, no send. If warning, we might still send? Sending 12s could delay target by 12. If hot_time 95, plus send 12 + queue 66 +13 =186, safe. Could allow. But to be conservative, if any hot_time >= 90, prioritize no non-essential jobs? If no unload_ready, but hot_time 90 and robot free, maybe load would be okay. We can simply not load if any occupied slot hot_time > 90. Sends maybe okay if T=6? But sending can delay unloads; if a part reaches ready during send, robot busy 12s. Still safe. We can prioritize unload ready over send. Good.

Let's choose constants:
MIN_HOT := 120.0; MAX_HOT := 210.0;
TARGET_HOT := 112.0? Need under margin. Let's formalize.

We need guarantee final hot_time >=120. We start unload when current estimated hot = H_start. The part remains in oven for E = time from start to slot exit. It is 13s after start (unload part leaves at 13s). But if robot job starts later? H_start at start of unload job. During E, it may count additional hot time up to E, but could be less if temp drops. To guarantee final >=120, need H_start + guaranteed_additional >=120. Guaranteed_additional could be 0 conservative. Then H_start >=120. But then extra up to 13 (and queue delays) risk overbake. We can choose H_start >=120 to guarantee min without relying on continuation. Then final at least 120 even if no additional. Overbake: if start at 120, plus E=13 plus queue delay D. For 4 batch, D up to 66 (if all ready and no loads). Final worst 120+66+13=199. Safe. If load in progress 16, D=82 =>215 over. So prevent load when hot near 120. If no load in progress, 199 safe. If send in progress 12, D=78? If ready during send, D=12+66=78, final 211 over. So prevent send when hot near? Or priority: if unload_ready, robot won't be sending unless it was already sending. If a part becomes ready while robot sending (12s), delay 12 + queue 66 =78, final 211. Tight. We can avoid starting sends when any hot_time >= 100? Then if part becomes ready during send, it was hot 108 at send start? Wait send duration 12; if hot at send start 108, ready at 112? Actually ready 120. If no send when hot>=100, send won't be active when hot reaches 120 if it crossed 100 20s earlier; send max 12s, so it would finish before 120. But if 4 parts queue? If send started at hot 99 (allowed), part reaches 120 21s later, send finished. Good. So don't start non-unload jobs (load or send) if any occupied slot hot_time >= 100. Then robot will not be busy with non-unload when a part reaches 120 (unless it was already unload? no). It could be busy with an unload for another ready part; that's queue. Queue 66. Final 199. Safe.

If H_start=120, under min guaranteed (estimate true? If estimate over by 5, true 115, fail). Need margin for estimator error. Use H_start=125? Then worst final 125+66+13=204. Safe, under margin 5. If estimate over by 5, true start 120, final true at least 120? If no additional, 120. Good. Use TARGET_HOT=125. Then queue worst 125+66+13=204 <210. If load in progress prevented by hot>=100? If load started at hot 99, it could be active when part reaches 125? Load duration 16, 26s after hot99, so finished before 125. Good. If send started at hot99, 26s, finished. So no non-unload busy. Queue of 4 unloads: last starts 66s after first. If first starts at 125, last current 191, leaves 204. Safe. Margin 6s to max. Estimator over/under? If estimate under by 6, true last 210. Hmm. Need more margin. Use TARGET_HOT=120 gives last 199, margin 11. But under estimator error. Maybe target 122? Last 201, margin 9. Under margin 2. Need balance.

We can reduce queue delay by not allowing 4 parts ready simultaneously? If we stagger loads or choose unload target based on entry time? We could load parts staggered so their unload times spread, reducing queue. But fixed order, types. We can choose load order into slots? All waiting parts arrive sequentially; we can delay loads to stagger. For worst 12 same type, if we load 4 simultaneously, they ready together. Queue 4. If we load them staggered by e.g., 30s, ready times stagger, queue less. But door losses and throughput. Could implement load rate limit: only load one part, then wait some scans before next? But infeed X0 likely becomes true for next part after load. We could limit oven count? Maybe use 2 slots at a time? Let's evaluate.

If process 2 at a time, 12 parts 6 batches; batch time ~900, queue 2 delay 22, final 125+22+13=160. More margin. Cycle maybe 900+ unload 44 + cooling wait. 6 batches *1000=6000s <2h. 4 slots wasted but safe. Could choose max oven simultaneous 2 or 3. But door losses? Loading 2 at a time means more batch cycles, more door openings? Total door openings same per part load/unload; staggering within batch maybe. Time limit 2h: worst type3: reach+target 905 + unload 13 =918 in oven. If 2 at a time, 6 cycles. If between cycles need rack clear: 6*~1000=6000s, okay. If cooling slow 1000, cycle 1900? 6*1900=11400 >2h. But rack 6, with 2 oven WIP limit maybe rack can hold 4. Let's design with max oven count 2, total WIP limit maybe 6: oven 2, rack 4. After unloading 2, rack 6, need send 4 to load next 2? If cooling 1000, cycle: bake 918, unload 2*22=44, wait for 4 rack to cool? They were unloaded at different times maybe over 44s. Need send 4 to reduce rack to <=? If total WIP limit 6 and want load 2, rack must <=4. If rack 6, send 2 only to rack 4 (T=6). Not 4. Wait: total WIP oven0+rack6=6. To load 2, before load T must <6? If T=6, no load. Need send until T=5? Then load one makes 6. But after loading one, T=6, no second load until send one? That would be one at a time if strict T<6 for each load. We can allow load if T<6 before each load. To load 2 from rack6, need send 1 to T=5, load ->6, but then no more. So effectively one-at-time. Not good.

Total WIP limit 6 with oven_count N requires before loading k parts: rack + (oven+k) <=6. If oven0 rack6, cannot load. Need send until rack <=4 to load 2. So send 2 parts (not 4). After loading 2, T=6 (oven2 rack4). During bake, rack4 cool/send. At unload time, rack4 maybe cooled, send 2 to rack2, then unload 2 to rack4. Then rack4. So between batches send 2. Good. If max oven 2, need only keep rack <=4 before loading. With 6 rack places, 2 oven, 4 rack. Cooling 2 parts per batch. If cooling slow, need wait for 2 parts to cool and send. Cycle maybe 918 + wait for 2 to cool (from previous unload) + send 24. If cooling 1000, first batch rack2 (after unload) wait 1000? Actually previous rack2 unloaded at cycle end; next bake 918, likely cooled. Cycle ~918+44+ maybe 0+24=986. 6 batches 5916s. Good. If cooling 1500, first cycle? First batch after unload wait during second bake 918 <1500, not cooled; need wait 582 before unload? But oven parts ready at 918; rack has 2 hot, 4 empty, can unload 2 (invariant empty>=oven). After unloading, rack4. Need send 2 to cool before next load; wait remaining 1500-918=582. Cycle 918+44+582+24=1568; 6=9408 >2h. But is cooling 1500 plausible? Still air from 190 to 50 maybe maybe 1000-2000. Time limit 2h enough for sensible schedule maybe with 4 oven. If 2 oven, 6 batches could timeout if cooling slow. 4 oven reduces cycles to 3, better for cooling slow. So use 4 oven.

Need manage 4 queue overbake margin. We can stagger loads to reduce simultaneous readiness. For 4 same type, if we load them one at a time with small delays, their target times stagger by delay. Robot load jobs take 16s each; if we load sequentially with no wait, entry times stagger by 16s (plus door?). Then ready times stagger by 16s. Queue delay for last maybe less? Let's simulate: Load slots 1-4 sequentially. Each load job 16s? Entry maybe at 16 after start, job complete 16. So slot1 entry t=16, slot2 t=32, slot3 48, slot4 64. Ready (hot=125) at entry+905? for type3: 921,937,953,969. Robot after loading all free at 64. Unload slot1 at 921, job 22. slot2 ready 937, robot busy until 943, delay 6, start 943. slot3 ready 953, robot busy until 965? slot2 job 943-965, delay 12, start 965. slot4 ready 969, robot busy until 987? slot3 965-987, delay 4, start 987. Exit slot4 1000. Hot_time at exit: slot4 start current hot = target 125 + (987-969)=143? Wait current hot at start 987: it has been hot since entry+? If target 125 at 969, by 987 hot=143, leaves 156. Final hot 156, far below max. Actually queue delay not 66 because ready staggered. If we wait for all slots ready simultaneously (load batch, all entries same? Can entries be same? Robot sequential, no. Even if load jobs queued, entries stagger by load duration. So max simultaneous not 4 exact. But if types differ, maybe. Still, queue delay less.

What is load job duration? It might be 16s (door closes) or 22? If load complete when part placed at 16, X1 false at 16. So entry stagger 16. If load job complete 22, stagger 22. Good. Thus 4 unloads staggered by 16-22s. Queue delay last maybe ~ (3*22) but ready stagger 3*16, net small. Worst final safe.

Therefore target 120 or 115 okay.

Let's choose TARGET_HOT := 120.0? To guarantee min, require T_est >= 180? If start at hot=120, final at least 120 even if no additional. If estimate accurate. Add temp margin to ensure no issue. Use TARGET_HOT := 122.0 for estimator margin. Then worst with 4 ready same time: last exit 122+66+13=201. Margin 9. If estimate over by 5, true start 117, final maybe 117 if no additional, fail. Need maybe target 125. Margin overbake 6. Which risk higher? Estimator error likely <5s. Door noise maybe. Use TARGET_HOT := 125.0. Also failsafe at 185? If due to delay, current hot 185, start unload, leaves 198, safe if estimate accurate. If estimate over 5, true 180, leaves 193. If estimate under 5, true 190, leaves 203. safe. Use failsafe 185.

But if primary target 125, normal last exit ~? With stagger, much less. Overbake margin good. Under margin 5. Could use 127. Let's pick 125.

Need ensure part has reached 180 long enough? Target 125 implies it has accumulated 125 at >=180, so min satisfied at current. Even if no additional, final >=125. Good. So no need rely on 13s continuation. Temp margin not needed for min, but to ensure if it falls below before exit, accumulated remains 125. Accumulated hot_time never decreases, so min safe. Actually if estimate true, current hot=125, final graded time is accumulated until slot exit; if temp falls below, accumulated stays 125. So min guaranteed. Thus we can ignore temp for min. For overbake, current hot=125, plus delay and exit. Need keep final <=210. So primary condition can simply be slotHot >= TARGET_HOT (125) and X10 true. No temp needed! But wait: Our slotHot is estimated. If estimate overestimates by >? Could true current <120. Need margin. But temperature not needed. We can add condition temp >= 180? If estimate says hot=125 but temp<180, it means it was hot then cooled; accumulated still 125. Unloading now safe min. If temp<180 due to estimate? okay.

However, if we unload when hot=125 but part temp is well below 180, it will go to rack cooler, no issue. Process only cares accumulated time at >=180. So we don't need temp high. This simplifies. But can a part have hot=125 while temp below 180? Yes after a big door cool, it may fall below; accumulated remains. Unload safe. Good.

Thus unload_needed: slotHot >= TARGET_HOT (e.g., 125) OR slotHot >= FAILSAFE (185). Actually primary covers. Need maybe ensure it is actually occupied. Also maybe ensure it has been in oven enough? Hot time only accumulates when temp>=180, so yes.

But if our estimator uses T_air D10 with noise, slotHot could reach 125 early due to high air noise? Noise ±0.5, part temp threshold 180. Overestimate of hot_time could be maybe a few seconds. Target 125 gives 5s margin. Could be enough. To be safer, use threshold for temp with hysteresis: count hot_time only when T_est >= 180.5, or require T_est >=181. But then under. Maybe use 180.0.

We can filter D10 to reduce noise. Use a first-order low-pass filter with tau maybe 2s? But door dynamics 60s; noise 0.5. Filtering may lag, but okay. We can use moving average? No arrays? We can use a simple filter: T_AIR_F := T_AIR_F + (T_AIR - T_AIR_F)*0.1/2.0 (tau 2s). But oven air during door changes fast (3C/s), 2s lag small (6C). Might delay part temp estimate. Could use direct. Noise 0.5 on air affects part temp small? For tau 150, a 0.5 air error yields part temp error 0.5*(1-e) ~ up to 0.5C. Threshold margin maybe. Hot time error small. Use direct.

Could use hysteresis for part temp: hot_time increment when T_est >= 180.5; but if true at 180, we undercount. Target 125 covers? If true hot 120, estimate with threshold 180.5 may be 110, delay. Safe. But overbake? We unload later. Use threshold 180.0 for count, target 125.

Now, what about part temperature at load: It enters at 25C, but if it waits in infeed, temperature? Spec: A part enters at 25C. It may wait? X0 waiting; D1 parts still to load. Parts arrive fixed order. If it waits at infeed, does it stay 25? Probably yes. We initialize at 25 when loaded.

Oven air D10 noise "about 0.5 C sensor noise". We can ignore.

Rack pyrometer: D40..D45 in 0.1C. Send when <=500. But if sensor noise? Not specified. Could use <=500. If part true 50 but reads 501 due to noise, waiting may never? It will cool further, okay. If true 50 but reads 499, send. Good.

Completion: every part sent. We can detect when D1? D1 is parts still to load, not sent. There is no output for completion. Program just continues. The verifier likely stops when all outfed. We don't need set flag. But maybe need avoid starting jobs after all parts? If D1=0 and X0 false and no WIP, idle. Fine.

Safety: never start impossible job. We must ensure before Y1:
- robot free: not job_pending and X1 false. Our scheduler only when `robot_idle` true. Define robot_idle := NOT X1 AND NOT job_pending? But if job_pending and X1 false before seen busy, robot not idle. Good.
- Load: X0 TRUE, D0 in 1..3, D1 >0? D1 includes waiting; if X0 true should >0. Slot empty: corresponding X false. Total WIP <6? For safety not required but for process. Also maybe not if slot already has slotType? Use input X. If X0 false no. If D0=0 no. If slot occupied no. If X1 true no. If job_pending no.
- Unload: slot X true, rack place X false, robot idle. Also maybe only if slotHot >= target? Safety doesn't require, but process. If we start unload underbaked, fail. So yes.
- Send: rack place X true, D4x <=500, robot idle. Outfeed always accepts. No other.

Need be careful with D21/D22 when job not using. For load, D22 maybe 0; for unload, D21 slot, D22 rack; for send, D21 0. Outputs keep value. Should set each job.

Rack place selection for unload: first empty place. But if invariant, at least one. Use FOR i=1..6 if NOT X20+i? Can't address dynamic X? IEC ST doesn't support X20 + i. Need use CASE or individual checks. We can use array? Inputs are individual X. We can create helper? User-defined functions not supported. Need code with CASE or IFs. For selecting first empty rack, use:
rackPlace := 0;
IF NOT X20 THEN rackPlace := 1;
ELSIF NOT X21 THEN rackPlace := 2;
...
END_IF;
Similarly first occupied sendable:
sendPlace := 0;
IF X20 AND D40 <= 500 THEN sendPlace := 1;
ELSIF X21 AND D41 <= 500 THEN sendPlace := 2;
...
END_IF;

For slots, use individual.

Counting oven/rack occupied:
ovenCnt := 0; IF X10 THEN ovenCnt:=1; etc. rackCnt similarly. Or use DINT.

Total WIP = ovenCnt + rackCnt.

Slot selection for load: first empty slot:
loadSlot := 0;
IF NOT X10 THEN loadSlot:=1; ELSIF NOT X11 ...

Unload slot selection: Need choose among slots with slotHot >= target and X true. Could choose highest slotHot. Since REAL array, we can use MAX? But need index. Use IF chain:
unloadSlot := 0;
bestHot := -1.0;
IF X10 AND (slotHot[1] >= unloadTarget OR slotHot[1] >= failSafe) AND slotTracked[1] THEN IF slotHot[1] > bestHot THEN bestHot:=slotHot[1]; unloadSlot:=1; END_IF;
... for 4.
END_IF;
But if a slot occupied but not tracked? Should not. If slotTracked false but X true (e.g., initial? no). We can still unload if X true and maybe hot=0? No. Use slotTracked.

But what if slotHot target not met but slotHot >= failsafe? same.

`unloadTarget` constant 125.0, `failSafeHot` 185.0.

Load warning: Do not load if any occupied slot has slotHot >= LOAD_HOLD_HOT (e.g., 100.0) maybe. Also if any unload_needed, priority handles. But if no unload_needed yet and hot 100, loading could delay. We can check before load:
loadAllowed := TRUE;
IF X10 AND slotTracked[1] AND slotHot[1] >= 100.0 THEN loadAllowed := FALSE;
... etc.
Also if X0 true but D1? okay.

Do we also hold sends? If any hot >= 100 and no unload_needed, sending could delay. But send only 12s; if hot 100, part reaches 125 in 25s, send finishes. Safe. But if queue of unloads? If send active when one becomes ready, delay 12. With 4, final 125+12+? If ready staggered, safe. Could hold sends if hot >= 110 to be safer. But sending is needed to free rack. If T=6 and no unload_needed, hot maybe <100 due to hold? If hot>=100, no load; but send may be needed if rack full and oven empty? If oven empty, no hot slots. If oven occupied and T=6, sending frees rack, but not urgent because invariant. Could defer sends until hot <100 or no oven. But if no unload_needed and T=6, robot could send cooled parts. If we defer, robot idles, air recovers, fine. Throughput okay. To maximize safety, only send if no occupied oven slot with hot >= 100, OR if T==6 and no sendable? Actually if T=6 and hot>=100, we might still need send eventually, but can wait 25s. Let's set: sendAllowed := NOT any_hot_above(100). But if T=6 and no oven? any_hot false, send. If oven hot 100, no send, no load, robot idle 25s. Safe. This prevents robot busy non-unload when parts near target.

However, what if a part's hot is 99 and we start send 12s; it reaches 125 during send? 26s later, send finished. Good. If hot 99 and 4 parts queue? If send starts at 99 for one, others maybe 99; after send 12, hot 111, no ready. Then unload starts. Safe. If hot 110? We disallow send if >=100, so no.

What if hot 99 and send started, but another part hot 99, both ready 26s later. Send finished, unloads. Good.

Thus non-unload jobs only when all occupied slotHot < 100 (or no tracked). This gives 25s margin before target 125, > job durations 22? Load duration maybe 16, send 12. If load starts at 99, finishes at 115, before target. If load duration 22 (if load complete 22), finishes at 121, before target 125. Good. If load duration 22 and target 125, safe. If queue? It won't start another non-unload because after load, hot 121 >=100, so no more loads. Then unload. Good. If 4 parts all hot 99 and robot does load one (if empty slot), but oven maybe full? If empty slot, oven count <4. During load 22s, existing parts hot 121. After load, hot 121, unload_needed? target 125 not yet, robot idle 4s, then unload. No queue. Good.

What if load duration is 22 and part entry at 16? X1 busy 22, after load hot 121, okay. If target 125, 4s margin. Maybe use LOAD_HOLD_HOT := 95 to be safer. Then non-unload job max 22s -> hot 117, 8s margin. Use 95. But if hot 94 and load 22 ->116. Good. If queue? no non-unload after hot>=95. Use 95.

But if a part's hot is 94 and temp not high, not near target? Hot time 94 means it has been hot 94, likely near. Holding 31s safe. Throughput minor.

Could set LOAD_HOLD_HOT := 90. Max job 22 ->112, 13s margin. Good. Use 90.

Now, what about door losses during non-unload job causing part temp to drop and hot_time not increase; our hot_time estimate may not reach target during job, but that's okay. It may delay, not overbake. If hot was 90 and load door cools, hot may stay 95; target delayed. Good.

Estimator update during robot jobs: We use D10 each scan. Door open reflected. Good.

Need track time in 0.1s. Use REAL scan time 0.1. But REAL precision okay. Alternatively use DINT tenths: slotHot10 (DINT) increments by 1 when temp>=1800? D10 in 0.1C, part temp in 0.1C DINT? Could use integer for accuracy. Let's consider using DINT tenths of degree C and tenths of second.

D10 is 0.1C. Part temp initial 250 (25.0C). Oven air = D10. ODE: dT/dt = (T_air - T_part)/tau. dt=0.1s. If T in 0.1C, update: T_part10 += (T_air10 - T_part10) * (0.1 / tau) = difference * (1 / (10*tau))? Since 0.1/tau seconds, tau seconds. For tau=150, factor 0.000666... per scan. Use REAL simpler.

Use REAL for temp/hot. DINT not needed. But outputs D20 etc DINT. Internal VAR REAL supported.

Potential issue: IEC ST REAL literals: `125.0` okay. `0.1` okay. `10.0`.

Arrays of REAL with initial values? `slotTemp : ARRAY[1..4] OF REAL := [25.0, 25.0, 25.0, 25.0];` supported? It says arrays with initial values. Use.

But device M bits: We can use M0 etc in code? Yes. But internal VARs easier. However outputs/registers keep value; VARs maybe keep value between scans? In PLC, PROGRAM VARs persistent. It says outputs and registers keep value; M bits internal keep? M<n> internal bits likely keep. VARs in program should keep value between scans? Usually yes. But to be safe, use M and D? The environment supports M/D devices; VAR blocks maybe initial only? It says devices need no declaration: M internal bits, D data registers keep value between scans. It also supports VAR blocks. Are VARs persistent? Likely. But to be safe, we can use M bits and D registers for state? D registers are outputs? D outputs? It says D<n> data registers (DINT). Outputs and registers keep value between scans. We can use D registers like D100? I/O map uses D0-D45; internal D maybe available? It says D<n> data registers. We can use high D addresses. But outputs D20-D22 are outputs; D10 etc inputs. We can use D100 etc internal. But IEC ST with VARs is simpler and likely persistent. The task explicitly supports VAR blocks, so use them.

Need ensure no scan watchdog: loops finite.

Now, let's detail state machine.

Pseudo:
PROGRAM BatchOven
VAR
  // internal state
  T_AIR : REAL;
  ovenCnt, rackCnt, wip : DINT;
  job : DINT;
  loadSlot, unloadSlot, sendPlace, rackPlace : DINT;
  bestHot : REAL;
  M_job_cmd : BOOL;
  M_job_seen_busy : BOOL;
  M_job_timeout : DINT;
  slotTracked : ARRAY[1..4] OF BOOL := [FALSE,FALSE,FALSE,FALSE];
  slotType : ARRAY[1..4] OF DINT := [0,0,0,0];
  slotTemp : ARRAY[1..4] OF REAL := [25.0,25.0,25.0,25.0];
  slotHot : ARRAY[1..4] OF REAL := [0.0,0.0,0.0,0.0];
  // constants maybe not VAR CONSTANT? Can use literals or VAR CONSTANT if supported? It says VAR blocks with types, not CONSTANT. We can just use literals.
END_VAR

  // job control
  IF M_job_cmd THEN
    Y1 := FALSE;
    M_job_timeout := M_job_timeout + 1;
    IF X1 THEN M_job_seen_busy := TRUE; END_IF;
    IF M_job_seen_busy AND NOT X1 THEN
      M_job_cmd := FALSE;
      M_job_seen_busy := FALSE;
    ELSIF NOT M_job_seen_busy AND M_job_timeout > 300 THEN
      M_job_cmd := FALSE;
      M_job_seen_busy := FALSE;
    END_IF;
  ELSE
    Y1 := FALSE;
    M_job_seen_busy := FALSE;
    M_job_timeout := 0;
  END_IF;

  robot_idle := NOT X1 AND NOT M_job_cmd;

  // count
  ovenCnt := 0; ... rackCnt := 0; wip := ovenCnt + rackCnt;

  // update estimator
  T_AIR := D10_TO_REAL(D10) / 10.0;
  FOR i := 1 TO 4 DO
    CASE i OF
      1: occ := X10;
      2: occ := X11;
      3: occ := X12;
      4: occ := X13;
    END_CASE;
    IF occ THEN
      IF NOT slotTracked[i] THEN
        slotTracked[i] := TRUE;
        slotTemp[i] := 25.0;
        slotHot[i] := 0.0;
        // if slotType[i] invalid, maybe set to 2? But we set on load. If not, use 2.
        IF slotType[i] <> 1 AND slotType[i] <> 2 AND slotType[i] <> 3 THEN
          slotType[i] := 2;
        END_IF;
      ELSE
        tau := 0.0;
        CASE slotType[i] OF
          1: tau := 150.0;
          2: tau := 250.0;
          3: tau := 400.0;
        ELSE
          tau := 250.0;
        END_CASE;
        slotTemp[i] := slotTemp[i] + (T_AIR - slotTemp[i]) * 0.1 / tau;
        IF slotTemp[i] >= 180.0 THEN
          slotHot[i] := slotHot[i] + 0.1;
        END_IF;
      END_IF;
    ELSE
      IF slotTracked[i] THEN
        // part has left; clear. Maybe keep final? clear.
        slotTracked[i] := FALSE;
        slotType[i] := 0;
        slotTemp[i] := 25.0;
        slotHot[i] := 0.0;
      END_IF;
    END_IF;
  END_FOR;

But issue: When we issue a load, we set slotType[slot] := D0 before occupancy. If slot is not tracked. Good. But if slotTracked false and occ false, slotType remains. If load job is started, then during job slotType set. If before occupancy, another scan might see occ false and not clear slotType? Our ELSE occ false only clears if slotTracked true. Since slotTracked false, it leaves slotType. Good.

But if a slot is occupied initially? no.

When we issue unload, slotTracked true. During unload, occ true until 13s, then false. At false, clear. Good.

Need set slotType on load: when schedule load, `slotType[loadSlot] := D0;` But D0 is INT? Use DINT. If D0 not 1..3, don't load.

Potential issue: If we set slotType before load and then X10 rises, slotTracked init uses slotType. Good.

But what if X10 rises before we set slotType? We set at command before Y1, so no.

Now scheduling:
  IF robot_idle THEN
    // find unload
    unloadSlot := 0; bestHot := -1.0;
    // For each slot if X and tracked and (slotHot >= 125.0 OR slotHot >= 185.0) [125 enough]
    IF X10 AND slotTracked[1] AND slotHot[1] >= 125.0 THEN ...
    ...
    IF unloadSlot > 0 THEN
      rackPlace := 0;
      IF NOT X20 THEN rackPlace := 1; ...
      IF rackPlace > 0 THEN
        job := 2; D20 := 2; D21 := unloadSlot; D22 := rackPlace;
        Y1 := TRUE; M_job_cmd := TRUE; M_job_seen_busy := FALSE; M_job_timeout := 0;
      END_IF;
      // if no rackPlace (shouldn't), do nothing
    ELSE
      // no unload needed
      // Determine if non-unload allowed: no occupied tracked slotHot >= 90.0
      hotHold := TRUE; // meaning not allowed? Let's name allowNonUnload
      allowNonUnload := TRUE;
      IF X10 AND slotTracked[1] AND slotHot[1] >= 90.0 THEN allowNonUnload := FALSE; ...
      // Also if any unload needed? Already none.
      IF allowNonUnload THEN
        // If wip == 6 and no waiting? maybe send if sendable
        // Priority: if wip == 6, need send to make room if waiting parts and empty slot? Or to reduce WIP.
        // If wip < 6 and waiting part and empty slot: load.
        // Else if any sendable and (wip == 6 OR rackCnt > 2? maybe) send.
        // Let's define:
        loadSlot := 0; IF NOT X10 ...
        // load if X0, D0 valid, D1 >0, loadSlot>0, wip < 6
        IF X0 AND D0 >=1 AND D0 <=3 AND D1 > 0 AND loadSlot > 0 AND wip < 6 THEN
           // load
           slotType[loadSlot] := D0;
           D20 := 1; D21 := loadSlot; D22 := 0;
           Y1 := TRUE; M_job_cmd := TRUE; ...
        ELSE
           // send if sendable and (wip == 6 OR rackCnt >= 3? OR no waiting/empty)
           sendPlace := 0; ... first occupied with D4x <=500;
           IF sendPlace > 0 AND (wip == 6 OR rackCnt >= 3 OR (X0 = FALSE AND loadSlot = 0)) THEN
              D20 := 3; D21 := 0; D22 := sendPlace;
              Y1 := TRUE; ...
           END_IF;
        END_IF;
      END_IF;
    END_IF;
  END_IF;

Need refine send condition. We want to send cooled parts to reduce rack/WIP, especially when T==6. But if T<6 and waiting part, load first. If T<6 and no waiting or no empty, send maybe. If rackCnt high (>=4) and no unload, send to free. Use:
sendNeeded := (wip == 6) OR (rackCnt >= 4) OR (NOT X0) OR (loadSlot = 0) ? But if X0 true, empty slot, wip<6, we load, not send. If X0 false, send any cooled to get outfeed. If loadSlot=0 (oven full) and wip<6, send to reduce rack? Could, but not necessary. But sending when oven full and rackCnt=2 (wip=6? no oven4 rack2 wip6) yes. If rackCnt=1 wip5, sending frees but no empty slot; robot idle maybe. Could send to complete parts, good. But if oven has parts hot<90, sending 12s okay. It may reduce WIP, no harm. So simply if no load, send any sendable. That will send as soon as cooled, even if rack low. Throughput okay. But could sending delay future load? If X0 true and empty slot, we load instead. If X0 false, no load. If rack has cooled, send. Good.

But consider: X0 true, wip=6, no empty slot? If wip=6 and oven maybe 4 rack2, no empty slot? loadSlot=0. load condition fails because loadSlot=0. Then send if sendable. If no sendable, idle. Good. If wip=6, oven 3 rack3, empty slot exists, but load condition wip<6 false. Send if sendable. Good.

What if X0 true, wip=5, oven4 rack1, loadSlot=0. load fails, send if sendable (rack1 maybe cooled). Good.

What if X0 true, wip=5, oven3 rack2, loadSlot>0. load condition true, we load to wip6. There may be sendable rack2; sending first might reduce rack, but load needed to utilize oven. Invariant okay. Load.

What if X0 true, wip=5, oven3 rack2, and one rack sendable. Load to wip6. During bake, rack sendable can be sent. Good.

Now, safety of load with D1: D1 parts still to load including waiting. If D1=0 but X0 true? Inconsistent; require D1>0
