We need answer with complete IEC 61131-3 ST program in one code block. Need solve PLC task. Need think deeply. Need produce robust program.

We have plant details. Need design state machine for cell: furnace, door, loader, arm, tank, exit. Inputs/outputs as described. No user functions/FBs except TON TOF TP R_TRIG F_TRIG CTU CTD CTUD SR RS. We can use VAR with initial values. Need one file, executed scan 10ms. Need handle 5 conditions with variable timings, strict time. Need process rules and safety.

Need infer sequence and optimize: furnace busy while tank recovers. We need manage one transfer arm shared. Baskets loaded by loader into furnace when door fully open, arm not empty at furnace. Loading takes 5s; X3 = basket in furnace. Recipe for current loaded basket D0-D4 at presentation; after load D0-D4 show next basket, D5 counts baskets not yet loaded including presented. Need keep values of basket you loaded. We need store current basket recipe in DINT/INT variables? We have no declaration? Devices are global, but VAR can declare internal variables. We can use INT variables for recipes? D0-D4 are inputs INT. We can store in local INT vars or maybe use M/D? D registers accessible? In ST, X0 etc maybe symbols. We can declare VAR x: INT; END_VAR? But devices no declaration. Are user variables allowed? It says Devices need no declaration; Supported VAR blocks with types. I think we can declare internal variables. However in this environment maybe all X/Y/M/D global and can be referenced. We can also use internal BOOL/INT. Need ensure no unsupported features. Keep simple.

Need implement state machine with timers. Need no plant sim; must be right. Need be robust to variable timings and sensor noise.

Important: The furnace controller heats toward setpoint D30 with full power up to 0.6-1.5 C/s; cannot cool actively (heater off, slow loss). Door open loses heat ~1.7 C/s at 530 C. Loading cold basket drops 60-120 C. Need maintain furnace air never exceed recipe temp by >10C while basket inside. If setpoint equals recipe temp, can it exceed by >10? It heats toward setpoint; likely not overshoot? But with door open heat loss, loading cold, then reheat; may not exceed. But maybe if setpoint recipe, full power could overshoot? Statement heats toward set-point with full power, up to rate; probably no overshoot beyond setpoint? It may approach asymptotically? Need maybe lower setpoint when no basket? But setpoint max 600; recipe up to 535. At start furnace at recipe with door closed. Setpoint recipe. While basket inside, never exceed recipe+10. If setpoint recipe, okay. However if door open while basket inside? We need open door to unload after soak/hold. Door open loses heat, no overshoot. Loading cold basket drop. So setpoint recipe likely fine.

Need timing: Soak counts only while door fully closed and furnace air within 6C of recipe. Time outside band does not count (not reset). That implies soak timer should accumulate elapsed time when conditions true. We need track per basket soak_remaining, max_hold countdown starts once soak complete; must start door open within max hold. Quench delay: from door starts opening for soaked basket until fully immersed <= D2. Since arm may not be ready? Condition says max quench delay always enough for arm and door if arm and tank ready before door opens. So we should have arm at tank ready? Actually arm starts at tank. After quench, arm at exit? Sequence: arm at tank start, but to load first basket door open, loader pushes; arm can be at tank. After loading, arm can move to furnace? Let's plan optimal sequence.

Cell layout: Furnace station 0, tank 1, exit 2. Arm moves between neighbours 4-8s. At furnace with door open and basket inside, switching Y7 on pulls out (3s); X7 holding raised. At tank, Y8 on lowers basket (2-4s; X8 fully immersed), Y8 off raises it (?? raising time? probably 2-4s too? It says Y8 on lowers, Y8 off raises it. Maybe raising also time? We need assume raising takes similar? The safety says never move arm while picking, lowering, raising or setting down. Need wait X7? For raising, X8 will become false? We need detect raising complete? There is no explicit raised at tank except X7? X7 = holding a basket, raised. At tank, after lowering, X7 maybe remains holding raised? Actually X7 = holding a basket, raised. While lowered, is it raised? no. At tank, X8 = fully immersed. When Y8 off raises it; when raised, X7 maybe true? It says at furnace with door open and basket inside, switching Y7 on pulls basket out (3s); X7=holding a basket, raised. At tank, Y8 on lowers basket (2-4s; X8=fully immersed), Y8 off raises it. At exit, switching Y7 off sets basket down (1.5s) if exit free. So X7 indicates holding raised anywhere. At tank when lowered, X7 likely false? It may be holding but not raised. When raised at tank, X7 true. We can use X7 to know pick/raise complete and holding raised. For lowering complete use X8. For raising complete use X7 (at tank, X7 true and X8 false maybe). Need be careful.

Exit: at exit, switching Y7 off sets basket down (1.5s) if exit free. X9 occupied after set? During set down maybe X9? likely after complete. Need wait until X9 true and X7 false? Actually X7 off at exit starts set down; X7 false immediately? The arm may be holding until set complete. X7 = holding basket, raised; after set down, false. Need wait for X9 true and maybe X7 false to know placed. But X9 may be true only after set complete. Could wait for X9 and maybe a timer 2s after Y7 off? Better use X9 and not X7. But if downstream takes after 20-60s, X9 stays. For next set, must ensure X9 false before Y7 off? Safety: release only onto free exit. So before setting at exit, require X9 false. During set, if exit free initially, okay. Then wait until X9 true (and maybe X7 false) to know placed.

Loader: Y3 pushes presented basket into furnace when furnace empty; door fully open; arm must not stand empty-handed at furnace. Loading takes 5s; X3 = basket in furnace. D5 counts baskets not yet loaded including presented one. D0-D4 then show next basket, so keep values of basket loaded. We need track number loaded? D5 decreases after load? It is input; D5 includes presented one. When load command active? It may decrement after loading complete? It says D5 counts baskets not yet loaded, including presented one. D0-D4 then show next basket, so keep values of basket loaded. Likely when Y3 push complete, X3 true and D5 decremented, D0-D4 update. We need store current basket recipe before D0 updates. We can sample when X3 goes false->true? Or when load starts? Since D0-D4 for presented basket while X3 false? At start D0-D4 presented basket and D5 >=1. When Y3 active for 5s, after complete X3 true and D0-D4 next. To keep values, we should store when we decide to load (before X3 true) maybe D0-D4 still current. Or store on load start when Y3 set. But D5 maybe still includes current until complete. Need know last basket count. We can store current recipe in variables on load start. Also need know total? D5 at load start includes current; after load, D5 decreases. Completion: every basket quenched and taken downstream from exit. We know when last basket has been loaded and exit clears after last quench? Need track. Could use D5 input and X9. Completion when all baskets quenched and taken downstream: i.e. after last basket set at exit and X9 false (downstream took). We need detect all baskets processed. Since D5 updates to next after load, if D5=0 after last load? At start D5 = N. Load first: after complete D5=N-1. Last load: before load D5=1, after D5=0. We need know when last basket loaded. Store remaining loaded? We can have variable baskets_loaded or remaining_after_load. Simpler: Use D5 and a flag. At load start, if D5=1, set last_basket_loaded flag (or current_is_last). But D5 may be INT input. Need after load complete. Could store current_is_last := D5=1 before D5 updates. Or after complete if D5=0? But D0-D4 update. We can set flag when D5=1 and load starts. Then completion when last_basket_processed and X9 false after exit. Need also ensure last basket placed. Could use placed count. Maybe maintain INT basket_counter (baskets loaded? or processed). At load complete increment loaded_count. When D5 reaches 0 and last loaded? But D5 is input maybe can be zero. Could set last_loaded := D5=0 after load complete? But D5 can be zero before completion (after all loaded) while baskets still processing. That's okay. Completion: all baskets loaded (D5=0) and no basket in furnace/door/arm/tank and last exit cleared. More robust: process_count = number of baskets set at exit (increment when X9 true after set). Completion when process_count >= N? Need N initial. At start D5 = total including presented. Store total_baskets := D5 first scan. But D5 may change? D5 is baskets not yet loaded including presented; initially total. Store total at first scan. Then completion when processed_count = total_baskets and X9 false? If processed_count increments when basket set at exit (X9 true). But downstream takes after; completion says taken downstream from exit, so need X9 false after processed_count=total. If we increment when X9 true, completion when processed_count=total AND NOT X9. Good.

Need manage state machine. Need optimize time: tank needs cool after each quench; chiller pulls down 0.02-0.08 C/s, water heating 8-25 C per basket. At full immersion water <=40C. It starts 27C. After first quench maybe up to 52C. To cool from e.g. 52 to 40 at max 0.08 C/s =150s, at min 0.02=600s. This is slow. However circulation running (X11 4s after Y10) and chiller on while Y10 on. Need tank ready before next immersion: water <=40, level OK, circulation running. So between quenches, Y10 should be on to cool, circulation running. At start circulation off at 27C. Before first quench, need Y10 on at least 4s to get X11. We can turn Y10 on early (first scan) while loading/soak to have circulation ready. At start tank full 27C, level OK. Turning Y10 on cools? water at 27 lower limit 27. X11 after 4s. Good.

Time limit tight: keep furnace busy while tank recovers. So we need not wait for tank to be <=40 before starting next soak? We can load next basket into furnace while tank cooling. Sequence after quench: arm at exit sets down, then moves to furnace? But door? Let's think.

Furnace cycle for basket i:
- Furnace empty, at recipe (or reheating). Need load next basket: door open, loader pushes (5s). Arm not at furnace empty. So arm should be at tank or exit? If at tank, fine. If at exit, maybe not. Door open causes heat loss. After load complete X3 true, door can close? Soak only counts when door closed and temp in band. Need close door. But arm? For unload, door must open while basket inside and arm at furnace to pull. So after soak complete and within hold, open door, arm at furnace, pick. Then door close? Quench delay from door starts opening until fully immersed. Door open must persist while arm pulls? At furnace with door open and basket inside, switching Y7 on pulls out (3s). After pick, basket out, X3 false. Door can close? But quench delay includes door open to immersion. It can close after pick to save heat, but door travel 3-6s. However arm moving to tank 4-8s, lowering 2-4s. Quench delay D2 15-25s. If door closed after pick, no problem for quench delay? The condition: from moment door starts to open for a soaked basket until fully immersed <= D2. Door start open is start; doesn't require door open until immersion. So can close door after basket out to reduce heat loss for next load. But safety: never close door onto arm while pulling. After pick complete (X7 true raised) and X3 false, arm holding raised. Door can close while arm at furnace holding? It says never close door onto arm while it is pulling a basket out. Standing there holding a basket it has just pulled out is fine (for loader interlock). Closing door onto arm holding raised? The door closing might hit arm? It says never close door onto arm while it is pulling a basket out. Maybe after pick complete, arm can be at furnace with basket raised; closing door might be safe? It could be in doorway? The loader interlock mentions arm standing empty-handed at furnace (would be in doorway); standing there holding a basket just pulled out is fine. That suggests arm position at furnace occupies doorway only when empty; holding basket may be inside? Hmm. Door can close while arm holding? It doesn't explicitly forbid, but "never close the door onto the arm while it is pulling a basket out" only pulling. But if arm is at furnace holding raised, door closed might be okay? However to load next basket, door must open and arm not empty at furnace. If we close door while arm holding at furnace, then later need open door for next load? But arm needs move away before loader push. It can move to tank or exit after pick. But if door closed while arm at furnace, can arm travel? It can travel with basket? The arm runs along stations; can it carry basket while door closed? It says arm must not travel while picking, lowering, raised-partway or placing. It can travel while holding raised? X7 = holding basket, raised. At furnace after pick, X7 true. It can travel to tank. Door maybe open or closed? If door closed while arm with basket inside? The basket is in arm, maybe in furnace doorway? The door closing onto arm? Need avoid. Probably door should remain open until arm leaves furnace with basket, or at least until not in doorway. But quench delay tight. Door open heat loss ~1.7C/s. D2 15-25s. If door open during arm travel to tank (4-8) + lower (2-4) = 6-12s, plus pick 3s = 9-15s, okay. Door start to immersion <=15-25. If door closed after arm leaves, can recover. But can arm travel with basket while door open? Yes likely. It is holding raised, not picking/lowering/etc.

Optimal sequence: Keep door open only from soak complete to arm picks basket out (maybe until arm leaves furnace). But quench delay from door start to immersion. We can start door open when soak complete (or slightly before? Hold requires once soak complete, door must start to open within max hold. Can start earlier? If door starts open before soak complete, soak won't count while door open, and hold not started? "Hold: once its soak is complete, the door must start to open for that basket within the basket's maximum hold time." It doesn't forbid starting door open before soak complete, but if door open before soak complete, soak time not counting, so could delay soak completion. But hold starts at soak complete; if door already open, is that "start to open" earlier? The moment door starts to open is before soak complete; does it satisfy? It says from the moment the door starts to open for a soaked basket until fully immersed. "for a soaked basket" likely the door start after soak complete. Also safety/process: door must start to open for that basket within max hold after soak. If door open earlier, not for a soaked basket? Better start Y1 on only after soak complete. So wait until soak_remaining <=0, then start door open.

Door open causes temp drop, but no soak counting anyway. Need pick within D2. Arm should be at furnace before door opens? To minimize quench delay. Condition says D2 always enough if arm and tank ready before door opens. Tank ready means water <=40, level OK, circulation running? If tank not ready, don't open door. But we can have arm at furnace while tank cooling? Arm at furnace empty would block loader? Loader not active if no presented? But could block? It says loader must not push into arm standing empty at furnace. If no loader command, okay. But arm empty at furnace while door? If door closed, arm at furnace empty maybe in doorway but door closed? Could be impossible? Maybe arm can stand at furnace with door closed? The arm is outside/doorway? It says at the furnace with door fully open and basket inside, switching Y7 on pulls out. It can be at furnace when door closed? Probably yes? But empty-handed at furnace would be in doorway, so door cannot close? Safety rule: never let loader push into a door that is not fully open or into the arm standing empty at the furnace. It doesn't say door cannot close onto empty arm. But physically maybe arm at furnace with door closed is okay? Hmm.

Need infer interlocks: Door Y1 on opens, off closes; X1 closed X2 open. Loader Y3 pushes into furnace when furnace empty; door must be fully open, and arm must not stand empty-handed at the furnace (it would be in the doorway; standing there holding a basket it has just pulled out is fine). So loader push requires X2 and NOT (X4 AND NOT X7). It doesn't require door not moving? fully open. It can push while arm holding at furnace okay. But if arm empty at furnace, cannot load.

Arm movement: Y4/Y5/Y6 exactly one at a time, 4-8s between neighboring stations. It can command to a station; while moving, X4/X5/X6? Probably only one station true when standing; during movement none? We need detect arrival with X station and no travel command? Or timer? Since travel time variable, use R_TRIG on X destination. Need ensure not command movement while picking/lowering/raising/placing. We can use state machine.

Quench tank: Y10 circulation/chiller. Need on before immersion; X11 after 4s. Water temp D12 (0.1 C). Need at full immersion water <=40C (D12 <= 4000? Since 0.1 C, 40C=4000). Wait D12 INT 0.1C. 40C=4000. Level X10 OK. Refill while Y10 on about 0.2%/s; X10 likely already true? Each quench drags out few percent; refills itself while Y10 on; maybe X10 may become false if too low? It says X10 = water level OK (each quench drags out a few percent; tank refills itself while Y10 is on, about 0.2 %/s). Maybe if quench many, level drops below OK? We need ensure X10 true at immersion. We can keep Y10 on always to refill/cool. At start full. Level likely remains OK. But if multiple quenches, few percent each, refill 0.2%/s; with soak 150-420s, enough. So Y10 on always safe. But Y10 on causes X11 after 4s; circulation running. It may chill water below 27 no. Good.

Need water temp at immersion <=40. We need wait for D12 <=4000 (or maybe <=40C) before allowing immersion. But D12 sensor noise? Not specified for water. Use maybe 39.5C margin? But process says at moment of full immersion water at 40C or less. If D12 is 0.1C exact? Use D12 <= 4000. To be safe use <=3950? But could delay unnecessarily; but water cooling slow, maybe need margin? If sensor no noise? Use <=4000 exactly. But if plant reads slightly above due noise? It says water temperature in D12 (0.1 C). No noise mentioned. Use <= 4000. Could add hysteresis? If D12 just above 40, wait. If at 4000 okay. We can use D12 <= 4000. But due conversion maybe int. Okay.

Need water level OK at full immersion. Keep Y10 on, wait X10 true.

Need circulation running at full immersion and during immersion. Keep Y10 on; X11 true. But if Y10 on always, X11 true after 4s. During immersion, circulation running. Good.

Need immersion time D4: after full immersion X8 true, keep Y8 on (lowered) and circulation running for D4 before raise. Soak? No. Need timer TON from X8 to D4. Then Y8 off, wait raised (X7 true? and X8 false) before moving to exit. Need not move while lowering/raising.

After raising at tank, arm holds basket raised (X7 true). Move to exit (Y6) 4-8s. At exit, if X9 false, Y7 off to set down (1.5s). Wait X9 true (and maybe X7 false). Then downstream takes after 20-60s; we can move arm away from exit to furnace or tank? Need next sequence.

Furnace needs load next basket. Loader requires door fully open and arm not empty at furnace. If arm moves to furnace empty while door closed? For loading, door must open. We can have arm at tank/exit while door open and loader loads. So after setting down at exit, arm can move to tank (maybe to be ready for next quench? But next quench requires tank ready; arm should be at furnace for unload, not tank. Actually after pick from furnace, arm goes to tank. For next load, arm can be at tank (not at furnace). So after exit, move arm to tank. Then door open for load? Door open from furnace to tank travel? Sequence for load: door fully open, loader pushes into empty furnace, arm not at furnace. Arm can be at tank. Good. After load complete, door close. Arm at tank. So at start after first load, arm at tank.

Need unload sequence: After soak complete, need arm at furnace to pick. If arm at tank, must move to furnace (4-8s) before door open? D2 enough if arm and tank ready before door opens. Tank ready maybe water <=40. But if tank not ready, we could still move arm to furnace and wait door? But if door not open, arm at furnace empty. Is that allowed? It may be in doorway; door closed? If door closed and arm empty at furnace, maybe not possible? The loader interlock says empty at furnace in doorway; perhaps door cannot be closed while arm empty at furnace? Actually if arm is in doorway, door closing would hit it; safety rule only says never close door onto arm while pulling; but maybe plant prevents? To be safe, don't stand empty at furnace with door closed? But if door closed, X1 true; arm at furnace X4 true empty. Is that allowed? The spec: "the arm must not stand empty-handed at the furnace (it would be in the doorway; standing there holding a basket it has just pulled out is fine)." This is under Loader: presents ... Y3 pushes ... door must be fully open, and arm must not stand empty-handed at the furnace (it would be in the doorway...). This suggests arm at furnace empty physically in doorway, so if door is closed it would be crushed. So likely arm cannot be at furnace when door is closed, at least not empty. If holding just pulled out, it's fine (maybe inside). Therefore before moving arm empty to furnace, door should be open? But door open causes heat loss; also loader could push? If no basket? Hmm.

Maybe arm can be at furnace when door closed if it retracts? But text says standing empty-handed at furnace would be in doorway. So door cannot close onto it. Safety only mentions closing onto arm while pulling, not empty? But "it would be in the doorway" implies door closed impossible. To be safe, ensure door is fully open before moving arm to furnace empty, and before closing door ensure arm not at furnace empty. But that adds door open heat loss while moving arm (4-8s). D2 is from door start to immersion; if we open door to move arm, then pick, then travel to tank, D2 might be too long: door start to arm arrival 4-8 + pick 3 + travel 4-8 + lower 2-4 = 13-23s, within D2 15-25? If worst 8+3+8+4=23 <=25, okay. But if door start includes arm travel, D2 enough? "always enough for the arm and door if the arm and the tank are ready before the door opens" means D2 enough if arm at furnace? Actually if arm and tank ready before door opens: arm at furnace and tank ready, door open 3-6 + pick 3 + move to tank 4-8 + lower 2-4 = 12-21, within 15-25. If arm not at furnace, need door open to move arm? Could exceed. So better have arm ready at furnace before door opens, but how to have arm at furnace with door closed? Maybe door can be open just before soak complete to move arm? But soak counts only door closed; if door opens before soak complete, soak stops. Could open door a bit before soak complete? Soak not counting while open, so it would reduce effective soak; but if we account soak timer only when closed, we can open early only if soak already complete. If soak complete, hold timer starts; door must start opening within hold. We can start door open at soak complete, but arm not at furnace. If arm at tank, travel 4-8 while door open, then pick. D2 may still be enough? Door open 3-6 before X2? "door starts to open" Y1 on; full travel 3-6s. Quench delay from moment door starts to open, not when fully open. If arm at tank: door travel 3-6 + arm travel 4-8 + pick 3 + arm travel to tank 4-8 + lower 2-4 = 16-29s worst >25. But D2 min 15, so not enough. Condition says D2 always enough if arm and tank ready before door opens. So we must have arm at furnace before door starts opening. Thus need arm at furnace while door closed? Or open door before soak complete to position arm? Let's examine.

Could arm be at furnace with door closed? If yes, then at soak complete, start door open, pick, etc. D2: door travel 3-6 + pick 3 + move 4-8 + lower 2-4 = 12-21, within 15-25 (worst 6+3+8+4=21). Good. So likely arm can stand at furnace with door closed. The loader interlock only says it would be in doorway when door open; but maybe if door closed it's okay? Wait if it is in doorway, door closed would hit. But maybe "at the furnace" station is outside doorway? Let's parse: "Loader: ... Y3 pushes the presented basket into the furnace when the furnace is empty; the door must be fully open, and the arm must not stand empty-handed at the furnace (it would be in the doorway; standing there holding a basket it has just pulled out is fine)." If arm at furnace empty-handed, it is in the doorway, so loader can't push. It doesn't explicitly say door cannot close; maybe the arm station is in the doorway when door open, but when door closed maybe arm can be at furnace outside? Contradiction. It might be that arm position at furnace is just outside door; when empty it blocks doorway, when holding a basket it is inside? Hmm.

Maybe the transfer arm has positions along furnace/tank/exit; at furnace it is in front of door. If door closed, arm can still be at furnace? It would be outside furnace, not in doorway? But "in the doorway" likely when door open. The safety rule only forbids closing door onto arm while pulling, not standing. So likely okay.

Thus plan: after load/soak, arm should be at furnace (maybe empty) waiting. But if arm at furnace empty, loader cannot load next basket. However next load occurs after current basket removed and furnace empty. At that time arm can be at tank or exit, not furnace. So we can move arm away before opening door for load. Sequence:
- Initial: furnace at recipe, door closed, arm at tank. But for first soak, arm should be at furnace at end. We can move arm from tank to furnace after load complete while door closed? It may be empty at furnace with door closed; okay. Then wait soak. At soak complete, open door, pick, etc. Good.
- After quench and exit, move arm to tank. For next load, door open while arm at tank. After load complete, close door, move arm to furnace (empty) for next soak. Is moving arm empty to furnace while door closed okay? likely yes. If not, we could open door to move arm then close, but that would add heat loss and maybe before soak. But likely okay.

Need ensure loader not active while arm empty at furnace. Loader push only when we command. So okay.

Need manage door state: Y1 on opens; off closes. Need know door moving? We can use timers and X1/X2. For soak counting, require X1 (fully closed) and temp in band. Door start open for soaked basket: set Y1 := TRUE. Quench delay timer starts then. Door fully open X2 needed for loader/pick? Pick at furnace requires door fully open and basket inside. So after Y1 on, wait X2 before Y7 pick. For loading, wait X2 before Y3.

Door closing: set Y1 := FALSE; wait X1. Need ensure not closing onto arm while pulling: only close after pick complete and arm no longer at furnace? Or at least after X3 false and X7 true? But if arm at furnace holding, door closing might be okay? To be safe, close door only when arm not at furnace (X4 false) or holding? The safety says never close onto arm while pulling. Standing holding just pulled out fine for loader, but closing? It might be in doorway. I'd close only after arm has left furnace (X4 false) to be safe. But quench delay: if door remains open until arm leaves furnace after pick (during travel to tank), that's okay within D2 maybe worst door travel 6 + pick 3 + travel 8 =17 before door close, then lower 4 =21. Good. So close door when arm at tank? But arm travels 4-8; if we wait until X5 true before closing, door open 6+3+8=17s, still okay. But if D2 min 15, 17 >15 possible. Wait D2 range 15-25, condition says enough if arm and tank ready before door opens. If door close delay not part of quench delay? Quench delay until immersion, not door close. If door open longer but immersion within D2. If arm at furnace at door start: door travel 6 + pick 3 + travel 8 + lower 4 =21 max. If D2 min 15, this exceeds. But condition says D2 always enough for the arm and door if arm and tank ready before door opens. That suggests worst-case times chosen such that 6+3+8+4? That's 21, but D2 min 15 not enough. Maybe timings not all worst simultaneously? It says parameters vary inside ranges, D2 15 to 25, always enough for arm and door if arm and tank ready before door opens. That implies for each condition, D2 >= actual door + pick + arm + lower. They may set D2 accordingly. We can't assume 21; but if D2=15 and actual max 21, condition would violate their guarantee. So actual worst combination under D2=15 will be less. But our program may add extra delays. Need minimize from door start to immersion: start door Y1 on, wait X2, pick, move to tank, wait X5, lower, wait X8. No unnecessary waits. Door close can happen after X5 maybe but doesn't affect immersion. However if we wait for tank ready before door start, fine. If tank not ready, don't start. If we keep door open until arm at tank to close, no extra before immersion except maybe if we wait X5 before lowering? But must be at tank to lower. Need wait X5 anyway. If we command Y5 immediately after pick complete, okay. Could lower before X5? No. So minimal.

Need pick: At furnace with door fully open and basket inside, switching Y7 on pulls out (3s). Y7 is grip. Initially Y7 off. Need set Y7 true when X4 and X2 and X3 and maybe not X7. Wait X7 true (holding raised). During pick, cannot move arm or close door. After X7 true, X3 false? Pick complete. Then can move to tank (Y5) while holding. Y7 stays true during transport? Yes grip on to hold basket. At tank, Y8 on lowers basket. Does Y7 stay on? It says grip on at furnace=pick, off at exit=set down. At tank, lowering uses Y8; grip probably remains on? X7 = holding a basket, raised. When lowered, X7 maybe false but grip may remain on? To set down at exit, switching Y7 off. So keep Y7 true from pick until exit set. At tank, Y8 true lowers; X8 true full immersed. Wait D4. Then Y8 false raises; wait X7 true (raised) and X8 false? Then move to exit with Y7 true. At exit, Y7 off set down; wait X9 true and X7 false. Good.

Potential issue: At tank, after lowering, X7 false. When raising, X7 becomes true when raised. But X7 also true at furnace after pick and during transport. At tank raised, X7 true. So we can use X7 for pick complete and raise complete. Need distinguish.

State machine detailed:

We need variables:
- first_scan? Could use M? But VAR can initialize? In IEC 61131-3 VAR ... END_VAR can have initial values? It says VAR blocks with types (with initial values). We can initialize. But program executed once per scan; variables retain. Need first scan flag. Could initialize first_scan := TRUE; but VAR initialization in ST? Typically VAR first_run: BOOL := TRUE; END_VAR. Supported? It says with initial values. Good.
- total_baskets INT := 0; current_recipe_temp INT; current_soak_s INT; current_max_hold_s INT; current_max_quench_delay_s INT; current_immersion_s INT; processed_count INT; loaded_count INT; etc.
- Timers: fb_door_open TON; fb_door_close TON; fb_load TON; fb_pick TON; fb_lower TON; fb_raise TON; fb_place TON; fb_soak TON? Soak time counts only when conditions true, but TON resumes when input off? Standard IEC TON: when IN true, PT starts; when IN false, resets to 0. We need accumulate time outside band does not count (it is not reset). "time outside the band does not count (it is not reset)." This is ambiguous: soak time counts only while conditions; time outside band does not count, but is not reset. So we need a timer that accumulates elapsed soak time and can pause? TON resets when IN false, not suitable. We can implement using scan time: soak_elapsed_ms += 10ms when door closed and temp in band, until soak_required. Since scan 10ms. Use DINT ms. But need time conversion. We can use INT/ DINT. Each scan add 10 (ms) when conditions true. But scan time plant time 10ms. Good. Soak required seconds from D1 (INT seconds). Convert to ms: D1*1000. Use DINT. This avoids TON reset. Similarly hold countdown: once soak complete, door must start open within max hold. Hold time likely counts all time after soak complete? It says longer at temperature spoils; once soak complete, door must start to open within max hold. Does time outside temp band count? Probably hold time is real time from soak complete, regardless temp? It says maximum hold after soak. Likely real time. We can use TON from soak_complete to Y1 start. But if door open? Start immediately. Could use DINT hold_elapsed_ms each scan after soak_complete until door_start. It doesn't say time outside band excluded; it's hold at temperature. But if furnace temp drops after door open, still must start within. Use real time. So TON or ms accumulation. Simpler: after soak_complete, if not door_started, hold_ms += 10 each scan; if hold_ms >= max_hold_s*1000 and conditions ready? But must start door within hold even if tank not ready? Safety/process: must start door open within max hold. But quench water must be ready at immersion. If tank not ready by hold, what then? Conditions likely ensure tank ready? Time limit tight but should keep tank ready. If not, we must still start door to satisfy hold, but immersion may breach water temp. Better ensure tank ready before soak complete. If not, maybe start door and hope? We can use hold timer to force door start when tank ready? But if tank not ready at hold limit, failing either. We can choose start door at hold limit even if tank not ready? But safety? Quench water rule fails if water >40. But maybe conditions avoid. To be safe, if hold about to expire and tank not ready, still start door? It might cause overtemp? Door open cools. But immersion water >40 fail. No good. But likely tank ready if we manage.
- Quench delay: from door starts opening for soaked basket until fully immersed <= D2. We need measure ms from door_start to X8 true. Use DINT quench_delay_ms. Start when Y1 set true for unload (door_started). Stop when X8 true. Check <= D2*1000. But program can't fail itself; just ensure. We can use timer to make decisions? Not necessary but maybe can abort? No. We need ensure by design. Could use for logging only. But no logs. We can use to maybe raise? Not needed.
- Soak temp band: furnace air within 6C of recipe temp. D10 in 0.1C. recipe temp in C. Need band: |D10 - recipe_temp*10| <= 60 (0.1C units). D10 maybe negative? no. Use ABS(D10 - current_recipe_temp*10) <= 60. D10 INT, recipe*10 maybe INT; recipe up to 535 => 5350 fits. Use DINT for safety.
- Overheat: furnace air must never exceed recipe temp by more than 10C while basket inside. D10 <= recipe*10 +100. We can't control if violated except setpoint. Setpoint D30. Could reduce setpoint when basket inside? If setpoint = recipe, furnace shouldn't exceed by >10. But maybe after door closed from open, it heats toward setpoint; no overshoot. If setpoint > recipe could overheat. So set D30 = current recipe temp, or maybe 0 when empty? Safety max 600. At first scan write setpoint. We need D30 output INT. We can set D30 := current_recipe_temp while X3 true or maybe always. When no basket, maybe 0? But to keep furnace at temp for next load, we need setpoint recipe even empty. At start D30 reads 0; write set-point first scan. If we set D30 recipe always after knowing recipe, furnace stays warm. Safety setpoint <=600; recipe <=535. Good. If no current recipe? Use D0 initially. Store. Could set D30 := current_recipe_temp. If furnace empty between baskets, keep at recipe to minimize heat loss/reheat. But if door open loading, heat loss. Fine.
- Could set D30 lower when door open? Not needed; cannot cool actively. If setpoint recipe, it will try heat. Overheat? no.
- What about recipe temperature may be 495-535. D30 max 600 okay.

Need sequence states:
Could implement state machine with INT state and local variables.
States:
0 INIT
1 WAIT_LOAD_READY (door open, loader load)
2 DOOR_CLOSE_AFTER_LOAD
3 ARM_TO_FURNACE_AFTER_LOAD (wait X4)
4 SOAK_WAIT (door closed, accumulate soak, arm at furnace? maybe)
5 UNLOAD_DOOR_OPEN (start door open, wait X2)
6 PICK (Y7 on, wait X7)
7 ARM_TO_TANK (Y5, wait X5)
8 LOWER_QUENCH (Y8 on, wait X8, then immersion timer)
9 IMMERSE (Y8 on, wait D4)
10 RAISE (Y8 off, wait X7)
11 ARM_TO_EXIT (Y6, wait X6)
12 PLACE (Y7 off, wait X9)
13 ARM_TO_TANK_AFTER_EXIT (Y5? from exit to tank neighbouring? exit station 2, tank 1, yes 4-8. Wait X5)
14 END? Wait downstream and completion.

But need interlocks and readiness.

Detailed transitions:

INIT:
- If first_scan: total_baskets := D5; store current recipe from D0-D4? But current basket not loaded yet. We can store presented recipe as current_recipe when load starts. Also set D30 := D0. Y10 := TRUE (start circulation). Y1/Y3/Y4/Y5/Y6/Y7/Y8 := FALSE. state := LOAD_SETUP maybe.
- Ensure door closed? At start door closed. Arm at tank. Tank circulation off. We can start Y10.
- Need wait for tank circulation? For first quench, but not for loading. Could start loading immediately if furnace empty and door? Door closed. Need open door for load. But also furnace at recipe, door closed. We can open door. Loader presented X0 true, D5>0. Need arm not empty at furnace (arm at tank). Good.
- Before loading, maybe ensure furnace at recipe? It says at start furnace at that temperature with door closed. Good.
- State 1: OPEN_DOOR_FOR_LOAD: Y1 := TRUE; wait X2. But if we open door, soak not relevant (no basket). Door travel 3-6s. Then LOAD: Y3 := TRUE when X2, X0, D5>0, NOT (X4 AND NOT X7), NOT X3. Loading takes 5s. Need keep current recipe before D0 updates. We can store current_recipe at moment Y3 set true (or when load starts). But D0-D4 are presented basket. If we store only once per load. Use load_recipe_stored flag. At state LOAD, before Y3 true? We can store when Y3 goes false->true. But D0 still current until complete. Could store at start of LOAD state before Y3? Yes: current_recipe_temp := D0; current_soak_s := D1; etc. But if we enter LOAD multiple scans, D0 still current until X3 true. Store once with flag.
- Loading complete: X3 true. Need Y3 false. D0-D4 update to next; D5 decreases. Store current recipe already. Then close door: state CLOSE_DOOR_AFTER_LOAD: Y1 := FALSE; wait X1. But wait: If arm at tank, okay. If X3 true and door closing, safe.
- After door closed, move arm to furnace: state ARM_TO_FURNACE: Y5? no, Y4 true; wait X4. But if arm at tank, Y4 to furnace. Need exactly one Y4/Y5/Y6 at a time. We can set Y4 true while moving; when X4 true, maybe keep Y4? It says Y4/Y5/Y6 send it to station (exactly one at a time). Does it need command de-asserted when arrived? It might continue? Usually output command to move; if stays true, may keep at station. But exactly one at a time. We can set destination command true during move, and maybe false after arrival to avoid confusion. The plant likely interprets Y4 true as command to furnace; if already at furnace, no movement. But "exactly one at a time" maybe means only one of Y4,Y5,Y6 can be TRUE when commanding movement; not necessarily always. We can set one TRUE while not at destination, then all FALSE at station. Need ensure not travel while picking etc. We'll manage.
- During ARM_TO_FURNACE, Y7 should be FALSE (empty). Y8 FALSE. Door closed. If X4 true, state SOAK.

SOAK_WAIT:
- Door must be closed X1. Arm at furnace? X4 true. X3 true. Y7 false? If X7? no basket. Keep Y7 false. Y8 false.
- Soak accumulation: if X1 AND ABS(D10 - recipe*10) <= 60 then soak_ms += 10. But what if door not closed due glitch? We can wait until X1. Soak not count.
- Once soak_ms >= current_soak_s*1000: soak_complete true. Need start door open within hold. But also need tank ready: X10, X11, D12 <=4000. Also arm at furnace. Door closed. We can start door open when soak_complete AND tank_ready AND maybe no other basket? For current basket, tank ready. If not ready, hold timer accumulates; if reaches hold limit, we must start door anyway? We'll start when soak_complete AND (tank_ready OR hold_ms >= current_max_hold_s*1000). But if not tank_ready, may breach water. But better than hold? Actually if not tank_ready and hold expires, starting door may still not be ready at immersion; both fail. But maybe we can delay door start until tank ready if within hold. So condition: if soak_complete AND NOT door_started: hold_ms +=10; if (tank_ready OR hold_ms >= max_hold_ms) then start door. But if hold expires before tank ready, start door (satisfy hold) but quench water may fail. Could maybe keep door closed beyond hold to wait tank? That fails hold. No win. Conditions should avoid.
- Need door start: Y1 := TRUE; door_started TRUE; quench_delay_ms := 0. State UNLOAD_DOOR_OPEN.

Potential issue: Soak completion may occur while furnace temp in band. After start door, temp drops. Quench delay timer from Y1 true. Good.

UNLOAD_DOOR_OPEN:
- Y1 true; wait X2. quench_delay_ms +=10 each scan? Should count from door starts. We can increment in states after door_started until X8. We'll do global: if door_started and NOT fully_immersed then quench_delay_ms +=10. But for next baskets reset.
- Need ensure arm at furnace X4, basket X3, Y7 false. If X2 true, state PICK.

PICK:
- Y7 := TRUE. Wait X7 true. But pick takes 3s. Could use timer to detect? X7 becomes true. Need ensure door open X2, X4, X3? X3 may go false when pulled? It says X3 = basket in furnace. During pick maybe true until out. After complete X3 false. We can wait X7 true AND maybe X3 false. Use X7 true. But at start of pick X7 false. After 3s X7 true. Also quench_delay accumulates.
- Safety: never close door while pulling: don't change Y1.
- Once X7 true, state ARM_TO_TANK.

ARM_TO_TANK:
- Y5 := TRUE; Y7 remains TRUE. Wait X5 true. Need arm not move while lowering etc. It is moving with basket raised, allowed? "must not travel while picking, lowering, raised-partway or placing." Raised-partway? It says while picking, lowering, raised-partway or placing. What is raised-partway? At tank, lowering/raising partway. Transport with basket raised is allowed. At furnace after pick, raised complete. Good.
- When X5 true, state LOWER.
- Could close door after X5 to save heat? Door still open. We can set Y1 false when X5 true? But if arm at tank, door can close. However quench delay still until immersion; closing door doesn't affect. But door closing takes 3-6s, during which Y1 false, X1 eventually. If we close door now, Y1 false while arm at tank; okay. But if door close command while arm at tank, no conflict. It may reduce heat loss for next load. We can start closing when arm reaches tank (X5) and maybe before lower. But quench delay timer continues. Door closing doesn't affect immersion. It may take time but parallel. Good. But careful: If we set Y1 false in state ARM_TO_TANK when X5 true, state transition to LOWER same scan; we can set Y1 false then. But then in LOWER, door closing. No issue. However if X5 true and X2 maybe still true until close; door closing. Good.
- Should we wait door fully closed before lowering? Not required. Quench water independent. But perhaps tank ready includes circulation; door state irrelevant. Lower can occur while door closing. To minimize immersion delay, lower immediately at tank. Door close parallel. So in state LOWER, Y1 can be false if started closing at X5. Need track door not open? Not needed.
- But if we set Y1 false at X5, quench delay from door start to immersion unaffected. Good.

LOWER:
- At tank X5, holding X7 true, Y7 true. Need Y8 := TRUE. Wait X8 true (fully immersed). But at moment of full immersion, water conditions must be OK. We should ensure before lowering: X10 true, X11 true, D12 <=4000. If not, maybe wait at tank before Y8. But if we entered LOWER because arm at tank, we can have state WAIT_TANK_READY before lower. However door start was only when tank ready (or hold forced). Water temp might rise? No, no basket in water yet; chiller may continue, temp stable/cool. So if tank ready at door start, remains. But to be safe, before Y8 check. We can state at tank: if tank_ready then LOWER else WAIT (but if hold? already started). Waiting at tank before lower increases quench delay. But tank ready should be true. If not, we may have to wait; could breach D2. But conditions guarantee if tank ready before door opens. We only open door when tank ready, so fine.
- Lower takes 2-4s; X8 true when fully immersed. quench_delay_ms stop? We can stop when X8 true. Need check <= D2. Not necessary.
- Once X8 true, start immersion timer: immersion_ms := 0? Or TON. Keep Y8 true, Y10 true. State IMMERSE.

IMMERSE:
- Y8 true, X8 true. immersion_ms +=10 each scan while X8. Need wait current_immersion_s*1000. Could use TON with IN X8, but X8 stable. Use ms.
- Once immersion complete, Y8 := FALSE; state RAISE.

RAISE:
- Y8 false. Wait until raised: X7 true? At tank, X7 false while lowered; when raised, X7 true. Also X8 false. Need maybe wait for X7 true AND NOT X8. But X7 could be true from previous? After lower, X7 should be false. To be robust, use a timer from Y8 false of at least 2s? Hoist 2-4s. X7 true is signal. But if X7 false during lowering and then true at raised, good. Could X7 remain true during lowering? It says X7 = holding a basket, raised. If lowered, not raised, so false. Good. Wait X7 AND NOT X8. State ARM_TO_EXIT.

ARM_TO_EXIT:
- Y6 true; Y7 true. Wait X6. Can door be closed by now? likely. If not, can close? At tank, after raise, door maybe closed. We can ensure Y1 false after pick; should be closed. No issue.
- At exit, need X9 false before setting. If exit occupied, must wait. Downstream takes after 20-60s. We can wait at exit with basket? The arm can stand at exit holding basket? Is that allowed? It may block exit? If exit occupied, can't set down. It can wait holding raised? Probably yes, but maybe should move away? Arm only three stations; could go to tank and back? But waiting at exit is okay? The exit station occupied by previous basket; arm holding above it? Safety: never release onto free exit. It can wait. But does "raised-partway" apply? It's raised, not partway. Travel not allowed while placing, but waiting okay. However if downstream takes while waiting, X9 false, then set.
- We can state EXIT_WAIT: Y6 maybe true? If already at exit, set Y6 false? We need exactly one command? At station, all false. So when X6 true, set Y6 false. State EXIT_SET if X9 false else wait.

PLACE:
- At exit X6, holding X7 true, Y7 := FALSE. Set down takes 1.5s. Wait X9 true (and maybe X7 false). But if X9 was already true? We waited false. After set, X9 true. X7 false. processed_count := processed_count + 1. State maybe AFTER_PLACE.

AFTER_PLACE:
- Need move arm to tank for next cycle? Also maybe wait downstream? Completion requires taken downstream. We don't need wait for X9 false before moving? Completion when all processed and X9 false. But for next load, we can move arm away. If this was last basket, we need wait X9 false then finish (state DONE). If not last, move arm to tank. But we also need load next basket. Could move arm to tank while exit basket still there; downstream will take. Tank may be at high temp; Y10 on. Good.
- If processed_count < total_baskets: state ARM_TO_TANK_AFTER_EXIT: Y5 true; wait X5. But from exit to tank neighboring. If X9 still true, no issue. If downstream takes during travel, fine.
- If processed_count = total_baskets: state WAIT_EXIT_CLEAR: Y1 false? Door closed. Arm at exit? Could move arm away? Completion says taken downstream from exit. We can leave arm at exit? The exit occupied until taken; if arm at exit empty? After place, X7 false, arm empty at exit. Is that okay? It might block downstream? Downstream takes from exit station; if arm empty at exit, maybe in the way? The arm at exit probably not blocking? But to be safe, move arm to tank while waiting for X9 false. Completion when processed_count=total AND NOT X9. If we move to tank, X9 false after taken. Then state DONE. But if arm moves away before X9 false, okay. Completion when X9 false. So for last, state ARM_TO_TANK_AFTER_EXIT too; then in tank wait until processed_count=total AND NOT X9 -> DONE. Or separate.

Need handle multiple baskets: After ARM_TO_TANK_AFTER_EXIT, we need load next basket. State maybe LOAD_SETUP: open door for load. But furnace should be empty? After pick, X3 false. Door closed. Arm at tank. Good. Need ensure D5 >0 and X0 true. If D5 maybe 0? processed_count<total ensures there are loaded? Wait processed_count<total but D5 may be 0 if all loaded but not processed. Loader presented? D0-D4 show next basket only if D5>0. If D5=0, no more to load. But processed_count<total means some baskets still in furnace? Actually only one furnace. We process one at a time. If processed_count<total, there is either current basket in furnace or next to load. After place, furnace empty. If D5>0, load next. If D5=0 but processed_count<total impossible? Could be last basket not processed? But processed_count increments at place, so if D5=0 after all loaded, current basket may be in furnace until processed. After place of one, if processed_count<total, D5 should be >0 because there were more loaded? Let's simulate: total=3. Start D5=3. Load first -> D5=2. Process first -> place processed=1. D5=2 >0. Load second -> D5=1. Process second -> processed=2. D5=1. Load third -> D5=0. Process third -> processed=3. So after place with processed<total, D5>0. Good.

But D5 is input "baskets not yet loaded, including presented one". After loading third, D5=0. D0-D4 show next? none. So no load.

Need store current recipe for loaded basket. When load starts, D0-D4 current. But what about first scan? D30 should be D0. Store initial_recipe? We can set current_recipe_temp := D0 in INIT for D30. But current basket not loaded; for soak we need loaded recipe. We can store at load start into current_soak etc. For D30, use D0 if no loaded yet. Could have variable furnace_setpoint INT := D0 first scan.

Potential issue: D0-D4 are inputs that update after load complete. If we store current recipe at load start, good. But if loading fails? We only load when X0 and D5>0. Should succeed.

Need use timers? We can implement ms accumulators with scan 10ms. But scan time exactly 10ms plant time. We can add 10 each scan. However if state waits for signals, each scan 10ms. Good. Could use TON for fixed waits? But variable signals better. For loading, we could wait X3; no need timer. For pick, wait X7. For place, wait X9. For immersion, D4 variable; use ms. For soak, ms. For hold, ms. For quench delay, ms maybe not needed but for debugging. Could use for interlock? Maybe we can force door start based on hold. Need hold_ms.

Need avoid integer overflow: times up to 420s=420000ms fits INT? INT max 32767; use DINT. Soak_ms DINT. Recipe*1000 etc DINT.

Need variable declarations. In IEC 61131-3, global device symbols can be used directly. VAR ... END_VAR local to PROGRAM. Need maybe specify types. Example:
VAR
  state : INT := 0;
  first : BOOL := TRUE;
  ...
END_VAR
BEGIN
...
END_PROGRAM
Could include PROGRAM cell END_PROGRAM? Optional. If we declare PROGRAM, VAR inside. Device symbols maybe global. Fine.

But the execution environment: "One file /app/program.st, in IEC 61131-3 Structured Text. It is executed once per scan... Devices need no declaration: X<n> inputs (BOOL, read-only), Y<n> outputs (BOOL), M<n> internal bits (BOOL), D<n> data registers (DINT). Outputs and registers keep their value between scans. Everything starts at FALSE/0." It supports PROGRAM optional, VAR blocks. User-defined functions not supported. It doesn't explicitly say local variables are supported? It says VAR blocks with types. Likely yes. But maybe only devices? "Devices need no declaration" not "only devices". We can use VAR. Need ensure initialization of VAR allowed. It says with initial values. Good.

Potential problem: D0-D4 are INT inputs but D registers are DINT? Table says D0 in INT, but devices D<n> data registers DINT. They are typed INT in map? It says D0 in INT; D10 in INT. In ST, D0 might be DINT but table type INT. We can treat as INT or DINT. Arithmetic conversions automatic? Use DINT_TO_INT? Better use INT variables. D0 is INT? If D0 is DINT, assigning to INT maybe okay? IEC conversions maybe automatic for small? To be safe, use DINT variables and read D0 directly in DINT operations. But D0 type INT? The supported functions include conversions. We can do current_recipe_temp := DINT_TO_INT(D0); If D0 is DINT, okay; if INT, conversion okay? DINT_TO_INT(INT) maybe accepted? IEC functions expect type; maybe automatic. Simpler: declare DINT variables and use D0 as DINT. If D0 is INT, it will convert to DINT in assignment? IEC 61131-3 has implicit conversions for numeric? I think yes for basic types? Maybe not all. But most compilers allow. To be safe with limited supported, we can avoid conversions by declaring variables matching D type. But D registers are DINT. Table says INT. Hmm.

The map says Address Dir Type: D0 in INT. D10 in INT. But earlier devices: D<n> data registers (DINT). Contradiction. Maybe D0-D4 are INT registers? In many PLC sim, D registers are DINT but some typed INT? We can use INT variables and assign from D0; if D0 DINT, implicit conversion? Could be okay. Or use DINT and compare. Let's choose DINT for temperature calculations, but store recipe in INT? We can do:
current_recipe_temp : DINT;
current_soak_ms : DINT;
...
current_recipe_temp := D0; // if D0 INT, implicit to DINT likely. If strict, need INT_TO_DINT(D0). Supported conversions. Use INT_TO_DINT(D0). But if D0 is DINT, INT_TO_DINT expects INT, may error. Which is more likely? The map explicitly Type INT for D0-D4, D5, D10, D12. So use INT. D30 out INT. So declare INT. Arithmetic with INT enough: recipe*10 = 5350, ms 420000 exceeds INT max if INT 16-bit? IEC INT is 16-bit (-32768..32767). 420000 overflow. Use DINT for ms. For recipe seconds, D1 INT max 420 fits. Convert to DINT: DINT_TO? Actually INT_TO_DINT(D1)*1000. If D1 is INT, use INT_TO_DINT. If D1 DINT, maybe DINT_TO_DINT? There is no. We can avoid conversion by multiplying INT? D1*1000 = 420000 overflows INT. Need DINT. Use DINT variables: current_soak_ms_target := INT_TO_DINT(D1) * 1000; If D1 is DINT, INT_TO_DINT(D1) might error. But map says INT. I'll trust INT. For D10 temperature, D10 INT 0.1C up to 5350 fits. Use DINT for difference: DINT := INT_TO_DINT(D10) - INT_TO_DINT(current_recipe_temp)*10. But if current_recipe_temp DINT. We can keep recipe DINT. For D30 output INT, assign INT_TO? D30 is INT. If current_recipe_temp DINT, need DINT_TO_INT. Supported. We can declare current_recipe_temp INT to assign D30 easily. For ms target DINT use INT_TO_DINT(current_soak_s). current_soak_s INT.

Need ensure functions like INT_TO_DINT supported? It says <type>_TO_<type> conversions. Yes.

Maybe simpler: use DINT for all, and assign D30 := DINT_TO_INT(current_recipe_temp). D0 maybe INT; use INT_TO_DINT(D0). If D0 actually DINT, maybe fail. Could we read D0 as INT? I think okay. Use conversions consistent with map.

Alternatively, use M/D registers for internal storage? Devices M and D available. But no declaration. We could use D100? But not specified; maybe any D<n> available? It says devices need no declaration: M<n>, D<n>. We can use arbitrary D100? But maybe only listed? Usually all D registers available. But local variables easier. However if VAR not allowed, we could use D100 etc. But task says supported VAR. Use local.

Need consider IEC ST syntax for timers: VAR ... END_VAR includes function blocks? We can instantiate TON in VAR. But if we don't use FBs, no need. We can avoid FBs entirely, using ms accumulators and triggers. That reduces risk. R_TRIG maybe not needed. Use state and signals.

Need detect first scan. Could use variable first_run TRUE. But local variable initialization persists? In a PROGRAM, VAR variables retain across scans; initial values only first time program is loaded. Good. first_run := TRUE; in first scan set FALSE.

Need ensure scan finishes: no loops. Only IFs. Good.

Need manage outputs default each scan to avoid stuck commands. We can set all motion/grip/door/load false at start, then set according to state. But door Y1 may need remain TRUE during opening; if we set false each scan based on state, okay. For timers/accumulators, state persists.

Potential issue: Outputs keep value; if state changes, need deassert. We'll assign explicitly each scan.

Need robust to signal bounce? Inputs maybe ideal. Use simple.

Let's define states with symbolic constants? VAR CONSTANT? Is VAR CONSTANT supported? It says VAR blocks; maybe constants supported? IEC ST VAR CONSTANT ... END_VAR. Could be okay. But to be safe, use numeric states and comments. Or use INT variables with values.

State numeric:
0 INIT
1 OPEN_DOOR_LOAD
2 LOAD
3 CLOSE_DOOR_LOAD
4 ARM_TO_FURNACE
5 SOAK
6 OPEN_DOOR_UNLOAD
7 PICK
8 ARM_TO_TANK
9 TANK_WAIT_READY (maybe)
10 LOWER
11 IMMERSE
12 RAISE
13 ARM_TO_EXIT
14 EXIT_WAIT
15 PLACE
16 ARM_TO_TANK2
17 WAIT_DONE
18 DONE

Could merge TANK_WAIT_READY into ARM_TO_TANK? After X5, if not tank_ready, wait. But door started only when ready, so not needed. But include for safety.

Need track door_started, basket_loaded? X3. current_is_last? processed_count.

Let's detail each state with output assignments and transitions. We'll create a default output block:
Y1 := FALSE;
Y3 := FALSE;
Y4 := FALSE;
Y5 := FALSE;
Y6 := FALSE;
Y7 := FALSE;
Y8 := FALSE;
Y10 := TRUE; // keep circulation always
D30 := ...
Then per state set.

But for grip Y7: Need keep TRUE from pick through place. If default false, per states 7,8,9,10,11,12,13,14 set Y7 := TRUE. In PLACE set FALSE. After place false.

For arm commands: In movement states, set destination TRUE. At arrival, all false. Need if already at station, state should transition next scan. Example ARM_TO_FURNACE: set Y4 := TRUE; if X4 then state := SOAK. But if X4 true at entry? Could transition. However if X4 true and Y4 true same scan, maybe okay. But if arm already at furnace, no movement. For safety, if X4 true, we can not set Y4? In state entry, if X4 true, transition. But we set before check? In ST sequential: set Y4 true, then IF X4 THEN state... The output is written at end of scan? The plant reads outputs after program. If state changes same scan, Y4 might be true for one extra scan. That's okay? But exactly one at a time. Could be okay. To avoid unnecessary command, check first then set. But outputs need persist during motion. We can structure: in each state, first maybe if condition for arrival and transition, else set outputs. But if we transition, we still may set outputs for current scan? The next scan will set new state. Since plant reads outputs after current scan, if we transition on arrival, we might still output command for one scan after arrival. Is that harmful? Command to current station while already there likely no movement. But "exactly one at a time" okay. For pick, if we set Y7 true and X7 true same scan? X7 false before pick; after 3s. Not issue.

For door: OPEN_DOOR_LOAD: Y1 true; if X2 then state LOAD. If X2 already true at entry (door open), transition; Y1 true one extra scan okay.

CLOSE_DOOR_LOAD: Y1 false; if X1 then state ARM_TO_FURNACE. If X1 already true, transition; Y1 false okay.

Need track load_recipe_stored. In state LOAD: if not stored, store D0-D4. Then if conditions, Y3 true. But if X3 goes true, D0 update. We stored. Then after X3 true, state CLOSE. We should set load_recipe_stored FALSE after close? For next load. Could reset at state LOAD entry? Use flag. Simpler: store current recipe in state OPEN_DOOR_LOAD before setting Y3? D0 still current. We can store when entering LOAD (once per load) using a boolean load_stored. Initialize FALSE; in LOAD if not load_stored: store; load_stored := TRUE; After load complete, load_stored := FALSE maybe in CLOSE state. Or reset at OPEN_DOOR_LOAD start: load_stored := FALSE. But if state OPEN_DOOR_LOAD persists multiple scans, resetting each scan would lose? We can set load_stored FALSE when state enters OPEN_DOOR_LOAD. Since no event, can use transition from previous state: state := OPEN_DOOR_LOAD; load_stored := FALSE. At INIT also. In LOAD, if not stored store. Good.

But D0-D4 may change only when X3 true. If we store at LOAD entry, fine. If load not started for many scans, D0 remains current. If loader presented changes? D5? The presented basket recipe should be stable until loaded. Good.

Need current recipe for D30 before first load? In INIT store initial_setpoint := D0. current_recipe_temp maybe D0. After load, current_recipe_temp stored. We can just set D30 := current_recipe_temp; initialize current_recipe_temp := D0 first scan. But D0 might be 0? At start presented basket recipe. Good.

Need total_baskets: D5 first scan. But D5 is INT. Store DINT total_baskets := INT_TO_DINT(D5). processed_count DINT.

Need maybe use M bits? Not necessary.

Now process rules and safety interlocks in code. We need ensure no command violates safety. We can add guard conditions before setting outputs:
- Y1 open for load: only when X0, D5>0, NOT X3, NOT (X4 AND NOT X7) maybe arm not empty at furnace. But state ensures arm at tank. Add guard.
- Y1 open for unload: only when X3, X4, X2? Actually to start, door closed. We set Y1 true. Need basket soaked complete. Add guard: X3 AND X4 AND X1 AND (soak_ms >= target) AND (tank_ready OR hold_ms>=hold_target). Also ensure not moving.
- Y1 close: only when NOT (X4 AND picking?) For close after load: X3 true, arm not at furnace? Arm at tank. For close after pick: we plan set Y1 false at X5. Guard: NOT X4 OR X7? To be safe, close only if NOT X4 OR (X7 AND NOT X3?) Actually if arm at furnace holding just pulled out, maybe okay but we avoid. We'll close only when X5 true (arm at tank) or X1 already. So no close at furnace. For door close in state after pick, we can set Y1 false when state TANK? Let's decide: In ARM_TO_TANK, when X5 true, state := TANK_WAIT_READY and Y1 := FALSE? But if we set Y1 false in transition same scan, output false. Arm at tank. Good.
- Y3 load: only when X2 AND X0 AND D5>0 AND NOT X3 AND NOT (X4 AND NOT X7). Also maybe NOT moving? Arm command false. State LOAD after X2.
- Y7 pick: only when X4 AND X2 AND X3 AND NOT X7. Also door open fully.
- Y7 off at exit: only when X6 AND X9 = FALSE AND X7 true? Actually to set down, switching Y7 off. If Y7 true. Guard: X6 AND NOT X9.
- Y8 lower: only when X5 AND X7 true? And tank ready: X10 AND X11 AND D12<=4000. Also NOT X8? If X8 true already? Lower.
- Y8 off raise: only when X5 AND X8 true? Actually after immersion, Y8 off. It raises. Guard: X5.
- Arm motion: Y4 only when NOT picking/lowering/raising/placing. State ensures. Add guard: NOT (X7?) No, can move with basket. But not while X7? X7 true means holding raised; allowed. Not while X8 true (lowered) or during pick? Pick complete X7 true. Need know not picking: if Y7 just set and X7 false at furnace, not move. State ensures. Could add guard for Y4: NOT X5? no.
- "never lower a basket away from the tank": Y8 only when X5.
- "never release a basket anywhere but onto a free exit station": Y7 off only when X6 AND NOT X9.
- "never move arm while it is picking, lowering, raising or setting down": State machine ensures. But signals: picking = at furnace, Y7 true? X7 false, X3 true? lowering = X5 AND Y8 true AND NOT X8? raising = X5 AND Y8 false AND NOT X7? placing = X6 AND Y7 false? But if we output only in states, okay. Add global interlocks maybe.

Need handle X7 during pick: At start of pick, Y7 true, X7 false. If state PICK, we set Y7 true. We must not move. Good. When X7 true, transition. But what if X7 true from previous? Should not.

Need handle X8 during lower: Y8 true, X8 false until immersed. When X8 true, transition to IMMERSE. If X8 true before? no.

Need handle raising: Y8 false. X7 becomes true when raised. But X7 might be true already? After immersion, at tank lowered, X7 false. Good.

Need handle placement: Y7 false, X9 false at start. After 1.5s X9 true. But X7 may become false immediately? The arm sets down; X7 = holding raised, so false when starts? It might become false at start, X9 after 1.5. We wait X9 true. Good.

Need possible conflict: At exit, if X9 false but downstream takes previous basket, okay. If arm at exit and Y7 false, is it "setting down" if no basket? We only enter PLACE with X7 true. After place, state AFTER. Good.

Need tank ready condition: X10 AND X11 AND D12 <= 4000. D12 INT 0.1C. Use D12 <= 4000. But D12 could be negative? no. Need if D12 is DINT, compare to 4000. Good.

Need water level refills while Y10 on. Keep Y10 true always. But at start circulation off; we turn on first scan. X11 after 4s. Good.

Need furnace setpoint D30. At first scan D30 reads 0; write set-point. We'll set D30 each scan to current_recipe_temp (INT). But before current_recipe_temp stored? Initialize to 0. In INIT: if first: current_recipe_temp := D0; D30 := current_recipe_temp. Then each scan D30 := current_recipe_temp. If current_recipe_temp 0? no.
Safety setpoint at most 600. Recipe max 535. But if D0 maybe >600? Conditions 495-535. Could clamp: IF current_recipe_temp > 600 THEN D30 := 600; IF <0? 0. Use MIN? We can do D30 := current_recipe_temp; if >600 then 600. Good.

Need overheat while basket inside: We cannot directly control, but setpoint recipe. Could there be overheat when door open and then closed? It heats toward recipe, not above. But if sensor noise? It says D10 about 0.3C sensor noise. Overheat rule graded maybe using actual air, not sensor? They provide sensor with noise; verifier likely uses actual? It says grades process rules, not metallurgy. It may check D10? Sensor noise could cause apparent overheat if actual <=recipe+10 but sensor reads +10.3? They gave noise about 0.3C. We might need setpoint lower to account for sensor? Wait: "The furnace air must never exceed the recipe temperature by more than 10 C while a basket is inside." The verifier likely knows actual air temperature, not noisy sensor? It may check actual. If setpoint = recipe, actual should not exceed recipe maybe. Sensor noise irrelevant. But if furnace controller heats toward setpoint with full power, could overshoot? It says toward set-point, up to rate; cannot cool actively. Usually no overshoot. But maybe if setpoint recipe, actual can exceed by sensor noise? Not actual. Fine.

But loading cold basket pulls down 60-120C. Furnace will reheat. Soak counts only when within 6C. It may take time after load to reheat into band. Soak timer only counts when in band, not reset. Good. Need not force soak after fixed time.

Hold: "once its soak is complete, the door must start to open for that basket within the basket's maximum hold time (D3). Longer at temperature spoils the parts." If soak complete while temp in band. We start door when tank ready. If tank not ready, hold accumulates. Need if furnace temp leaves band after soak, does hold continue? Real time. Yes.

Quench delay: from door starts to full immersion. We start door only when tank ready. Need arm at furnace. Door travel + pick + travel + lower. Could there be additional delay in TANK_WAIT_READY if water temp rises? No. But what if X11 false? We require before door start. Y10 on always, so X11 true after 4s. Good.

Time optimization: Need keep furnace busy while tank recovers. Our sequence: After placing basket at exit, arm moves to tank (4-8), then opens door to load (3-6), load 5, close door 3-6, move arm to furnace 4-8, soak (150-420). Tank cooling during all that. Good. But after pick, arm goes to tank, lower/immerse 60-120, raise, move to exit 4-8, place, move to tank 4-8. While immersed, furnace door closed? We close door after arm reaches tank. So furnace can reheat for next load during immersion. Good. This is likely optimal.

Can we load next basket while current basket is still immersing? Furnace empty after pick, door closed, arm at tank. Yes, after current basket immersed? Actually after pick, furnace empty. We could load next basket while current is being quenched, to keep furnace busy. Our sequence currently: pick -> arm to tank -> lower/immerse (60-120) -> raise -> exit -> place -> arm to tank -> open door load. This delays next load until after quench and exit. But we could load next basket immediately after pick while arm is quenching current? But arm is shared; loader requires arm not empty at furnace. The arm is moving to tank with basket, then at tank. It is not at furnace. We can open door for load and loader push while current basket is being lowered/immersed? The arm is at tank, not furnace. Door open for load would mean furnace door open while current basket in quench. That's okay? The furnace is empty, no basket. It will heat loss during load. But can we open door for load while current basket is still in water? Yes, independent. That would keep furnace busy. The spec says tank needs time to cool; furnace can reheat. The time limit tight: set from program that keeps furnace busy while tank recovers. Our sequence above does not load next until after current exit, causing furnace idle for 60-120s immersion + exit. That may be too slow. Need optimize by loading next basket into furnace while current is being quenched? But there is only one transfer arm. After pick, arm goes to tank. Loader can push next basket into furnace without arm (Y3), as long as door fully open and arm not at furnace. Arm is at tank, so yes. So we can start loading next basket as soon as furnace empty (after pick) and door open? But door was open for unloading. We can use the same door-open period to load next basket? Let's think.

Sequence for next load after pick:
- Door starts open for current basket (soak complete). Arm at furnace picks (3s). Then arm travels to tank (4-8). Door remains open (maybe) while arm travels. The furnace is empty after pick. Could loader push next basket while door open and arm at furnace? But arm is at furnace during pick, empty? During pick, arm is at furnace holding basket after pick; standing holding just pulled out is fine for loader. Could loader push next basket while arm at furnace holding current? The loader interlock says standing there holding a basket it has just pulled out is fine. So yes, Y3 can push next basket while arm at furnace holding? But door fully open, furnace empty after X3 false. Could start loading immediately after X3 false / pick complete, while arm still at furnace holding current, before it moves. That would minimize furnace idle. But is it physically possible: loader pushes basket into furnace while transfer arm is at furnace holding another basket? The text explicitly says standing holding a basket it has just pulled out is fine. So yes. Then arm can move to tank with current basket, and next basket is loading/loaded. This is likely the intended optimization. Need implement parallel load of next basket during unload/arm transport.

Important: D0-D4 for next basket are presented while current loaded basket recipe stored. D5 counts baskets not yet loaded including presented. After current load, D5 decreased. At the time of picking current, the next basket is presented (unless last). We can load it while current is being transferred. Need store next recipe when load starts. But we already have current recipe in variables. The next load will overwrite current variables? We need separate current and next? We only need recipe for basket in furnace (soak). If we load next before current soak? Current is already out. So after pick, current recipe no longer needed except maybe D30? D30 should be recipe for next basket (same temperature for all baskets in run: every basket same recipe temperature D0. It says every basket of a run has same recipe temperature. But other times may vary. We can store next recipe on load. So we can reuse current variables for next basket. But need be careful not to overwrite current before completing quench? Quench parameters for current: immersion time D4, quench delay D2. We need those during current quench. If we load next and overwrite current_immersion_s, we lose current immersion. Need separate variables for active quench (current basket in tank) and furnace basket. Or store all current in separate and next. Since all same temp maybe not immersion? D4 may vary? Conditions say immersion 60-120, but "Every basket of a run has the same recipe temperature (D0)." It only says temperature same, not all times. D1-D4 may vary? The conditions list ranges but not per basket; maybe each basket recipe in D0-D4 can vary? It says presented basket: recipe temperature, soak time, etc. It only guarantees same temperature. So need store per basket.

We need maintain two sets: one for basket currently in furnace (soak/hold) and one for basket currently being quenched/arm. Actually after pick, the basket in arm/tank is the one just unloaded; the next basket can load into furnace. We need know quench parameters for the one in arm until placed. And soak parameters for the one in furnace. So use two structs? No arrays? Could use VAR with multiple variables: furnace_recipe_temp, furnace_soak_target, furnace_max_hold, furnace_quench_delay, furnace_immersion? Arm_recipe_temp, arm_soak? Actually for arm basket we need max_quench_delay? Quench delay measured from door start to immersion for that basket; we can use its D2. Immersion D4. Maybe also water ready. We can store arm_quench_delay, arm_immersion. For furnace basket, need soak D1, hold D3, quench delay D2? Quench delay for when it will be unloaded. If next load while current quench, we need furnace_quench_delay for next. So store separate.

But because temperature same, setpoint can be D0. But store.

Alternative: Load next only after current fully raised and before exit? Then current quench parameters no longer needed? After raising, still need place, but not immersion. Quench delay already satisfied. We could overwrite after raise. But loading after raise still delays furnace idle by immersion + raise? Let's see: pick -> arm to tank -> lower (2-4) -> immerse (60-120) -> raise (2-4) -> then arm at tank? Actually after raise, arm at tank holding. Could open door and load next while arm at tank? Loader can push, arm not at furnace. Then arm moves to exit (4-8) and place. But furnace door open for load maybe before arm leaves tank. This starts next soak after load, while current going to exit. This reduces furnace idle to immersion? Still 60-120. The optimal is load immediately after pick (furnace empty) while current lower/immerse. The time limit likely expects that. The phrase "keeps the furnace busy while the tank recovers" strongly suggests overlap loading/soaking next with quenching current. Tank recovery (cooling) during soak. So we need implement concurrent load and quench.

State machine more complex: Need handle door open for unload and load. The door is shared; can only be open/closed one way. After picking current, door is open. We can start loading next while door open, before closing. Loader requires door fully open. It may be fully open. Arm at furnace holding current (just pulled out) is allowed. So we can command Y3 to load next while state PICK just complete? But arm at furnace, X7 true. Loader can push. Loading takes 5s. During loading, arm can start moving to tank? If loader push is into furnace, arm moving away from furnace with current basket. Is that allowed? Loader push probably completes over 5s; if arm leaves, fine. The loader is pushing a basket into furnace; no conflict. Door remains open. We can set Y3 true and Y5 true (arm to tank) concurrently? The arm movement and loading are separate. The arm must not travel while picking/lowering/etc; after pick complete, it can travel. Loading is not arm action. So yes. But Y3 push takes 5s; X3 will become true after complete. D0-D4 update to next after load. We need store next recipe before update. If we start Y3 while current arm basket in transport, we can store next recipe into furnace variables at load start. Need not overwrite arm variables.

But door: If we keep door open while loading next, then close after load complete. Soak for next counts after door closed and temp in band. Good. Quench delay for current: from door start (for unload) to current full immersion. Door start already occurred. Loading next during door open doesn't affect quench delay except maybe door remains open; no issue. Need ensure door start for next unload not confused. We'll use door_started_for_furnace_basket flag.

Need manage door for load: The door was opened for unload. We can use same open state to load next. But if no next basket (last), don't load; close door after arm leaves? For last, no load; can close door when arm at tank to save heat, but no next. Completion after exit.

So sequence with overlap:
- SOAK: arm at furnace, basket in furnace. When ready, start door open (Y1 true). State UNLOAD_OPEN.
- UNLOAD_OPEN: wait X2.
- PICK: Y7 on, wait X7 (and X3 false?). At this point, after pick complete, furnace empty. If there is a next basket to load (D5 > 0 and X0 maybe), we can start loading concurrently. But D5 at this moment: after previous load, D5 = number not yet loaded. If total=3, after first load D5=2. Current in furnace first. At pick of first, D5=2 (next presented). So if D5>0, load next. If D5=0, no next.
- We need store next recipe into furnace_* variables at load start. But if we start loading in PICK or ARM_TO_TANK state, we can set Y3 true. However Y3 output may already be false. We can enter a state that does both: pick complete -> state ARM_TO_TANK_AND_LOAD_NEXT? But if no next, just ARM_TO_TANK. If next, we need Y3 true for 5s while arm moves. Loading complete X3 true; D0 updates. We should set Y3 false when X3 true. But if arm movement takes 4-8s, loading 5s, either may finish. We can handle both signals.

Maybe use state AFTER_PICK with parallel tasks:
- Y7 true, arm to tank (Y5 true) if next? Actually arm must go to tank regardless. If no next, also arm to tank. Y3 true if next and conditions (X2 true, X0, D5>0, NOT X3, NOT arm empty at furnace). Arm is at furnace holding (X7 true) so interlock okay. Door X2 true. Loading can start. But if X2 not yet? We are after pick, door fully open. Good.
- Wait until arm at tank (X5) and load complete (X3 true) (if loading). If no load, wait X5.
- Once both done, close door? If load complete, close door to start soak. If no load, maybe close door (furnace empty) or keep? For last, close to save? No matter.
- Then state ARM_TO_TANK? Actually after this state, arm at tank, door closed (if loaded), X3 true for next basket. Need current arm basket at tank, Y7 true. Then proceed to lower current basket. The next basket soak can start while current is lowering/immersing. So state TANK_LOWER while furnace soaking. Good.

Thus we can integrate load next before lowering. This reduces furnace idle to only door close after load? The furnace door open from current soak complete to load complete: door open travel (already) + pick 3 + load 5 + close 3-6? But quench delay for current includes door start to immersion. If we load next during pick/arm travel, we may delay lowering current? We can lower current as soon as arm at tank, regardless of load complete. But door may still be open while loading. Quench delay includes lower; if we wait for load complete before lowering, extra 5s maybe. We can lower as soon as arm at tank, even if load still in progress. Door open continues. That's fine. So after pick, arm to tank and load next concurrently. When arm at tank, start lowering current. Loading may still be in progress for up to 5s. So quench delay minimal: door travel + pick + arm travel + lower. Load overlaps. Good.

Need close door for next soak after load complete. If load complete before lower, close door early. If load complete after lower started, door closes during lower. Soak next counts after close and temp in band. Good.

State machine revised:

States:
0 INIT
1 OPEN_DOOR_LOAD (for first/next when not using unload door? For first, need open door from closed to load. For subsequent, we may use unload door to load next, so no separate open. But after last? maybe. For first, no current arm. We need open door, load, close, arm to furnace, soak.)
2 LOAD (first or maybe if door open for load)
3 CLOSE_DOOR_LOAD
4 ARM_TO_FURNACE
5 SOAK
6 OPEN_DOOR_UNLOAD
7 PICK
8 AFTER_PICK_LOAD_NEXT (parallel arm to tank and load next if any)
9 TANK_READY_WAIT / LOWER (arm at tank, current basket; load may still be in progress? Need handle Y3 until X3 true. But if we transition to LOWER before load complete, we still need Y3 true. We can keep a parallel load flag and output Y3 in multiple states until X3 true.
10 IMMERSE
11 RAISE
12 ARM_TO_EXIT (with load done? likely)
13 EXIT_WAIT/PLACE
14 ARM_TO_TANK_AFTER_EXIT
15 maybe WAIT_DONE

Need manage Y3 across states. We can have a boolean loading_next flag. When set, we need keep Y3 TRUE until X3 true, regardless of state (after pick until load complete). But safety: Y3 should only be true when door fully open, furnace empty, arm not empty at furnace. During after pick, arm at furnace holding (okay), door open. If arm moves to tank, X4 false, also okay. If load complete X3 true, set loading_next false and Y3 false. If door closes before load complete? We should not close door until X3 true, because loader needs door open. But if X3 true, okay. So in states after pick, set Y1 true if loading_next (door open) until X3 true, then can close. However for quench, we might want close door earlier? Can't close while loading. So close after X3 true. That may delay close by up to 5s after pick. Quench delay includes lower; if lower starts before load complete, door open longer but immersion time unaffected by door close. But if load takes 5s and arm travel 4-8, lower may start before load complete. Door close after load complete maybe 5-8s after pick; door open duration not counted except quench delay to immersion. Door close not needed for immersion. So okay.

But if no next basket, we can close door as soon as arm at tank (or even when pick complete? Arm at furnace holding; closing door onto arm? We avoid, so wait X5). For no next, loading_next false; after pick, arm to tank; when X5 true, close door. State can proceed.

Need separate variables for furnace basket (next/soaking) and arm basket (current being quenched). Let's define:
- furnace_recipe : INT
- furnace_soak_ms_target : DINT
- furnace_hold_ms_target : DINT
- furnace_quench_delay_ms_target : DINT (maybe not needed except can check)
- furnace_immersion_ms_target : DINT? Actually immersion is for when this basket is quenched; at that time it becomes arm basket. We can copy to arm variables when unload starts/pick.
- arm_recipe : INT (same)
- arm_immersion_ms_target : DINT
- arm_quench_delay_ms_target : DINT (for current from door start; but we can just use current variable? Use arm for clarity.)
- arm_quench_delay_ms : DINT
- arm_immersion_ms : DINT
- furnace_soak_ms : DINT
- furnace_hold_ms : DINT
- furnace_soak_complete : BOOL
- door_started_for_furnace : BOOL (when door opened for current furnace basket unload)
- current_basket_is_last? Could use D5/processed. But for load next after pick, check if INT_TO_DINT(D5) > 0. However D5 is "baskets not yet loaded". At pick of first when total=1, after load D5=0, so no next. Good.
- total_baskets, processed_count.
- loading_active : BOOL (Y3 in progress for next)
- load_recipe_stored : BOOL (for the load currently active; store into furnace vars)
- maybe first_load_done.

But D0-D4 update when X3 true. If we start loading next while D0-D4 currently show next basket (since after previous load D0 updated). We need store into furnace vars when loading_active becomes true. Use if not load_recipe_stored: store D0-D4 into furnace_*; load_recipe_stored := TRUE. Then keep Y3 true. When X3 true, loading_active false; load_recipe_stored false. But careful: If loading_active set in state AFTER_PICK, D0-D4 show next. Good. For first load in state LOAD, D0-D4 show first. Store into furnace vars when loading_active true. Same logic.

Need arm variables: When we start unload (door open for furnace basket), copy furnace_* to arm_*? We need arm_immersion and arm_quench_delay. Could copy at OPEN_DOOR_UNLOAD entry: arm_recipe := furnace_recipe; arm_immersion_ms_target := furnace_immersion_ms_target; arm_quench_delay_ms_target := furnace_quench_delay_ms_target; arm_quench_delay_ms := 0; door_started_for_furnace := TRUE. Then during quench use arm variables. If next load overwrites furnace vars, no problem.

Need current setpoint D30: Since all recipe temp same, D30 can be furnace_recipe if furnace has/has next basket, else arm_recipe? But if furnace empty and no next (last), maybe keep last recipe? D30 can remain recipe. Safety okay. We can set D30 := furnace_recipe if INT_TO_DINT(D5)>0 OR X3 true? But after last load, furnace_recipe is last; keep. Simpler: D30 := furnace_recipe (initialized to D0). It remains recipe. If no next, still recipe. Good.

Need soak accumulation: Only for basket in furnace (X3 true) and arm not in furnace picking? It should count while door closed and temp in band. If X3 false (furnace empty), no soak. If door open, no count. If arm at furnace empty? no basket. Use:
IF X3 AND X1 AND ABS(INT_TO_DINT(D10) - INT_TO_DINT(furnace_recipe)*10) <= 60 THEN furnace_soak_ms := furnace_soak_ms + 10; END_IF
But if loading active, X3 false until complete; no count. After door closed, count.
Need reset furnace_soak_ms when a new basket loaded. When X3 true after load? We can reset furnace_soak_ms := 0 when load complete? But if we reset after load complete, good. However if X3 true from start? At first, no. Use when loading_active transitions false and X3 true: furnace_soak_ms := 0; furnace_hold_ms := 0; furnace_soak_complete := FALSE. But if we also need for first load. Good.
But if X3 true and no loading_active? Could be after load complete. Reset once. Use a flag just_loaded.

Need hold accumulation: Once furnace_soak_ms >= target, soak complete. Then hold_ms accumulates while X3 true? Real time from soak complete. Could accumulate every scan after soak_complete and NOT door_started_for_furnace. But if furnace temp leaves band, still hold. Use IF X3 AND furnace_soak_complete AND NOT door_started_for_furnace THEN furnace_hold_ms := furnace_hold_ms + 10; END_IF. Start door if soak_complete AND (tank_ready OR hold_ms >= hold_target). But also need arm at furnace? For unload, arm should be at furnace. In our state machine, after load we move arm to furnace before soak. So X4 true. But if not, maybe wait. Add X4.

Potential issue: If next load is being performed while door open, furnace_soak_complete for next false; hold not start. Good.

Door start for unload: Need only when door currently closed X1? It should be. State SOAK has Y1 false. We can start if X1 true. If door not closed, maybe wait.

Door close logic with parallel load: We need know when to close. Conditions:
- If loading_active (Y3 in progress) or (X3 true and just loaded?) Actually after load complete, X3 true. We can close door once X3 true and NOT loading_active. But if current arm basket not at furnace? For safety, door closing onto arm? If arm at furnace holding current just pulled out, and X3 true (next loaded), closing door while arm at furnace holding? The loader interlock says standing holding just pulled out is fine, but closing? To be safe, close only when NOT X4 OR (X4 AND X7?) Hmm. If arm at furnace holding current and next loaded, closing door might be okay? But to be safe, close when arm not at furnace (X4 false) or maybe X7 true? The safety rule only forbids closing onto arm while pulling. If X7 true and X3 true, not pulling. But physical? I'd prefer close only when X4 false (arm at tank) to avoid any chance. But if loading complete before arm at tank, we may have to wait until arm at tank to close, delaying next soak by arm travel 4-8. That's okay? But furnace idle while door open maybe longer. Quench delay current: lower may start at tank; door close after X5. No issue. So close door when X3 true (or no next? maybe when X5) and X4 false. For first load, arm at tank, so close after X3 true. For subsequent, close after arm at tank. This means door open from current door start to arm at tank (4-8) + maybe load 5. Quench delay to immersion includes lower after X5; door close parallel. Fine.
- If no next basket (furnace empty), we might close door when arm at tank (X5) to save heat, even X3 false. For last, yes. So close condition: (loading_active = FALSE) AND ( (X3 = TRUE) OR (NOT X4) )? Need avoid closing when arm at furnace empty. If no next and arm at furnace holding, X3 false, X4 true; don't close until X4 false. If no next and arm at tank, close. If next and X3 true but arm at furnace holding, don't close until X4 false. So close if NOT loading_active AND ( (X3 AND NOT X4) OR (NOT X3 AND NOT X4) ) basically NOT X4 AND NOT loading_active. But what if arm at tank and no next, X3 false; close. If arm at tank and X3 true; close. So condition: NOT loading_active AND NOT X4. But what if arm at furnace empty waiting for soak (state SOAK), NOT X4 false, so no close (door already closed). Good. What if first load: arm at tank X4 false, loading_active false after X3 true, close. Good.
But need ensure door is actually open before setting Y1 false. If door already closed, no issue. We can set Y1 := FALSE when NOT X4 AND NOT loading_active AND (some state where door should be closed). But in SOAK state, X4 true, so no. In INIT, X4 false? Arm at tank, door closed, loading_active false; Y1 false anyway.
Could there be a moment after pick, before arm moves, X4 true, loading_active maybe true; no close. After arm at tank X4 false, if loading_active still true, no close until X3 true. Good.
Thus we can implement door Y1 as:
Y1 := FALSE default.
If state OPEN_DOOR_LOAD or OPEN_DOOR_UNLOAD or (loading_active) or (after pick door still open for quench?) We need keep door open from unload start until close condition. We can use a boolean door_open_for_unload. Set true when start unload. Keep true while door_open_for_unload AND NOT (NOT loading_active AND NOT X4). But if no next and arm at tank, close. If next and load complete and arm at tank, close. Once Y1 false and X1 true, door_open_for_unload false? We can clear when X1 true.
Simpler state-based:
- OPEN_DOOR_LOAD: Y1 true until X2.
- LOAD: Y1 true (door open) while loading. If X3 true, state CLOSE.
- CLOSE_DOOR_LOAD: Y1 false until X1.
- SOAK: Y1 false.
- OPEN_DOOR_UNLOAD: Y1 true until X2.
- PICK: Y1 true.
- AFTER_PICK: Y1 true if loading_active; else maybe true until X4 false? Actually if no next, we can close once X4 false. We can in AFTER_PICK set Y1 true while X4 (or loading_active) and Y1 false when NOT X4 AND NOT loading_active. But if no next, after pick arm moves to tank; when X4 false, Y1 false. If next, loading_active true; Y1 true until X3 true and X4 false.
- TANK states: If door_open_for_unload still true and X4 false and not loading_active, Y1 false. But if we already closed in AFTER_PICK, okay.
Maybe use explicit variable door_open_cmd boolean representing command Y1. Set true when door needs to be open: for load (OPEN_DOOR_LOAD/LOAD) and unload (PICK/AFTER_PICK). Set false when conditions. But state can handle.

Let's design a unified output logic based on flags and state to avoid missing.

Flags:
- load_door_open : BOOL (door commanded open for loading; used in INIT/first load)
- unload_door_open : BOOL (door commanded open for unloading; remains true from OPEN_DOOR_UNLOAD until safe close)
Y1 := load_door_open OR unload_door_open.

load_door_open set in INIT when opening for load; clear when X3 true and door closed? Actually after load complete, set false in CLOSE state.
unload_door_open set true when start unload; clear when X1 true after Y1 false (or when no longer needed).

But state machine can set these.

Maybe easier: Use state to set Y1 directly. Let's enumerate states with parallel load:

State 0 INIT:
 first: total, furnace_recipe := D0, D30 set, Y10 true, state := 1.
 (could also if door already open? no)

State 1 OPEN_DOOR_LOAD:
 Y1 := TRUE;
 IF X2 THEN state := 2; END_IF;

State 2 LOAD:
 Y1 := TRUE;
 IF NOT load_recipe_stored THEN store D0-D4 into furnace vars; load_recipe_stored := TRUE; loading_active := TRUE; END_IF;
 IF X2 AND X0 AND INT_TO_DINT(D5)>0 AND NOT X3 AND NOT (X4 AND NOT X7) THEN Y3 := TRUE; ELSE Y3 := FALSE; END_IF;
 IF X3 THEN loading_active := FALSE; load_recipe_stored := FALSE; furnace_soak_ms := 0; furnace_hold_ms := 0; furnace_soak_complete := FALSE; state := 3; END_IF;

But if X3 true same scan as store? loading_active set true then X3 true? At first load, X3 false initially. After 5s, X3 true. Good. If X3 already true at entry (shouldn't), store? okay.

State 3 CLOSE_DOOR_LOAD:
 Y1 := FALSE; Y3 := FALSE;
 IF X1 THEN state := 4; END_IF;

State 4 ARM_TO_FURNACE:
 Y4 := TRUE;
 IF X4 THEN state := 5; END_IF;
 (Y7 false)

State 5 SOAK:
 Y1 := FALSE; Y4? maybe false. Keep Y4? At station, all false.
 IF X3 AND X1 AND ABS(... ) <= 60 THEN soak_ms +=10; END_IF;
 IF X3 AND soak_ms >= target THEN soak_complete := TRUE; END_IF;
 IF X3 AND soak_complete AND NOT unload_door_open THEN
    IF X3 AND soak_complete AND (tank_ready OR hold_ms >= hold_target) AND X4 THEN
       unload_door_open := TRUE;
       arm_recipe := furnace_recipe; arm_immersion_target := furnace_immersion_target; arm_quench_delay_target := furnace_quench_delay_target; arm_quench_delay_ms := 0;
       state := 6;
    ELSE
       hold_ms +=10? We can increment here.
    END_IF;
 END_IF;
 But need hold_ms increment before start. Use:
 IF X3 AND soak_complete AND NOT unload_door_open THEN
   furnace_hold_ms += 10;
   IF (tank_ready OR furnace_hold_ms >= furnace_hold_target) AND X4 THEN start; END_IF;
 END_IF;
 But if tank_ready false and hold_target reached, start. Good.
 Need tank_ready: X10 AND X11 AND D12 <= 4000. But D12 maybe not ready. Use function.
 Also ensure quench delay target >0. Not needed.

State 6 OPEN_DOOR_UNLOAD:
 Y1 := TRUE; unload_door_open := TRUE;
 IF X2 THEN state := 7; END_IF;

State 7 PICK:
 Y1 := TRUE; unload_door_open := TRUE; Y7 := TRUE;
 IF X7 THEN state := 8; END_IF;
 (Could also require X3 false? X7 true enough. But if X7 true prematurely? no.)

State 8 AFTER_PICK (arm to tank, optional load next):
 Y7 := TRUE;
 Y5 := TRUE; // move to tank
 // start loading next if not last and not already loading
 IF NOT loading_active THEN
   IF INT_TO_DINT(D5) > 0 AND X0 AND X2 AND NOT X3 AND NOT (X4 AND NOT X7) THEN
      // store next recipe
      IF NOT load_recipe_stored THEN store D0-D4 into furnace vars; load_recipe_stored := TRUE; END_IF;
      loading_active := TRUE;
   END_IF;
 END_IF;
 IF loading_active THEN
   Y1 := TRUE; unload_door_open := TRUE;
   IF X2 AND X0 AND INT_TO_DINT(D5)>0 AND NOT X3 AND NOT (X4 AND NOT X7) THEN Y3 := TRUE; ELSE Y3 := FALSE; END_IF;
   IF X3 THEN loading_active := FALSE; load_recipe_stored := FALSE; furnace_soak_ms := 0; furnace_hold_ms := 0; furnace_soak_complete := FALSE; END_IF;
 ELSE
   // no next load; can close door once arm not at furnace
   IF NOT X4 THEN Y1 := FALSE; ELSE Y1 := TRUE; END_IF;
   // But if no next and X4 false, set unload_door_open false? We'll let door close logic.
 END_IF;
 // Wait for arm at tank X5. If no next and X5 true, transition. If next, we can transition to TANK state even if loading_active still true? Yes, arm at tank; loading may continue. So IF X5 THEN state := 9; END_IF;
 // But if X5 true and loading_active true, door remains open in state 9 until load complete.

State 9 TANK_LOWER (current basket at tank; possible load in progress):
 Y7 := TRUE;
 // Continue load if active
 IF loading_active THEN
   Y1 := TRUE; unload_door_open := TRUE;
   IF X2 AND X0 AND INT_TO_DINT(D5)>0 AND NOT X3 AND NOT (X4 AND NOT X7) THEN Y3 := TRUE; ELSE Y3 := FALSE; END_IF;
   IF X3 THEN loading_active := FALSE; load_recipe_stored := FALSE; furnace_soak_ms := 0; furnace_hold_ms := 0; furnace_soak_complete := FALSE; END_IF;
 ELSE
   // door close safe if arm not at furnace (X4 false)
   IF NOT X4 THEN Y1 := FALSE; END_IF;
 END_IF;
 // If door should close, also clear unload_door_open when X1? We'll have global door close? Maybe set unload_door_open := FALSE when Y1 false and X1. But in this state, if loading_active false and X4 false, Y1 false. Once X1 true, can clear. But not necessary if Y1 false.
 // Lower current basket: require tank_ready and X5 and X7 and NOT X8? Also quench delay. Set Y8 true.
 IF X5 AND X7 AND tank_ready AND (arm_quench_delay_ms < arm_quench_delay_target?) Actually should not exceed; but if already close, still lower. We need start lower. Set Y8 := TRUE.
 IF X8 THEN state := 10; END_IF;

But arm_quench_delay_ms should accumulate from door start to X8. We can globally increment in states where unload active and not X8. We'll do at end of program: IF unload_door_open AND NOT X8 THEN arm_quench_delay_ms += 10; END_IF; But after immersion, unload_door_open may false? Quench delay only until X8; if X8 true stop. For next basket reset at door start. Good. But if door_open for load, arm_quench_delay not relevant. Use door_started_for_current? unload_door_open true during unload; after X8, we can stop. But if we keep unload_door_open true until door closed, arm_quench_delay would keep incrementing after X8 if condition NOT X8 false, okay. If X8 false again? X8 remains true during immersion; after raise X8 false. We don't want quench delay increment after raise for same basket. Need a flag immersion_started. Use quench_delay_active TRUE from door start until X8 true. Set false when X8 true. Then increment if quench_delay_active. Reset at door start. Good.

State 9 also if tank not ready: wait. But if wait too long, quench delay may exceed. Conditions guarantee ready. If not ready, hold.

State 10 IMMERSE:
 Y7 := TRUE; Y8 := TRUE; Y10 := TRUE;
 // door close: if not loading_active and not X4, Y1 false; else true. loading_active likely false by now.
 IF NOT loading_active AND NOT X4 THEN Y1 := FALSE; END_IF;
 immersion_ms += 10; // while X8 true. Could guard X8.
 IF X8 AND immersion_ms >= arm_immersion_target THEN Y8 := FALSE; state := 11; END_IF;

But if X8 false unexpectedly, maybe reset? Not needed.

State 11 RAISE:
 Y7 := TRUE; Y8 := FALSE;
 IF NOT loading_active AND NOT X4 THEN Y1 := FALSE; END_IF;
 IF X7 AND NOT X8 THEN state := 12; END_IF;

State 12 ARM_TO_EXIT:
 Y7 := TRUE; Y6 := TRUE;
 // Y1 should be false (door closed). Ensure if X1? Y1 false.
 IF X6 THEN state := 13; END_IF;

State 13 EXIT_WAIT (at exit):
 Y7 := TRUE;
 IF X6 AND NOT X9 THEN Y7 := FALSE; state := 14; END_IF;
 // If X9 true, wait holding.
But if X6 false? state only after X6. okay.

State 14 PLACE:
 Y7 := FALSE;
 IF X9 THEN processed_count := processed_count + 1; state := 15; END_IF;
 (Maybe also require X7 false? X9 enough.)

State 15 ARM_TO_TANK_AFTER_EXIT:
 Y6? false. Y5 := TRUE;
 IF X5 THEN
    IF processed_count >= total_baskets THEN state := 17; ELSE state := 1? END_IF;
 END_IF;
 // Need if no more, wait for exit clear in state 17.

State 16 maybe OPEN_DOOR_LOAD already state 1.

State 17 WAIT_DONE:
 // all baskets placed, but need downstream took last (X9 false)
 IF NOT X9 THEN state := 18; END_IF;
 // Could move arm? It is at tank.

State 18 DONE:
 // all outputs false except Y10? Maybe keep Y10 true? Completion after exit clear; no safety issue. D30 maybe recipe. We can keep.
 END_IF

Need ensure state 15 after last doesn't start state 1 open door load when D5=0. Use processed_count >= total. Good.

Need check D5/processed counts with parallel load. Suppose total=1. INIT total=1. State1 open, state2 load store furnace, D5=1, Y3. X3 true, D5 becomes 0, state3 close, state4 arm to furnace, state5 soak. At pick, state7. State8 AFTER_PICK: loading_active false, D5=0 so no load. Y5 to tank. When X5, state9 lower. After place processed_count=1, state15 to tank, state17 wait X9 false, done. Good.

Total=3. After first load D5=2. After pick state8: D5=2, X0 true, X2 true, X3 false, arm X4 true X7 true (holding), interlock NOT (X4 AND NOT X7) true. Start loading_active true, store D0-D4 (second basket) into furnace vars. Y5 to tank. Loading takes 5s. Arm travel 4-8. If arm arrives before load, state9 with loading_active true, Y1 true, Y3 true until X3. Door open. Lower current if tank ready. If load completes before lower, Y3 false, X3 true, furnace_soak reset. Door can close when X4 false (arm at tank). If load completes after lower started, door closes during lower. Good.
When current place processed=1. State15 arm to tank, then state1 open door load. D5 currently 1 (third). Good. But wait: We loaded second basket during first quench. So after first place, furnace has second basket soaking maybe. D5=1. Arm at tank. State1 opens door? But furnace is not empty (second basket inside)! We cannot open door for load! Ah! Major issue. We loaded next basket while current being quenched. After current place, furnace already contains next basket, maybe soaking. We should not open door for another load. The sequence should proceed to unload the next basket after its soak, not load again. Our state machine after place always goes to ARM_TO_TANK_AFTER_EXIT then state1 OPEN_DOOR_LOAD, which is wrong if furnace already has a basket.

We need track whether furnace has a basket to soak (X3 true) or is empty. After place, if X3 true (next loaded), we should move arm to furnace (not load) and wait soak. If X3 false and D5>0, we need load. But with our optimized overlap, after pick we load next, so X3 true by the time current is placed (loading 5s, current quench >60s). So after place, furnace has next basket. Arm should go to furnace for soak. But wait: The arm after place moves to tank; for soak, it needs to be at furnace at end. It can move from tank to furnace while door closed. So state after exit should be: move arm to furnace if X3 true; else move to tank/open door load if X3 false and D5>0; else done.

But during soak of second basket, the tank may still be cooling from first. That's okay. The arm at furnace waiting. When second soak complete, tank may be ready. Then unload second, and load third during second quench. So pipeline: load next during current quench, soak next while tank cools, unload next when ready. Good.

Thus state machine needs handle pipeline stages: We can have at most one basket in furnace, one in arm/tank/exit. After placing current, if X3 true, go to ARM_TO_FURNACE (for soaking) not load. If X3 false, load next.

But what if load next did not complete before current place? It should complete quickly (5s) and current quench >=60s, so X3 true. But robustly handle X3 false.

Also during soak state, we assume arm at furnace. After moving arm to furnace following a loaded next, yes.

Need adjust states:
- State 4 ARM_TO_FURNACE used after load complete and after place if furnace has basket.
- State 15 ARM_TO_TANK_AFTER_EXIT maybe not always to tank. After place, we can move arm to tank first? The arm at exit. If furnace has next basket, we need arm at furnace for unload. It can travel exit->tank (4-8) then tank->furnace (4-8) total 8-16. Or can it travel directly exit->furnace? Arm runs along furnace(0), tank(1), exit(2); Y4/Y5/Y6 send to stations, 4-8s between neighbouring stations. Exactly one at a time. It probably must move via tank, not direct. We can command Y5 to tank, then Y4 to furnace. Or maybe Y4 from exit to furnace travels through tank automatically? It says 4 to 8 s between neighbouring stations; likely command to destination, travel time proportional? But "Y4/Y5/Y6 send it to the furnace / tank / exit (exactly one at a time), 4 to 8 s between neighbouring stations." Could command non-neighbouring? It says send it to stations; maybe it travels along, time between neighbouring. But to be safe, move step by step? The arm can be at exit, to furnace: need pass tank. If we set Y4, plant may move along to furnace taking 8-16? But "4 to 8 s between neighbouring stations" not explicit total. It might allow direct. But state machine can step: exit->tank->furnace. However if furnace has next basket and we need arm at furnace, stepping through tank adds time. Could direct be faster? Unknown. The plant may interpret Y4 as command to furnace regardless of distance, travel time maybe 4-8 per station? It says 4 to 8 s between neighbouring stations. It might move at constant speed, so direct 2 stations = 8-16. But output Y4 sends it to furnace. We can use Y4 from exit to furnace; it will arrive after maybe 8-16. But our state waiting X4. That's okay. But "exactly one at a time" only one command. It might not require intermediate X5. But if it passes through tank, X5 may briefly true. If we wait X4, fine. Could there be issue if command Y4 while at exit, passes tank; no. Simpler: after place, if X3 true, state ARM_TO_FURNACE (Y4) directly. If X3 false and need load, state ARM_TO_TANK (Y5) then open door load? But loader requires arm not at furnace; tank or exit? It must not be empty at furnace; exit okay? But to load, door open; arm can be at exit? The arm is along path; if at exit, not at furnace, loader can push. But for next quench, arm should be at furnace at soak end. If we load from exit without moving to tank, after load complete need arm to furnace. It can move from exit to furnace direct maybe. But door open for load; if arm at exit, okay. However after load, door close, arm travel to furnace. Could save moving to tank first. But initial state expects arm at tank. The spec says arm starts at tank, but not required. For loading, only interlock arm not empty at furnace. It can be at exit. But if we command Y4 from exit to furnace after door close, direct. Might be okay. But to be safe with plant model, use stepwise to tank then furnace? The phrase "4 to 8 s between neighbouring stations" suggests motion commands to neighbouring? It says Y4/Y5/Y6 send it to the furnace / tank / exit (exactly one at a time). It doesn't say only neighboring commands. But "4 to 8 s between neighbouring stations" might just specify travel time if moving to adjacent; if non-adjacent, sum? The verifier likely models position and command; if command to non-adjacent, maybe moves stepwise? Not sure. Safer to only command to adjacent station? But from exit to furnace non-adjacent. We can move exit->tank (Y5), wait X5, then tank->furnace (Y4), wait X4. This is definitely valid. It adds time but maybe okay? Time limit tight. But if direct allowed and faster, stepwise might be slower but still maybe within limit? Need consider. The optimal reference "keeps furnace busy while tank recovers" likely uses direct? The arm must go exit->tank->furnace anyway for next unload; that's two moves 8-16s. During that, furnace door closed (if next loaded) and soak can count? Soak counts while door closed and temp in band. Arm movement doesn't affect soak. So extra time not critical except if hold? Next soak may not be complete yet; waiting at furnace okay. If soak already complete before arm arrives, hold timer starts and door must open within hold. Hold 60-150s, arm from exit to furnace 8-16s, fine. So stepwise okay.

But after pick, arm moves furnace->tank (one move). After place, if next loaded, arm at exit. It can move exit->tank->furnace while next soaks. Good. If no next loaded but need load, after place arm at exit. We could move exit->tank, then open door load from tank. That's okay.

However, if we use state ARM_TO_FURNACE after place and X3 true, we might command Y4 directly from exit. If plant only allows neighboring, it may not move? To be safe, implement a generic move_to_furnace that steps via tank if not adjacent. But state machine complexity. We can create helper logic? No user functions. We can use states:
- MOVE_TO_TANK: Y5 true; if X5 -> next.
- MOVE_TO_FURNACE: Y4 true; if X4 -> next.
- MOVE_TO_EXIT: Y6 true; if X6 -> next.
We can chain.

After place:
State 15 POST_PLACE:
 If processed_count >= total_baskets: maybe move to tank? For completion, can just wait X9 false? But arm at exit empty; does it block downstream? It might. Better move away. Move to tank first (Y5) then wait X9 false. State 16 MOVE_TO_TANK_POST.
 Else (more baskets): Need decide if furnace has basket X3 true. If X3 true, we need arm to furnace. We can move to tank then furnace. If X3 false and D5>0, need load: move to tank then open door load? Or could load from exit, but use tank.
 So state 15: Y5 true (move to tank) regardless? If X3 true, after X5 go to state 4 ARM_TO_FURNACE. If X3 false and D5>0, after X5 go to state 1 OPEN_DOOR_LOAD. If X3 false and D5=0 but processed<total? Should not, but go to state 17? Maybe.
 But moving to tank first before loading if X3 false adds 4-8s. Could load from exit to save, but tank move maybe okay? Time limit? The reference likely loads immediately after pick, so X3 true after place; no issue. For cases where load didn't happen (shouldn't), extra move maybe still okay? Conditions small. But to be robust and fast, maybe after place if X3 false and D5>0, we could open door and load from exit without moving to tank. But then after load, arm at exit needs to furnace; can move exit->tank->furnace or direct. Loader requires arm not empty at furnace; exit okay. Door open at furnace while arm at exit; fine. But is there any interlock "arm must not stand empty-handed at the furnace" only. So we can load from exit. However the arm path between furnace and exit includes tank; if arm at exit, it's not in doorway. So safe. This could save 4-8s. But if we command Y4 to furnace after load, plant may allow direct? If not, we can step via tank. But during door closed, moving via tank. Could be okay. Simpler to always move to tank after place to have known state. Time limit maybe tight but pipeline likely dominates soak. The extra 4-8s after place before next unload might be okay? Soak 150-420; hold 60-150; tank cooling. But time limit set from program that keeps furnace busy; adding 4-8 per cycle maybe small compared to soak. However quench delay tight not affected.

Need consider tank cooling: After current quench, water temp high. Next unload can occur only when water <=40. Soak next occurs while tank cools. The arm position at furnace before soak complete. If after place we spend 8-16s moving arm to furnace, next soak may be in progress; okay. If next soak completes before arm arrives, hold starts; arm arrives within hold. Good.

Thus post-place move to tank then furnace is safe.

But what about first cycle: after load, arm at tank, state4 arm to furnace. Good.

Need state 8 AFTER_PICK: It starts loading next and moves arm to tank. If loading next completes, furnace has next basket. While current immersed, next soaks. Good.

Need state 9 TANK_LOWER: If load next active, continue. If load next complete, door close. Soak next starts. Good.

Now state after place:
State 15 POST_PLACE:
 // arm at exit, Y7 false.
 // If more baskets:
 IF processed_count < total_baskets THEN
    Y5 := TRUE; // move to tank
    IF X5 THEN
       IF X3 THEN state := 4; // arm to furnace for soak
       ELSIF INT_TO_DINT(D5) > 0 THEN state := 1; // open door load
       ELSE state := 17; END_IF;
    END_IF;
 ELSE
    Y5 := TRUE;
    IF X5 THEN state := 17; END_IF;
 END_IF;

But if X3 true and we go state4 ARM_TO_FURNACE, from tank to furnace. Good.
If X3 false and D5>0, state1 OPEN_DOOR_LOAD: door closed? It should be closed after previous cycle. Arm at tank. Good.
If last, state17 wait X9 false. Arm at tank.

Potential issue: In state15, Y5 true while at exit. If X5 true already? It isn't. When X5 true, state changes. But in same scan we set Y5 true and if X5 (false). Next scans. Good.

Need ensure Y6 false in state15 (default). Good.

Now door close logic in states 9/10/11: We need set Y1 false when safe. We can use a common block:
// Door command defaults false. Set true in states that require open.
But for parallel load, we need keep open while loading_active. Also unload_door_open flag maybe.

Let's implement output logic with flags to reduce duplication.

Variables:
load_active : BOOL
load_recipe_stored : BOOL
unload_active : BOOL (door opened for unload and not yet closed)
quench_delay_active : BOOL

At start of program after defaults:
Y10 := TRUE;
D30 := ...

// Determine door open command:
Y1 := FALSE;
IF state = 1 OR state = 2 THEN Y1 := TRUE; END_IF; // load door
IF unload_active THEN Y1 := TRUE; END_IF;
// Close unload_active when door closed and not loading_active? Actually if loading_active, unload_active may true. We can clear unload_active when X1 AND NOT loading_active? But if door is closed while loading_active? Should not. For no next, after pick arm at tank, we set Y1 false by not unload_active? Need clear.
IF unload_active AND X1 AND NOT loading_active THEN unload_active := FALSE; END_IF;
But if loading_active true and X3 true, door still open; unload_active true. When loading_active becomes false, if X4 false (arm at tank), Y1 false next scan, then X1, clear.

However if we use state to set Y1 true for states 6/7/8? We can set unload_active true in OPEN_DOOR_UNLOAD and keep until cleared. Then no need state-specific. In state 8/9, if unload_active true, Y1 true. It clears when X1 and not loading. Good. For no next, after arm at tank, X1 false until door closes; once closed, clear.

But what if we want to close door earlier when no next and X4 false? Since Y1 = unload_active. To close, we need set unload_active false. We can clear it when NOT loading_active AND NOT X4 AND X3? Wait for no next, X3 false, X4 false after arm at tank. We can clear unload_active when NOT loading_active AND NOT X4 (arm not at furnace) regardless X1? But Y1 should stay true until door physically closes; if we clear unload_active, Y1 false, door starts closing. That's what we want when arm not at furnace. So clear command when safe: NOT loading_active AND NOT X4. But what if door already closed in SOAK? unload_active false. Good. In state 8 after pick, if no next, X4 true while arm at furnace; cannot clear. Once X5 true, X4 false, clear -> door closes. If next, loading_active true until X3; even if X4 false, cannot close because loading. Once X3 true and loading_active false, X4 false (arm at tank), clear -> door closes. Good.
So global:
IF unload_active AND NOT loading_active AND NOT X4 THEN unload_active := FALSE; END_IF;
Then Y1 = state1/2 OR unload_active.
But if door is already closed and X4 false, unload_active false. Good.
Need ensure not clearing unload_active during SOAK? It is false.

What about first load door: state1/2 Y1 true. When X3 true state3, state1/2 false, unload_active false, Y1 false. Good.

Potential issue: In state OPEN_DOOR_UNLOAD, we set unload_active := TRUE. But global clear condition might immediately clear if NOT loading_active AND NOT X4. At that moment X4 true (arm at furnace), so no. In state PICK X4 true. In state8 after pick, if next loading_active true, no clear until load done; if no next, X4 true until arm leaves. Good.

Need set unload_active true only once. In state6: unload_active := TRUE; copy arm vars; quench_delay_active := TRUE. State7 maybe not set.

Quench delay active: Set true at door start (state6). Clear when X8 true (state9 transition or global). Increment while quench_delay_active. Use:
IF quench_delay_active THEN arm_quench_delay_ms := arm_quench_delay_ms + 10; IF X8 THEN quench_delay_active := FALSE; END_IF; END_IF;
But if X8 true before state9? It becomes true during lower. Good.

Need tank_ready condition: X10 AND X11 AND D12 <= 4000. But D12 INT. Use IF X10 AND X11 AND D12 <= 4000. If D12 is DINT, okay. To be safe convert: INT_TO_DINT(D12) <= 4000. But D12 maybe INT. Use D12 <= 4000.

Need soak temp band: Use D10. If D10 INT, convert. We'll define a function? No user functions. Inline:
furnace_temp_dev := ABS(INT_TO_DINT(D10) - INT_TO_DINT(furnace_recipe) * 10);
IF X3 AND X1 AND furnace_temp_dev <= 60 THEN ...
Need DINT variable furnace_temp_dev.

Need hold target: furnace_hold_target := INT_TO_DINT(furnace_hold_s) * 1000. But store as DINT directly.
At load store:
furnace_recipe := D0; // INT
furnace_soak_target := INT_TO_DINT(D1) * 1000;
furnace_hold_target := INT_TO_DINT(D2? Wait D2 is max quench delay, D3 max hold, D4 immersion. Map: D0 temp, D1 soak, D2 max quench delay, D3 max hold, D4 immersion. So:
furnace_quench_delay_target := INT_TO_DINT(D2) * 1000;
furnace_hold_target := INT_TO_DINT(D3) * 1000;
furnace_immersion_target := INT_TO_DINT(D4) * 1000;
arm copy at unload: arm_quench_delay_target := furnace_quench_delay_target; arm_immersion_target := furnace_immersion_target.
Need variable names.

But note: D2 max quench delay, D3 max hold. In conditions: max quench delay 15-25, max hold 60-150. Good.

Need total_baskets from D5 first scan. D5 INT. But D5 changes. Use DINT total_baskets := INT_TO_DINT(D5). processed_count DINT.

Need processed_count increment only once per basket. In PLACE, when X9 true. But X9 may be true before? We wait NOT X9 before setting Y7 false. After set, X9 true. processed_count increment. If X9 true persists, state transitions. Good. But if X9 becomes false (downstream) before we transition? Placement takes 1.5s, downstream takes 20-60s, so no. But robust: If X9 false after Y7 off? Maybe not. Could use a flag placing_complete. Simpler: In state EXIT_SET, when X9 true, increment and transition. If X9 false (shouldn't), wait.

Need ensure Y7 off at exit only if exit free. State EXIT_WAIT: if X6 AND NOT X9 then Y7 false state PLACE. But if X9 false and Y7 false for one scan before transition? In same scan we set Y7 false and state PLACE. Output Y7 false read by plant, starts setting down. Good. In PLACE state, Y7 false default.

Need X7 after Y7 off: It may become false. We don't wait.

Potential issue: At exit, if X9 false but downstream not ready? X9 false means free. Good.

Need arm movement commands exactly one at a time. Default Y4=Y5=Y6=false. In states set one. But in state8 AFTER_PICK, we set Y5 true. If loading_active and Y3 true, okay. In state9, no arm command (at tank). In state12, Y6 true. In state15, Y5 true. In state4, Y4 true. Good.

Need ensure not command arm movement while lowering/raising/placing. States separate. In state9 Y5 false. In state11 Y6 false. In state14 Y6 false.

Need ensure not lower away from tank: state9 X5 true. But if X5 false due signal? We can guard Y8 only if X5. In state9, set Y8 := X5 AND X7 AND tank_ready. If X5 false, no. But state should be at tank.

Need ensure Y8 off only at tank: state11 X5 likely true. Set Y8 false. If X5 false? no basket? But state after immersion. Could guard.

Need ensure pick only with door fully open: state7 X2 true. We set Y7 true only if X2? State7 entered when X2. But if X2 drops? door should stay open. Could set Y7 := X2 AND X3 AND X4. But during pick X3 may false. Use Y7 := TRUE. Add guard: IF X2 AND X4 AND NOT X7 THEN Y7 := TRUE; ELSE Y7 := FALSE? But if X7 true, transition. If X2 false unexpectedly, maybe stop? Not needed. But safety: never pick if door not open. We can in state7: IF X2 AND X4 AND X3 AND NOT X7 THEN Y7 := TRUE; ELSE Y7 := FALSE; END_IF; If X7 true state8. However if X3 goes false during pick, condition X3 false would set Y7 false prematurely, interrupt pick. So don't require X3 in state7 after start. At entry, X3 true. During pick, X3 may remain true until out? It says switching Y7 on pulls basket out (3s); X3 = basket in furnace. It may stay true until pulled out, then false. If we require X3, when it goes false before X7? Maybe at same time. To be safe, in state7 keep Y7 true regardless, because started valid. But add initial guard not needed. State7 entered only X2.

Similarly Y3 loading: during load, X0/D5 might change? D5 decrements after complete. If we require D5>0, when X3 true D5 maybe 0; but we need Y3 true until complete. If we set Y3 := X2 AND X0 AND D5>0 AND NOT X3... then on scan when X3 true, Y3 false; okay. But if D5 changes before X3? It should change with X3. Use loading_active flag to keep Y3 true regardless of D5? Safer: In state2/8/9, if loading_active, set Y3 := TRUE (assuming started valid) until X3. But need not start if conditions invalid. Once started, keep. So:
IF loading_active THEN
  Y3 := TRUE;
  IF X3 THEN loading_active := FALSE; ... END_IF;
ELSIF state=2 OR (state=8 AND ...) THEN
  // start loading_active
