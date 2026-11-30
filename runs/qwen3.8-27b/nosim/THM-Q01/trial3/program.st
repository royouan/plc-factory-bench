We need answer user's request: write complete IEC 61131-3 ST program in one code block. Need analyze thoroughly. Need produce final only code block? User: Answer with whole program in one ```st code block. No parts later. Need ensure program correct under constraints. Let's reason deeply.

We need PLC for heat treat cell. No compiler/simulator. Need deterministic sequence. I/O as given. Devices no declaration: Xn inputs read-only BOOL, Yn outputs BOOL, Mn internal bits, Dn data registers DINT. Outputs and registers keep value. Everything starts FALSE/0.
Supported syntax: PROGRAM... optional, VAR blocks with types and arrays init, FBs TON, TOF, TP, R_TRIG, F_TRIG, CTU, CTD, CTUD, SR, RS call with named inputs and read .Q .ET .CV, IF/ELSIF/ELSE, CASE lists/ranges, FOR, WHILE, REPEAT, EXIT, RETURN, operators, TIME literals, conversions. User-defined functions/FBs not supported. Need one file /app/program.st, executed once per scan 10 ms.

Need implement state machine, timers. Need meet specs.

Let's parse process:
- Baskets same recipe temp D0, soak D1, max quench delay D2, max hold after soak D3, immersion D4. D5 count not yet loaded incl presented.
- Initial: furnace at recipe temp door closed, arm at tank, tank full 27C circulation off, D30 reads 0. Write setpoint first scan.
- Loader presents next basket X0 with recipe D0-D4. Y3 pushes presented basket into furnace when furnace empty; door fully open; arm must not stand empty-handed at furnace. Loading takes 5 s; X3 = basket in furnace. D5 counts baskets not yet loaded including presented. D0-D4 then show next basket, so keep values of basket loaded.

Thus sequence per basket:
Need load presented basket into furnace (only if furnace empty, door open, arm not empty at furnace). Loading likely automatic 5s from Y3 on? Y3 out load; if X3 becomes true after 5s. Need capture recipe before D0-D4 update. At load start, store D0-D4 to registers for current loaded basket. Also store count? D5 decremented by plant after load? It says D5 counts baskets not yet loaded, including presented. When load, D5 maybe decrements? Need not rely? We can store remaining? The plant says D0-D4 then show next basket. Likely after X3 goes true? Or when Y3 completes? It says Loading takes 5 s; X3 = basket in furnace. D5 counts baskets not yet loaded, including the presented one. D0 to D4 then show the next basket, so keep the values of the basket you loaded. This suggests when load starts/completes, D0-D4 update to next. Need capture at Y3 start. Also D5 maybe decremented when loaded. For completion, need track baskets processed? D5 input may become 0 after last loaded? It says including presented one. If D5=1 last, after loaded maybe 0. We need continue processing current basket even if D5 becomes 0. Could use our internal counter total? We know D5 initial maybe N. At start if X0 true and D5>0. We can set baskets_loaded? But D5 can be read. Use internal N? Store initial D5? But D5 is input, not output? D5 input INT read-only? Table says in INT. We can read but not write. Need know when all quenched and taken downstream. Can use internal count of baskets loaded and quenched/exit clear? If initial D5 available first scan. But initial X0? At start loader presents next basket? It says Every basket of a run has same recipe... At start... D30 reads 0: write set-point in first scan. It doesn't explicitly say X0 true at first scan, but loader presents next basket X0. Likely yes, D5 >0. We can if X0 and D5>0 store recipe and total := D5. But if D5 updates? We can keep internal total_baskets := D5 when first load start. Or if no load yet and X0 true. Since all same recipe, we can use first D0. For completion, need all baskets quenched and taken downstream from exit. Completion condition likely checked by plant when exit clear and all processed. We can just continue state machine until no baskets left: no presented (X0 false or D5=0) and no basket in furnace/arm/exit? Need detect all downstream taken. X9 exit occupied false when taken. We need know if current loaded but not yet loaded? Use count. Since D5 input maybe reliable: D5 not yet loaded including presented. If D5=0 and no current in cell? But D5 updates after loaded; if last loaded, D5=0 while current still inside. Need internal current_basket_remaining? We can count loaded_total from D5 initial, processed_done count. Or use D5 and internal loaded? Let's design robust.

At any time, there is at most one basket in cell? Furnace holds one, arm one, exit one. Loader presents next only when current loaded? D0-D4 show presented; after loading, next presented. So no overlap except presented outside. We can track state machine with one basket at a time in cell (load -> soak -> pick -> quench -> exit). Completion when all N baskets done and exit clear. Need know N. We can set N when first X0 and D5>0: N:=D5. But if D5 initially maybe N. Also if start with no X0? But spec says loader presents? Could wait. If D5 input might be 0? no.

Alternative completion: after last basket, D5=0 and X0 false. But current loaded still not reflected. Could maintain remaining_in_cell? Use state. Simpler: maintain baskets_loaded count internal incremented each load; baskets_completed count internal incremented when basket set down at exit? Wait completion requires downstream takes it from exit after 20-60s, so set down is not completion; exit must clear. Could increment completed when X9 goes false after we have placed last? Need know last. Or wait until X9 false and no active basket and D5=0/X0 false.

Since all baskets same recipe, we can store current recipe. For timing, need per basket:
- Soak timer: counts only while door fully closed and furnace temp within 6 C of recipe temp. Not reset outside band. Must not leave before soak complete.
- Hold: once soak complete, door must start to open for that basket within max hold D3. So after soak complete while basket inside and door closed, timer running (probably regardless temp? "Longer at temperature spoils" but spec says once soak complete, door must start to open within max hold. It may count always after soak complete? It says maximum hold after soak; likely from soak complete to door start. Could be while at temperature? But to be safe, count after soak complete continuously until door starts. If outside band? But if temp drifts, still hold violation? Spec: once its soak is complete, the door must start to open for that basket within basket's max hold time. It doesn't condition on temp. So count always.
- Quench delay: from moment door starts to open for a soaked basket until fully immersed <= D2. Need start timer when door starts open (Y1 rising? or door not closed? It says door starts to open. Y1 on opens; 3-6s travel. So start at Y1 rising from closed? Door fully closed before; we set Y1 true. Start when we command open (or when X1 false?). Use when Y1 rises while X3 true and soak complete. Must finish by X8 true. D2 15-25 s; door 3-6 + arm travel? Arm at furnace? For pick: Need arm at furnace, door open, basket inside, grip on pulls out 3s. Then arm carries to tank (4-8s) while holding raised, lowers 2-4s. Total from door start to immersion: door open 3-6 + pick 3 + travel to tank 4-8 + lower 2-4 = 12-21s worst. D2 min 15. "always enough for the arm and door if the arm and the tank are ready before the door opens". So we must ensure arm is at furnace and tank ready before door opens? Actually if arm at tank initially, door can't open for quench until arm at furnace. Need schedule to minimize delay. After load, arm maybe at furnace? Let's sequence.

Initial arm at tank. Need first basket load: door open, arm not at furnace empty. So move arm? Initial at tank, to load door open, arm not at furnace empty (standing there holding just pulled is fine). If arm at tank, fine. But for first soak, after loading, arm may be at tank? Need arm to move to furnace for pick before door open? The arm can be at furnace while basket soaking? It can stand at furnace empty? Safety says never let loader push into door not fully open or into arm standing empty at furnace. While door closed for soak, arm can be at furnace? Is that allowed? "The arm must not stand empty-handed at the furnace (it would be in the doorway; standing there holding a basket it has just pulled out is fine)." That's about loading. It says Y3 pushes presented basket into furnace when furnace empty; door fully open; and arm must not stand empty-handed at furnace. It implies arm should not be empty at furnace while door open loading. It can be empty at furnace when door closed? It would be in doorway? If door closed, doorway not an issue? But transfer arm runs along furnace/tank/exit; at furnace with door closed, probably can stand. Safety only says never let loader push into door not fully open or into arm standing empty at furnace. So while door closed, loader not pushing, okay. But might block door? Door opens/closes at furnace; arm at furnace maybe door can still close? If arm at furnace and door closes? Door fully closed X1 while arm at furnace? Is that possible? Arm at furnace station maybe outside doorway? Need not overthink. But to be safe, keep arm away from furnace while door closes/opening unless necessary? However to meet tight time, arm should be ready at furnace before door opens for pick, but if door opens from closed with arm at furnace, door must fully open before pick. Is door travel with arm at furnace allowed? It can open, X2 after 3-6s. Arm not moving. No safety listed against arm at furnace while door opens, except loader pushing into arm. So yes.

But after load, to have arm ready at furnace for pick, we need move arm to furnace after loading? At load time, door open, furnace empty before load, arm not at furnace empty. It could be at tank or exit. After loading completes (X3 true), door can close, arm can move to furnace (door closed). That takes 4-8s (tank->furnace). So arm ready after load+door close+travel. Soak likely 150-420s, plenty. Good.

For subsequent baskets: after quench and exit, need load next. Sequence maybe: after placing at exit, arm at exit, basket on exit; downstream takes after 20-60s. Meanwhile furnace heating/soaking next? Need load next basket into furnace while current in tank? But cell has one basket in tank being quenched and one in furnace? Yes furnace can hold next while previous in tank/exit. The arm is shared: after placing previous at exit, arm at exit. To load next, door open, furnace empty (if not already loaded?). Could we load next while previous still in tank? The furnace may be cold after previous removed; needs heat? Wait process: Baskets soaked in furnace, carried through door into tank. Furnace and tank share one transfer arm; tank needs time to cool after each quench. The furnace holds one basket. After pick, furnace empty. While basket in tank for immersion 60-120s, furnace can be heated for next basket. But to heat next, need load next basket into furnace. The loader can present next (D5). We can load next into furnace during previous quench, door open? But door open causes heat loss; loading cold basket drops temp. Need maybe load next after previous picked, furnace empty, while current in tank. Door open for load 3-6s, loading 5s, close. Furnace heating toward setpoint; charge drop 60-120. Soak timer for next counts only when door closed and temp within 6. This parallelism needed to keep furnace busy while tank recovers. So state machine must overlap: after pick current basket, start loading next into furnace if presented, while current arm goes to tank and quenches. Arm shared? Wait same arm. If arm picks current from furnace, it is carrying current. It cannot simultaneously load next into furnace because loader pushes with Y3, not arm? Loading does not require arm, but arm must not stand empty at furnace while door open. If arm is carrying current away from furnace, it's not at furnace, okay. The loader can push next basket into empty furnace while door open. So yes, while arm carrying current to tank, loader loads next into furnace. Door open during load; then closes. Furnace heats. So we can overlap.

Need manage door: after pick, door is open (since pick requires fully open). To load next, keep door open, Y3 load next (if X0 and D5? current D0-D4 already updated to next after previous loaded). Loading takes 5s. After X3 true (next loaded), close door. Arm meanwhile moving to tank, lowering, quench. Good.

But initial first basket: furnace already at temp, arm at tank. Need load first: door open, arm not at furnace. If arm at tank, okay. Y3 load 5s. After loaded, close door, start soak. Then move arm to furnace? Yes after door closed, arm tank->furnace. Soak runs.

Need manage tank circulation/chiller and water temp/level. Y10 on circulation and chiller. X11 running 4s after Y10. Initial circulation off, water 27. For each quench, at full immersion must level OK, circulation running, water <=40. Must stay fully immersed with circulation running for D4 before raise. Tank cools after each quench: water heated 8-25 C within few seconds; with circulation on chiller pulls down fixed 0.02-0.08 C/s, never below 27. Need ensure water <=40 before next immersion. Since chiller rate very slow (0.02-0.08 C/s), if water heats e.g. 25 to 52, need cool from 52 to 40 at 0.02-0.08 = 150-600s! That seems huge. Wait "chiller then pulls the water down at a fixed rate of 0.02 to 0.08 C/s (not given; it differs per condition), never below 27 C." That is extremely slow. But maybe water heating 8-25 within seconds, starting 27 => up to 52. To be <=40, need cool 12-25 C at 0.02-0.08 = 150-1250s. That would dominate. But maybe D12 in 0.1 C, chiller rate? Could be 0.02 to 0.08 C/s is 2 to 8 per 100s. Yes. Conditions time tight? That seems inconsistent. Maybe the water is kept at 27 by chiller when circulation on; a hot basket heats by 8-25 but chiller pulls down at 0.02-0.08? No, too slow. Could there be a typo? Maybe 0.02 to 0.08 C per scan? But says C/s. Need design to wait until water <=40 before immersion. Since verifier conditions maybe small N, time limit tight from a program that keeps furnace busy while tank recovers, little idling. If water recovery takes minutes, total time huge but maybe allowed? "Time limit is tight: it is set from a program that keeps the furnace busy while the tank recovers, with little room for idling." That implies tank recovery is significant and overlap furnace soak with tank cooling. Need program wait for water <=40 before quench, but keep furnace busy by soaking next basket. So yes, water cooldown may be long. Need not optimize beyond overlapping.

Need ensure water level OK: X10. Each quench drags out few percent; tank refills itself while Y10 on about 0.2%/s. X10 water level OK. If not OK, need wait with Y10 on until OK. Need maybe run Y10 continuously? If circulation off initial. To have X11 4s after Y10. If we turn Y10 on early, circulation running and chiller cooling. Should keep Y10 on from first quench onward, maybe always after start? But water level refill only while Y10 on. It can cool. Is there any downside? Circulation running when basket not immersed maybe okay. Chiller never below 27. We can turn Y10 on at first quench or earlier. To minimize delay, turn Y10 on as early as possible before first immersion so X11 ready. But if Y10 on while no basket in tank, water cools to 27. Fine. Could turn Y10 on in first scan? It says initial tank full 27 circulation off. If we turn on first scan, X11 after 4s, water remains 27. No problem. Then at first immersion, circulation running. It also refills. So set Y10 true from start? But "tank is full at 27 C with circulation off" maybe Y10 should be off initially? Outputs start false; can set true first scan. Is there safety? None. Could set Y10 TRUE after first load? Better set true first scan to have ready. But if water level OK X10 true initial. Fine. Need ensure at full immersion X11 true and X10 true and D12 <= 4000 (0.1 C -> 40C = 4000). If water temp high, wait at tank before lowering until OK. But quench delay from door start to full immersion <= D2. If water not ready, cannot start door until ready? But D2 only enough if tank ready before door opens. So we must gate door open for quench on tank ready (X10, X11, D12<=40C) and arm at furnace? Also arm at furnace ready. Thus schedule: after soak complete, wait until arm at furnace, tank ready, maybe exit? not for immersion. Then start door open. But hold max D3 from soak complete to door start. D3 60-150s; tank ready may take longer than D3? If water not ready, waiting would violate hold. But spec says D2 enough if arm and tank ready before door opens, not that tank will be ready. If tank not ready after soak complete, we have problem: cannot hold basket indefinitely. But conditions likely arranged so tank ready before hold expires? Or need load next? Let's analyze.

Tank cooldown after previous quench could be long (minutes). Next basket soak 150-420s. If we can load next immediately after pick and soak while tank cools, by time next soak complete tank may be ready. If cooldown longer than soak+travel, maybe not. But time limit tight from optimal program. We need maybe start next soak as soon as possible. The max hold 60-150 gives buffer after soak to wait for tank/arm. If tank not ready, fail. Conditions likely within ranges where optimal can pass. Need implement optimal overlap.

Could we quench same basket sooner to reduce water heat? No immersion time D4. We cannot lower earlier. We can maybe turn circulation/chiller on earlier. Already from start. Could we raise basket before immersion time? No. Could we wait before pick to allow water cool while first basket soaking? Yes. For first basket water 27 ready. For subsequent, water heats during previous immersion. After previous basket raised, water temp maybe 27+heat - cool during immersion. Then cooldown continues while next basket soaking. Need wait at tank before immersion if not ready; but quench delay from door start to immersion <= D2. If water not ready by door start, cannot open. Need wait before door start until water ready, but hold limits. Thus must ensure water ready before door start. If not, maybe can delay soak completion? No, once soak complete, hold starts. We could choose to not start door immediately even if ready to align? No benefit, reduces hold. So start door as soon as all quench preconditions (arm at furnace, tank ready, furnace empty? current basket inside, soak complete) are true.

What about furnace setpoint D30? Must write recipe temp. Must never exceed recipe temp by >10 while basket inside. Furnace controller heats toward setpoint with full power up to rate; cannot cool actively. Loading cold basket pulls down 60-120. Door open loses heat 1.7 C/s at 530. If setpoint too high, after door close heating may overshoot? It says heats toward set-point in D30 with full power, up to rate; cannot cool actively. Likely it reaches setpoint and stays, no overshoot? But maybe if door open heat loss, then close, heats. Need set D30 = recipe temperature (D0) not higher. Safety at most 600. Recipe 495-535. Setpoint 535. Fine. Could set lower? No soak requires within 6 of recipe. So D30 := recipe temp. But D0 is presented recipe; all same. Store recipe. First scan D30=0, write setpoint. If D0 available first scan? Probably. We can if D0>0 set D30:=D0. But if D0 input is INT in C, maybe 495-535. If not yet, wait? We can set D30 := current recipe once known. Need first scan write? Spec: D30 reads 0: write the set-point in your first scan. If D0 maybe not 0. Set D30 := D0 in first scan unconditionally? If D0=0 because not presented yet? But all baskets same; maybe D0 already recipe. To be safe, if D0 > 0 then D30 := D0; else maybe 0 until known. But spec says write first scan, so likely D0 valid. Could store recipe when first X0 or D5>0. But D30 can be written once recipe known. If D0 0 first scan, set 0? Would fail first scan? Maybe they require D30 = recipe first scan. Use D30 := D0 in first scan (even if 0?). If D0 valid, good. If not, can't know. I think D0 valid at start.

Need handle temperature units: D10 0.1 C, D12 0.1 C, D0 recipe C INT. D30 setpoint C INT. So temp in tenths: recipe*10. Within 6 C => within 60 tenths. Overheat max recipe+10 => (recipe+10)*10. Quench water <=40 C => 4000.

Timers: Use TON, etc. Scan 10ms. Need ensure scan finishes. No infinite loops. Use internal state enum INT? VAR blocks with INT constants? No const? Can use literals.

Need design robust state machine.

Inputs:
X0 loader presented
X1 door closed
X2 door open
X3 basket in furnace
X4 arm furnace
X5 arm tank
X6 arm exit
X7 holding raised
X8 fully immersed
X9 exit occupied
X10 water level OK
X11 circulation running
D0-D4 recipe presented
D5 baskets not yet loaded incl presented
D10 furnace temp
D12 water temp

Outputs:
Y1 door open
Y3 load
Y4 arm to furnace
Y5 arm to tank
Y6 arm to exit
Y7 grip
Y8 lower
Y10 circulation/chiller
D30 setpoint

Internal bits M, D. Need use only available D registers? D0-D5, D10, D12 inputs; D30 output. Other Dn are internal writable? It says D<n> data registers (DINT). Outputs and registers keep value. We can use D6, D7, etc. But D0-D5 and D10, D12 are inputs read-only? Likely read-only. D30 output writable. Other D registers writable. Need avoid overwriting inputs? Use D100+ for internal. But type DINT; we need store temperatures and times. Use D100 etc. M bits for flags/states? Could use D registers for state and timers. FB instances in VAR block? Need declare variables. In IEC 61131-3, function block instances need be declared in VAR block, e.g. tSoak: TON; trigOpen: R_TRIG; etc. We can call with named inputs. Need ensure supported. They say function blocks TON, TOF, TP, R_TRIG, F_TRIG, CTU, CTD, CTUD, SR, RS (call them with named inputs and read .Q, .ET, .CV). Need instantiate in VAR.

Can use VAR ... END_VAR with e.g. State: INT := 0; tSoak: TON; tDoor: TON; etc. But do FB instances retain state? Yes. Need reset as needed using IN:=FALSE. Use named inputs: tSoak(IN:=..., PT:=T#...); read tSoak.Q. In ST, call syntax: tSoak(IN:=soakEnable, PT:=T#...); or tSoak(IN:=..., PT:=...). Need reset by IN false. For one-shot timers maybe use R_TRIG.

Need know if PT can be TIME variable or literal. It accepts TIME; can pass variable? Probably yes. But D registers DINT; need convert to TIME? We have soak time in seconds INT. Need PT = seconds to TIME. IEC TIME literal; conversion INT_TO_TIME? Not listed conversions generic <type>_TO_<type>. Can use INT_TO_TIME? IEC supports TIME_TO_DINT and DINT_TO_TIME? Maybe. Supported conversions: `<type>_TO_<type>`. Could use INT_TO_TIME? But TIME is type. Need create TIME from DINT seconds. There is DINT_TO_TIME maybe. Or can use T#1s * DINT? TIME multiplication by INT? Operators arithmetic maybe support TIME*INT? In IEC 61131-3, TIME * INT returns TIME? I think yes. But supported operators include arithmetic; likely TIME operations. To be safe, use DINT_TO_TIME(DINT(sec)) * T#1s? Actually DINT_TO_TIME returns TIME with value in nanoseconds? In IEC, DINT_TO_TIME(x) interprets x as nanoseconds? IEC 61131-3 numeric to TIME: TIME_TO_INT returns? Need caution. Better use TIME literal multiplication: PT := T#1s * DINT(sec). Is TIME*INT allowed? Likely. Or use INT_TO_TIME? Let's think. In IEC 61131-3, TIME is a numeric type based on LINT nanoseconds. Conversions: DINT_TO_TIME converts DINT to TIME with value in nanoseconds? Actually standard: TIME_TO_DINT returns value in nanoseconds? No, TIME_TO_TIME? The conversion functions between numeric types convert value, e.g., DINT_TO_TIME(5) gives T#5ns? I think yes, because TIME is numeric. So DINT_TO_TIME(sec)*T#1s? Multiplication: T#1s is 1e9 ns, * sec = sec*1e9 ns. That works if multiplication supported. Or use T#1000ms * DINT(sec) maybe. TIME * INT supported? Probably.

Alternative avoid dynamic PT: use TON with PT fixed 1s and count seconds via internal timer? But need soak counts only while conditions, not simple TON. Could use own accumulator with scan 10ms: if soakEnable then soakMs := soakMs + 10. This avoids TIME conversions. For hold and quench delay, also can accumulate while conditions with DINT milliseconds. Simpler and robust: scan is 10 ms plant time. Each scan, add 10 to elapsed DINT if enabled. Use DINT ms. Compare to D1*1000. This avoids TON for variable seconds. But spec requires? No. Need careful with scan time exactly 10 ms. It says a scan is 10 ms of plant time. So yes. Use ms accumulation. Could still use R_TRIG for edges. But maybe easier no FBs except maybe none. Use all internal logic. Need ensure no missing edge detection. We can implement with state machine and ms timers.

However, TON may be easier for fixed durations (door travel? We can rely on X1/X2 not timers). Loading takes 5s but X3 indicates completion. Pick 3s but X7 indicates holding. Lower 2-4s but X8 indicates immersed. Place 1.5s maybe X9 indicates exit occupied. We don't need timer for those if we use input signals. For arm travel, use X4/X5/X6 position. Need avoid moving while in motion: only command one station when not at that station and not at any? We can set Y4 when want furnace, clear when X4 true. But if arm is moving, X4/X5/X6 false? Probably exactly one true when at station. In transit, none true. If we clear command on arrival, it stays there. If command remains while at station? Y4 to furnace while already at furnace maybe okay? But "Y4/Y5/Y6 send it to furnace/tank/exit (exactly one at a time)" Could pulse? We should set only when not at desired and no motion? If at desired, clear. But if we set Y4 while already at furnace, maybe no effect. Safer: set desired output only when not at desired and not currently in motion? But how detect in motion? None of X4-X6 true. If none true, arm in transit. We can maintain a move command active until position input true. But if we clear after arrival, next scan no command. Need not start new move while in transit. So use state machine.

Potential issue: Y4/Y5/Y6 outputs "exactly one at a time" maybe only one can be true at any scan. We'll ensure at most one true by setting based on state and clearing when arrive. Could have none during transit? If we set Y4 at start and keep true until X4, then exactly one true during transit. Good. On arrival clear. But if we keep true at destination, might be okay but then exactly one true always; but changing state may set another while previous still true -> not exactly one. So clear on arrival before setting new.

Door Y1: on opens, off closes. Use input X1/X2. We can set Y1 true to open; when X2 true, if we want close set Y1 false; when X1 true closed. Need not pulse.

Y3 load: when conditions, set true; plant loads 5s then X3 true. Should we keep Y3 true until X3? Likely yes. After X3 true, clear Y3. Could keep? But may attempt repeated load? Clear.

Y7 grip: at furnace with door open and basket inside, switching Y7 on pulls basket out (3s); X7 = holding raised. So to pick, set Y7 true; after X7 true, clear Y7? It says grip on pulls out; X7 holding raised. For carrying, do we need keep grip on? It says X7 = holding a basket, raised. At tank, Y8 on lowers basket; at exit, switching Y7 off sets basket down. If we clear Y7 at furnace after X7, does basket remain held? It says grip (on at furnace = pick, off at exit = set down). To hold basket, grip should remain on? But X7 says holding raised, maybe if grip off basket drops? Need infer. "At the furnace with the door fully open and a basket inside, switching Y7 (grip) on pulls the basket out (3 s); X7 = holding a basket, raised." If Y7 is grip, to hold basket you probably keep Y7 on. At exit, switching Y7 off sets down. So Y7 should be ON while carrying, OFF at exit. But "switching Y7 on" maybe edge triggers pick, then grip remains? It's output; if we turn off, maybe basket not held. X7 maybe state of holding raised independent? Safety: never move arm while holding? We can rely X7. But to set down, need switch Y7 off at exit. So keep Y7 true after pick until placing. But at exit, if Y7 off, set down 1.5s; X9 occupied. Need ensure X9 free before Y7 off. So Y7 on during carry and at furnace. At furnace pick: before Y7 on, X7 false. Set Y7 true; wait X7 true. Then keep Y7 true while moving to tank. At tank lower: Y8 on. Does Y7 need remain on? Probably yes, grip holding while lowering? X7 holding raised; when lowered, X7 maybe false? "At the tank, Y8 on lowers the basket (2 to 4 s; X8 = fully immersed), Y8 off raises it." If Y8 lowers, maybe arm lowered, basket not raised; X7 might become false (not raised). But grip still on. We don't rely X7 during lower. At exit, Y7 off sets down. So Y7 on from pick until exit place command. Good.

But after pick X7 true; when moving to tank, arm carrying raised, X7 likely true. At tank, before lower, X7 true. When lower starts, X7 may go false? Not important. At raise after immersion, Y8 off; basket raised; X7 maybe true? At exit, Y7 off; X7 false after set down. We need detect set down complete. X9 = exit occupied. If exit free before, set Y7 off; after 1.5s, X9 becomes true? Or X9 true while basket on exit; downstream takes after 20-60. So wait X9 true. Then maybe arm can move? The arm is at exit, not holding. It can move to next station. But if X9 true, downstream eventually X9 false. We may not need wait for exit clear before moving arm? Arm at exit station; can it leave while basket on exit? Yes, X9 occupied station, arm leaves. Safety release only onto free exit. It can move away. Good.

Y8 lower/raise: At tank, Y8 on lowers basket (2-4s; X8 fully immersed), Y8 off raises it. Need ensure at tank only. To lower: set Y8 true when at tank, holding, maybe water ready. Wait X8 true. Then immersion timer starts at full immersion. Need keep X8 true for immersion time? It says must stay fully immersed with circulation running for D4 before raised. If Y8 stays on, it remains lowered/immersed. Keep Y8 true during immersion. After timer done, Y8 false raise. Wait until raised? X8 false maybe raised; X7 true? Need ensure not move while raising. We can wait until X8 false (and maybe X7 true) before moving to exit. Since hoist raise time? It says Y8 off raises it (probably same 2-4s). Need not move until raised. Use X8 false and X7 true? At tank after raise, X7 holding raised true. But if X7 unreliable? It should be. Use (NOT X8) AND X7 maybe. But if X7 false while raised? It says X7 = holding a basket, raised, so true. Good. Then move to exit.

Need manage "arm must not travel while picking, lowering, raised-partway or placing." We can enforce states.

Now overall process scheduling.

We need support at most two baskets? Let's map states:
Initial: no basket in furnace, arm at tank, door closed, Y10 true maybe. Need load first.
States maybe high-level:
0 IDLE_WAIT_FOR_LOAD_PREP: no current in furnace, no arm holding. Need door open and arm not empty at furnace? But arm at tank. Wait X0/D5? Open door, load.
Actually door initially closed. To load: set Y1 open, wait X2, ensure arm not at furnace empty? If arm at furnace and empty, not allowed. If arm at furnace holding? Not possible initial. So if arm not at furnace empty? condition X4 AND NOT X7? We need avoid Y3 when arm empty at furnace. So load condition: X3 false (furnace empty), X2 true, X0 true, D5>0, NOT (X4 AND NOT X7). If arm at furnace holding (just pulled) okay but furnace not empty? Could be no. Use not (X4 AND NOT X7). If arm at furnace empty, don't load. So move arm away if needed. But our schedule ensures arm not at furnace empty when door open for load except maybe? After pick, arm carrying away, then at tank/exit. Good.

Load state: Y3 true until X3 true. Capture recipe at start of load: current recipe, soak, hold, quench, immersion, maybe loaded_count increment, total. Also D30 setpoint. At X3 true, clear Y3. Then close door: Y1 false, wait X1. After door closed, start soak timer for loaded basket. But can we start soak immediately? Soak counts only while door closed and temp within band. It can start now. Need hold timer only after soak complete.

Soak state: door closed, basket in furnace. Need ensure furnace temp not exceed +10. If exceeds? Safety fail; can't prevent? Could set D30 lower? Recipe fixed. Maybe if temp exceeds due to door? We can close door quickly. We can also turn D30 to recipe, not higher. Could if D10 > recipe+10 while basket inside, maybe set D30 to recipe-? But setpoint max? It says set-point at most 600, not min. Could set lower to reduce heating? But soak requires within 6 eventually. If overshoot, maybe lower setpoint to recipe? But furnace controller can't cool actively; lowering setpoint maybe stops heating? It heats toward setpoint; if current above setpoint and cannot cool, will slowly lose. We could set D30 to recipe (already). If overshoot above +10, maybe set D30 to 0? But might fail setpoint? Safety only at most 600, not must be recipe. But process soak needs temp within 6 to count. If we set too low, no soak. Could set D30 to recipe - 10? Then air won't reach band. Not good. Probably plant controller prevents overshoot. We just ensure D30 = recipe. Maybe if door open heat loss not overheat. Overheat risk from loading cold? no. So ignore.

During soak, if X3 false? Shouldn't. If door not closed? We close. If temp within band, soakMs += 10. If soakMs >= soak_target, soak_complete. Need not reset. If door opens due to door start, soak complete already. If door accidentally open, no count.

When soak complete, we need eventually start door open for quench. But we may want to load next basket first? Wait after soak complete for current, furnace contains current. Cannot load next until current picked. So hold current. Need wait for arm at furnace and tank ready. If arm not at furnace, move it. But if arm at exit and current in furnace, can move to furnace while door closed. That's allowed. Also maybe we should ensure tank Y10 on and water ready. If water not ready, wait. But hold timer counts from soak complete to door start. Need start door ASAP when preconditions true. Preconditions for door start: current basket inside (X3), soak complete, door closed, arm at furnace, tank ready (X10, X11, water <=40). Also maybe exit? not needed. Also maybe no presented load? not needed. Also ensure arm not lowering/placing. Yes. Then set Y1 true. Start quench_delay_ms=0. Door open timer? Actually delay from door start to X8. We can accumulate while Y1 true from start until X8. But if door not fully open? Start when we set Y1 true. Need know rising edge. Use state. In state SOAK_WAIT_QUENCH, when preconditions true, set Y1 true, state DOOR_OPEN_QUENCH, quench_ms=0. Then wait X2? Pick only when X2 true. Quench delay includes door travel. Good.

Potential: Arm at furnace and door closed. We set Y1 true. Door opens 3-6s. Is arm at furnace during door opening okay? I think yes. If not, then D2 would not be enough because arm needs to move into furnace after door open, impossible with min 15? Door 6 + travel 8 =14, plus pick 3 + lower? Wait travel from tank to furnace before door open if required. If arm cannot be at furnace while door opens, need arm at tank then move after door open: door 6 + travel 8 + pick3 + travel tank4 + lower2 =23 > D2 min 15. Since spec says D2 enough if arm and tank ready before door opens, arm ready must mean at furnace? "arm and the tank are ready before the door opens" yes arm at furnace. So okay.

Door open for pick: Wait X2 true. Then Y7 true pick. But also need ensure door fully open and basket inside. Pick takes 3s; X7 true. Quench delay continues. After X7 true, keep Y7 true. Move arm to tank: set Y5 true, clear Y4? Wait Y4 maybe false already. Y7 true. Arm travel 4-8s. Quench delay continues. Need ensure tank ready at immersion. We gated before door. But water temp might rise? No basket not immersed yet. Water level could change? no. Circulation on. Could wait at furnace? no.

At tank arrival X5 true. Need lower only if at tank. Set Y8 true. Wait X8 true. Quench delay must be <= D2. It should be. At X8 true, immersion start. Need check quench water at moment full immersion: level OK, circulation running, water <=40. We can assert; if not, fail. But we can also before lowering recheck; if not ready, we are already at tank. What if water not ready due to unexpected? Could wait at tank before lowering? But quench delay would likely exceed. However to avoid safety breach, maybe we should not start door unless ready. If it becomes not ready while in transit (water level? temp can't increase without immersion), unlikely. At X8, if not ready, we could continue? Safety fail. Better to ensure before door and at lower. If not ready, maybe don't lower? But door already open, arm at tank; can't unload. We can wait until ready before lowering, but quench delay may fail. Conditions should avoid. Could include condition in state: after arrival at tank, if not ready, wait (but no good). To be safe, before door open require ready. At lower, also require ready; if not, wait. But if waiting causes quench delay fail, fail anyway; but prevents other safety? Quench delay is safety. No difference. But maybe water temp can be >40 due to previous, we gate.

Immersion: Keep Y8 true, Y10 true, X8 true. Accumulate immersion_ms while X8 true and X11 true? Spec: must stay fully immersed with circulation running for D4 before raised. If circulation stops? Y10 stays true, X11 should true. We can count only while X8 AND X11? If X11 false, not counting; wait. But if Y10 true, X11 true after 4s. It should remain. If level not OK? Not part of immersion? It says at moment immersion level OK; during immersion maybe level can drop? It refills. Could require X10? It doesn't say must stay level OK, but likely okay. We can count while X8 AND X11 AND X10? If level drops, maybe should not count? The spec only requires at moment and circulation running. But to be safe, count only when X8 AND X11 (and maybe X10). If X10 false, waiting may delay but no safety? Could be okay. But if level drops during immersion, is that a violation? Not listed. But water level OK at immersion. It may drop after, refill. We can just count X8 AND X11. Use D4 target.

After immersion time complete, raise: Y8 false. Wait until raised: X8 false and X7 true? But if X7 may be true before. Need ensure not move while raising. Wait until NOT X8 AND X7. Then move to exit: Y6 true. But before moving, need ensure exit free? For release, not for travel. Arm can travel to exit even if occupied? It says at exit, switching Y7 off sets basket down (1.5s) if exit is free. Arm can move to occupied station? Probably yes, but if exit occupied, cannot release. Could travel to exit and wait. But if exit occupied, maybe downstream takes; wait X9 false before Y7 off. But if arm at exit waiting, can it block? It's not holding? It is holding, raised. Is it okay to stand at exit holding while exit occupied? Safety says never release onto free exit only; moving while holding allowed. It may be okay. But maybe arm at exit with basket raised above occupied exit? It can wait. To avoid, we could wait at tank or en route until exit free? Arm travel to exit 4-8s; exit downstream takes 20-60s. If previous basket on exit, we can't place current until clear. We can delay moving to exit or wait at tank. But tank? If arm holds basket at tank raised after quench, is that okay? It is at tank, holding raised; door closed. Could wait for exit free. But tank circulation running, water cooling. No issue. However arm at tank holding basket while next furnace soaking. Could be okay. But "never lower a basket away from tank" only. Holding at tank is fine? It says at tank Y8 off raises it. It doesn't forbid waiting at tank with raised basket. But maybe arm occupying tank station? It can. Better to wait for exit free before moving to exit to avoid standing at occupied exit? But standing at exit with raised basket is fine? It might block exit? It is above, not on station. But release requires exit free. It can wait. Which is better for timing? If we wait at tank, arm not moving, but furnace door closed, okay. If we move to exit and wait, also okay. The arm is shared; if we need load next? Loader uses door, not arm. Arm must not stand empty at furnace; if at exit or tank, okay. So no difference. But if exit occupied, we cannot place, but can still move. To minimize possible conflict, maybe move to exit only when exit free, so can place immediately. But waiting at tank may delay if exit becomes free; same. Use state WAIT_EXIT_FREE at tank before travel? But if exit free at time we finish immersion, travel and place. If not free, wait. Need ensure quench delay already done; no issue.

However, after raising from tank, if we wait at tank for exit free, the basket is raised and arm at tank. Is X7 true. Good. But Y8 off. Could the arm be considered "lowering/raising"? no. Could it block circulation? no.

Then move to exit: Y6 true until X6. At exit, wait X9 false (exit free). Then Y7 false (release). Wait X9 true (basket set down). Then maybe can proceed. Completion for this basket not until X9 false downstream. But we can start next operations. After set down, arm at exit not holding. Need maybe move arm to furnace/tank? For next load, arm not at furnace empty. If we leave arm at exit, loader can load next into furnace (if furnace empty) with door open. But furnace may need to heat next? Wait after current picked, we may have loaded next into furnace before current quench? Let's refine overlapping.

Sequence with overlap:
Basket k in furnace soaking. Arm at furnace ready. Tank ready. Door opens, pick k, arm carries to tank. While arm leaving furnace, furnace empty. Loader can load basket k+1 into furnace while door still open. We should start loading k+1 as soon as possible after furnace empty and door open, before closing door. The door remains open for pick; after pick and arm starts to tank, furnace empty. We can set Y3 true to load next if X0 and D5>0 and arm not at furnace empty. The arm is carrying (X7 true) and moving; at furnace? It may just left; if X4 true and X7 true, allowed. If X4 false, okay. So during state PICK/ARM_TO_TANK, we can also handle load next. But state machine single? Need multi-task: one arm moving, loader loading, furnace heating. We can have main state for arm/basket current, and substate for furnace load of next.

Maybe model as separate concurrent processes:
- Arm process: states IDLE_AT_TANK? CARRYING_TO_TANK, IMMERSING, RAISED_WAIT_EXIT, TO_EXIT, PLACING, RETURN? But arm has one basket at a time.
- Furnace/loader process: can load next when furnace empty and door open, independent of arm (except arm not empty at furnace). It needs door open. Door control tied to current basket pick and load.

Door control: Initially closed. To load first, open door, load, close. For subsequent, after current pick, door is open; load next (if any), then close. Door cannot be open and closed. Need coordinate: The door is open for current pick and next load. After pick, if there is a next basket, we keep door open during load, then close. If no next, maybe close door after pick? But current basket in tank; furnace empty. If no next, can close door. Completion after exit clear.

Thus high-level cycle:
1. If no basket in furnace and no presented? completion.
2. If furnace empty and a next basket presented (or first), need load: open door (if closed), ensure arm not empty at furnace, load, close door. After load, start soak for loaded basket. But for first, after close, move arm to furnace.
3. If basket soaking in furnace, when ready (soak complete, arm at furnace, tank ready), open door for pick. During open/pick, if next presented, load it into furnace (after current picked and furnace empty). Then after load (or if no next) close door. Arm carries current to tank, quenches, exit.

This suggests state machine with phase: LOAD/ SOAK / PICK_LOAD / CARRY_QUENCH / EXIT / maybe return.

Need track two baskets: current (in arm/tank/exit) and next (in furnace). After pick, current leaves furnace, next enters furnace. So at most one in furnace (next) and one in arm. So recipe for current must be stored before D0-D4 changes? For next, when load starts, D0-D4 show next; store as new_current_recipe? But we already had current_recipe. We can store next_recipe and later become current. Since all same recipe, could just use first recipe for all. But D1-D4 all same? It says every basket of a run has same recipe temperature D0. It doesn't explicitly say soak/hold/quench/immersion same? "Every basket of a run has the same recipe temperature (D0)." Only temperature same; other times may vary per basket? D1-D4 presented basket. Could vary. Need store each. But conditions maybe same? Not guaranteed. Need handle per basket.

When loading a basket, capture D0-D4 into variables for that basket. For current loaded, use curr_soak, curr_quench, etc. For next loaded while current in arm, capture into next_* variables. When next finishes pick? Actually next becomes current for furnace soak after load. We can have a "furnace_basket" recipe variables, and "arm_basket" recipe variables. At load, store into furnace variables (fb_recipe, fb_soak...). When picked, transfer to arm variables (arm_recipe, arm_soak... arm_immersion...). For quench delay and immersion use arm variables. For soak/hold use furnace variables. This handles varying.

Initial first load: store into furnace vars. After pick, transfer to arm vars, and loader loads next into furnace vars. Good.

Need count: total baskets initial D5. loaded_count increments when X3 true? Or when load starts? For completion. baskets_in_furnace? Use states.

Potential issue: D0-D4 update to next at load start or completion? "D0 to D4 then show the next basket, so keep the values of the basket you loaded." This could mean after you issue Y3, D0-D4 update immediately to next, or after loading complete. If we capture at Y3 start, safe if immediate. If update after X3, capturing at start also safe. Need if D5 updates? Not rely.

State design details.

Use D registers:
D100: state INT? DINT.
D101: substate? Maybe.
D102: total_baskets
D103: loaded_count
D104: completed_count? maybe when exit clear after set down.
D105: furnace_basket_recipe C? DINT.
D106: furnace_basket_soak_s
D107: furnace_basket_hold_s
D108: furnace_basket_quench_s
D109: furnace_basket_immersion_s
D110: arm_basket_recipe
D111: arm_basket_soak_s (not needed)
D112: arm_basket_hold_s
D113: arm_basket_quench_s
D114: arm_basket_immersion_s
D120: soak_ms
D121: hold_ms
D122: quench_delay_ms
D123: immersion_ms
D124: exit_wait_ms? maybe not.
D130: door_open_cmd_state? use state.
D140: first_scan flag? Could use state.
Maybe use M bits for edges: M0 first_scan, M1 load_armed, etc.

But simpler: use state machine with explicit states and timers.

Need handle Y10. Set true from first scan? Let's do Y10 := TRUE when state not completion? Or always true. At start, circulation off; if we set true first scan, X11 after 4s. At final, can keep true. No safety. Water level refills. Set Y10 := TRUE unconditionally each scan? If at completion maybe okay. But maybe verifier expects circulation off initial? It says initial circulation off; outputs start false. If our first scan sets true, that's our control. Allowed? "write the set-point in your first scan" doesn't forbid Y10. I think okay. But if tank needs time to cool after each quench, running chiller from start helps. We'll set Y10 := TRUE; maybe except when X10 false? It refills while on. Keep on.

But could water temp be cooled below 27? It says never below 27. Fine.

D30 setpoint: set to recipe. If current/furnace recipe known. At first scan, if D0>0 set D30:=D0. Else maybe when load start. But spec says first scan; assume D0 valid. To be safe: IF D30=0 AND D0>0 THEN D30:=D0. But if D0=0? recipe can't 0. Use IF NOT M_first THEN? We can set D30 := D0 first scan. If D0 is 0, D30 0; then later update. But first scan requirement? Hmm. Use D30 := D0 in first scan. If D0 valid, pass. If not, fail. I think valid. Also clamp D30 to 0..600. If D0 maybe >600? Conditions 495-535. But safety: D30 at most 600. Use IF D30 > 600 THEN D30 := 600. But if D0 601? not in conditions. Could set D30 := MIN(D0,600). Need MIN with INT? D30 DINT, D0 INT. Use D30 := MIN(DINT_TO_INT? No. Could just IF D0 < 0 THEN 0 ELSIF D0 > 600 THEN 600 ELSE D0. Since D0 INT. D30 DINT. Fine.

Need ensure all variables declared. In IEC 61131-3, VAR block can have initial values. We can use VAR ... END_VAR. Could use VAR_INPUT? Not needed. PROGRAM main? The platform executes file once per scan. Could just have PROGRAM Main ... END_PROGRAM. Need no declarations of X/Y/M/D. Use them directly.

Need consider IEC syntax: VAR declaration types: INT, DINT, BOOL, TIME. For arrays maybe not needed. Function block instances: If we don't use FBs, no need. Use only built-in functions? We can use MIN, MAX. But not necessary.

Loops: avoid.

Potential challenge: IEC 61131-3 variable names case sensitive? Use uppercase.

Need ensure no use of unsupported features like arrays if not needed. Use simple.

Let's design state machine carefully with concurrent load.

Possible states:
0: INIT / IDLE? At start, no basket. Need open door and load first if X0/D5>0. But maybe we should set D30, Y10 true. If no basket presented, wait.
But since initial furnace at recipe temp, if we wait too long, temp may drift? Door closed, slow loss? It says cannot cool actively (heater off, slow loss). It may stay near setpoint. We can load ASAP.

State definitions:
STATE_WAIT_PREP_LOAD: no basket in furnace, no arm holding. Goal: open door if closed, ensure arm not empty at furnace, wait loader, start load.
But if arm at furnace empty and door open, need move arm away (to tank) before load. Initial arm at tank. Could after placing at exit, arm at exit. If furnace empty and door closed, and arm at exit empty, we can open door and load (arm not at furnace). If arm at furnace empty (maybe after returning? We won't), move to tank.
Actions:
- Y10 TRUE.
- D30 recipe if known.
- If X4 AND NOT X7 (arm empty at furnace) and not in motion: move arm to tank (state WAIT_ARM_AWAY?) But maybe not needed.
- If X2 false: set Y1 true (open) and wait. If X2 true and Y3 false and X3 false and X0 true and D5>0 and not (X4 AND NOT X7): start load: Y3 true, capture furnace recipe, state LOAD_BASKET. If no loader, wait. If furnace not empty? state different.
But if door already open and arm empty at furnace? Avoid. We can if X4 AND NOT X7, clear Y1? Actually door open, arm in doorway. Need move arm to tank. But if door open, can arm travel? It can run along furnace/tank/exit; door open probably path clear. We can set Y5 to tank. But if arm empty at furnace and door open, loader cannot load. We'll implement a helper move_arm_to(TARGET) based on state.

Maybe use high-level states that manage arm and door:
1: IDLE_AT_TANK_LOAD: no current arm, furnace empty. Arm should be at tank. If not, move to tank. Door open, load.
But after placing at exit, arm at exit. We could move arm to tank before loading next? But loader can load while arm at exit. For next quench, arm needs to be at furnace before door opens. It will travel tank? Let's see after placing at exit, arm at exit. Next basket in furnace soaking. Arm can move from exit to furnace? Neighboring stations: furnace(0), tank(1), exit(2). Exit to furnace is two stations? It says runs along furnace (0), tank (1), exit (2); Y4/Y5/Y6 send it to stations, 4 to 8 s between neighbouring stations. If command Y4 from exit, does it pass tank? It likely takes 2* travel? It says 4-8s between neighbouring stations; if non-neighbor maybe 8-16s. We need schedule to minimize. After quench, arm at tank, then exit. To be ready for next pick, arm should be at furnace while next soaking. From exit, if we don't return to furnace, when next soak complete, arm at exit, needs travel exit->tank->furnace (2 segments) before door open. That adds 8-16s, maybe hold can cover? Max hold 60-150, okay. But quench delay from door start doesn't include arm travel before door. So hold time may be enough. But time tight? We can move arm to furnace after placing next? Let's analyze optimal.

Cycle after current picked and next loaded:
- Arm carrying current to tank (furnace->tank) 4-8.
- Lower, immerse D4 60-120.
- Raise.
- Move to exit (tank->exit) 4-8.
- Place.
- Arm at exit.
Next basket in furnace soaking. To be ready for next pick, arm needs at furnace. It can move from exit to furnace while next soaking: exit->tank (4-8) + tank->furnace (4-8) = 8-16. If we move immediately after placing, it will be at furnace during soak. Good. If next soak is short 150s, plenty. If no time issue. So after placing, move arm to furnace? But loader may need to load next? Next was already loaded during current pick. If no next? completion. If there is another (k+2) not yet loaded? Wait after current pick, we loaded next (k+1) into furnace. D5 still has k+2? The loader presents k+1 at that time; after loading k+1, D0-D4 update to k+2. But k+1 is in furnace. We cannot load k+2 until k+1 picked. So after placing current, arm free. It should move to furnace to be ready for k+1. Door closed. Arm empty at furnace while door closed okay. So state RETURN_TO_FURNACE after placing, if there is another basket in furnace? Actually k+1 in furnace. Need arm at furnace before k+1 soak complete. So move to furnace. Good.

What about first load: arm initial at tank. After load first, door closed, arm can move to furnace. Good.

Thus arm cycle: tank -> furnace (before pick) -> tank (carry) -> exit (place) -> furnace (return) repeat. It never stays at exit. Loader loads next during pick arm move furnace->tank.

But can we load next while arm is moving from furnace to tank and door open? Yes. The loader pushes basket into furnace; arm not at furnace empty (it may still be at furnace holding just picked, or in transit). If arm at furnace holding (X7 true) allowed. If it has left, okay. Need ensure door fully open for loading; it is. Loading takes 5s. Pick takes 3s, then arm starts moving. We can start Y3 as soon as X3 false after pick? But pick completion X7 true; X3 likely goes false when basket pulled out (maybe at X7 true). At that moment furnace empty. Door open. We can set Y3. The arm may still be at furnace (X4 true) holding X7 true, allowed. Then loading 5s. Door can close after X3 true. Good.

Need ensure if no next basket (D5? X0 false), after pick we close door. If no next, furnace empty; completion after current exit clear. Arm still needs to go tank/exit. Door can close after pick. If no next, no load. Good.

State machine can track:
- Furnace has basket? X3.
- Arm has basket? X7 (or state).
- Current arm basket exists if X7 or in tank immersed.
- Need know whether a next basket is presented to load during pick: X0 and maybe D5>0? D5 counts not yet loaded incl presented. If current in arm and X0 true, there is next. But if last current, X0 false/D5=0. Use X0 AND D5>0. But D5 may be 0 after previous loaded? Let's examine. Initial D5=N. When load first starts/completes, D5 becomes N-1? The table says D5 counts baskets not yet loaded, including presented one. At start N. After first loaded, D5 should be N-1, and D0-D4 show second. If N=1, after loaded D5=0, X0 false. During first pick, X0 false if no next. Good. If N=2, during first pick, D5=1, X0 true. So use X0 AND D5>0.

But if D5 update timing: after load start, D5 maybe decrements; during pick, D5 reflects remaining not loaded (including next). Good.

Need capture recipe for next when load starts during pick. But note: D0-D4 show next at that time. Store into furnace vars. Good.

Need transfer recipe from furnace vars to arm vars at pick start or completion? At pick start, current in furnace recipe known. We can set arm vars = furnace vars when Y7 on (pick starts). Then if next load starts, we can overwrite furnace vars with next. Good. Need ensure quench delay target uses arm vars. So at pick start (when X2 true, before Y7), set arm_* := furnace_*. Also set arm_basket_active true.

Soak timer: belongs to furnace basket. After load, start from 0. When pick starts, we don't need soak anymore. But if next loaded, need reset soak_ms for new furnace basket to 0. We can reset when load starts (Y3 set). But if loading while current in arm, soak_ms was for current complete; set soak_ms:=0 for next. Good.

Hold timer: start when soak complete for current furnace basket. It should reset when new basket loaded. Set hold_ms:=0 on load start. It counts while furnace basket present and soak complete and door closed? Actually from soak complete to door start. If door is open for loading? For a newly loaded basket, soak not complete. Hold not count. For current, hold counts while in furnace. If door open for quench, door start occurs, hold ends. If door open for loading next? That's for current after pick, current no longer in furnace. So no issue.

Need ensure hold timer doesn't count after current picked. We'll only count in states where X3 true and furnace_basket_active and soak complete.

Quench delay timer: start when door starts opening for arm basket. We can accumulate in states from DOOR_OPEN_PICK through CARRY to IMMERSION_START. Use arm_quench target. Reset at door start. It should not reset if door not open? It counts until X8. Use ms += 10 in those states. If exceeds, fail (verifier). We just ensure not.

Immersion timer: start at X8 true. Accumulate while X8 true (and X11) until target. Reset when X8 false? It should count continuous immersion. If X8 drops early (shouldn't), maybe reset? We can set immersion_ms:=0 when X8 false and not complete? But if X8 false due to raise after complete, state changes. To be safe, in IMMERSION state, if X8 false and immersion_ms < target, reset immersion_ms:=0 (wait). But if we keep Y8 true, X8 should stay true. If X8 false, maybe not fully immersed; don't count. Use IF X8 AND X11 THEN immersion_ms += 10 ELSE immersion_ms := 0? But if momentary noise? Could reset and delay. Maybe okay. However spec: must stay fully immersed for D4 before raised. If X8 flickers, resetting is safe. But if X8 false after immersion complete, we raise. Good.

Soak timer: counts only while door fully closed and temp within band; time outside band does not count (it is not reset). So if outside, do not increment, do not reset. If door opens, do not increment/reset. Good. If X3 false? no. Use IF X3 AND door_closed AND temp_in_band THEN soak_ms += 10.

Hold timer: from soak complete to door start. Does it count while door open? Door start is when Y1 true; before that door closed. If we wait with door closed. If door open for other reasons? Not for current. Count while X3 AND soak_complete AND door not open? It says once soak complete, door must start to open within max hold. If door is closed, time passes. If door is open (starting), hold ends. If door is open for some other reason before start? Not. Count while X3 AND soak_complete AND NOT door_start_flag AND X1? Maybe if door not closed due to fault, count? To be safe, count while X3 AND soak_complete AND NOT (Y1 AND door_start_active?) before door starts. But if Y1 false and X1 false (door moving? no). We can simply count in SOAK_WAIT state while door closed and Y1 false. If door open already due to our command, state changes and stop. If door closed false due to fault, maybe count? Not important.

Need handle "furnace air must never exceed recipe temp by more than 10 C while basket inside." We cannot actively cool, but can maybe set D30 to recipe or lower? If temperature is above +10, maybe we can set D30 to 0? But then soak band not reached. However safety fail anyway if exceeded. Could we prevent by not opening door too long? Door open loses heat, so reduces temp. Loading cold reduces. Overheat likely from heater if setpoint too high. We set setpoint recipe. The furnace controller heats toward setpoint; if already above setpoint, maybe it turns heater off and slow loss. It shouldn't exceed setpoint by much. But initial at recipe. After loading cold, below. Door open for load/pick loses heat. So no overheat. Good.

Need manage door close timing and heat loss. After loading, close door as soon as X3 true. But if next load during pick, close door after X3 true. Door closing 3-6s; heat loss while open/closing? It says while door is open loses heat quickly. Door in transit maybe partially open? X1/X2 only full. We can't control. Close ASAP.

Need ensure loader push only when door fully open. We set Y3 only when X2 true.

Need ensure never close door onto arm while pulling basket out. We only close door after arm has picked and is moving away? For pick, door open. We must not set Y1 false until X7 true and maybe arm no longer at furnace? "never close the door onto the arm while it is pulling a basket out". If we close after X7 true (pick complete), arm may still be at furnace but not pulling. Is that okay? It says while pulling. But if arm at furnace holding basket raised, closing door onto it? Might be bad? It doesn't explicitly forbid, but arm at furnace with basket raised; door closing might hit? "standing there holding a basket it has just pulled out is fine" in doorway for loader, but door closing? It might be okay? To be safe, don't close door until arm has left furnace (X4 false) or at least X7 true and Y5 moving? But if next load needs door open, we can close after loading next. The arm will be moving to tank (X4 false) during 5s load. So close after X3 true (next loaded) or if no next, after X7 true and maybe X4 false? Let's think.

After pick, X7 true, X3 false. If no next, we can start arm to tank. Door is open. When to close? If we close immediately after X7 true while arm still at furnace, might close onto arm (holding). Safety says never close onto arm while pulling; not while holding. But could be mechanical conflict. Better wait until X4 false (arm left furnace) before closing. But if no next, arm to tank 4-8s; door open 4-8s extra, heat loss but furnace empty (no basket inside) so overheat/soak no issue. But furnace will need heat for next? If no next, irrelevant. If there is next, we load next during arm travel, door open; after X3 true, arm likely already left furnace (load 5s, travel min4; if arm travel 8, may still be at furnace? At X3 true after 5s from load start. We can start load at pick complete; arm starts moving to tank simultaneously. If arm travel takes 8s, at 5s it's still in transit, X4 false, X5 false. So not at furnace. Good. Close after X3 true. If arm travel 4s, at 5s it's at tank. Good. So close after next loaded safe.

If no next, we can close when X4 false (arm left furnace) to minimize heat loss? But no basket. Could close after X7 true and set arm move; wait X4 false then close. Good.

But what if we need door open to load next, but arm not moving because we didn't set Y5? We'll set Y5 at pick complete. Good.

Need state to handle pick + load + carry.

Let's propose states:

STATE_0: INIT_IDLE (no furnace basket, no arm basket). Goal: prepare first load.
Actions:
- Y10 TRUE, D30 recipe if D0>0.
- If X3 OR X7 OR X9? If not truly idle, maybe transition based on inputs.
- Ensure arm at tank? If not at tank and not in motion, move to tank? But if arm at exit empty, can load from there; no need. But for consistency, if NOT X5 and NOT in_motion, move to tank? However moving to tank from furnace empty might be necessary if arm empty at furnace. But moving takes time. Could implement:
   IF X4 AND NOT X7 THEN (arm empty at furnace) move to tank, state WAIT_ARM_TANK? But if door open? We'll manage.
Simpler: Use generic arm movement in state 0: If not (X4 OR X5 OR X6) => arm in transit, clear Y4-Y6? But if we need maintain command. Hmm.

Maybe use state machine with explicit arm movement helper by setting outputs each scan based on desired position and not in motion.

We can implement a small "move_arm_to(station)" logic:
- station 0 furnace, 1 tank, 2 exit.
- If at desired station, clear all move commands.
- Else if not currently in motion (at some station) and not holding? But moving while holding allowed only specific directions. In our schedule, moving while holding from furnace to tank and tank to exit. Moving while empty from exit to furnace (two steps?) and tank to furnace. Need allow moving if (NOT X7) OR (X7 AND (current/furnace/tank appropriate)). Safety says never move while picking, lowering, raising, placing. If X7 true after pick, moving to tank allowed. After raise at tank, X7 true moving to exit allowed. If X7 false but in transit? not.
- To move to non-neighbor station (exit->furnace), if we set Y4 directly, plant may know to travel through tank, 8-16s. It says Y4 sends it to furnace, Y5 tank, Y6 exit; exactly one at a time, 4-8s between neighbouring stations. It likely handles path. We can command Y4 from exit; it will take 2 segments. Is that allowed? It says send it to the furnace / tank / exit. Yes. No need neighbor. So one command.
- But "exactly one at a time" maybe only one command true. We can set Y4 until X4.

However, if we use generic movement, need avoid moving while picking/lowering/raising/placing. We can gate by state.

Maybe easiest: explicit state actions set Y4/Y5/Y6.

Let's define states as D100:
0 = S_IDLE_WAIT_LOAD (furnace empty, arm empty)
1 = S_LOAD (Y3 loading)
2 = S_CLOSE_AFTER_LOAD (waiting door closed)
3 = S_SOAK (basket in furnace, door closed; arm maybe moving to furnace? Actually after close, arm can move to furnace; soak counts. Need include arm readiness. Could have state S_SOAK_ARM_MOVE and S_SOAK_WAIT. But can combine: in S_SOAK, if arm not at furnace and no other basket in arm, move to furnace. If arm at furnace and preconditions, start door.
4 = S_PICK_LOAD (door open, pick current, optionally load next, arm to tank)
5 = S_CARRY_TO_TANK (arm carrying to tank)
6 = S_LOWER_IMMERSION (at tank, lowering/immersed)
7 = S_RAISE (raising at tank)
8 = S_TO_EXIT (carrying to exit, maybe wait exit free)
9 = S_PLACE (at exit, setting down)
10 = S_AFTER_PLACE_RETURN (arm empty, move to furnace or complete)
11 = S_COMPLETE?

But states 4-5 can merge: after pick, arm to tank; during this, load next. Need know if pick complete. Use X7. In S_PICK_LOAD, initially door opening. When X2 true, start pick (Y7 true, transfer recipe, start quench timer). When X7 true, pick complete; start arm to tank (Y5 true). If next presented, start load (Y3 true) if furnace empty and X2 true and not arm empty at furnace. But if we start Y5 and Y3 same scan, okay. Need ensure Y3 only when door fully open (X2 true) and furnace empty (X3 false) and arm not empty at furnace. If arm at furnace holding (X4 true X7 true) okay. If arm in transit (X4 false) okay.
Continue in S_PICK_LOAD until: (if next_to_load then X3 true (next loaded) else true) AND (if no next? maybe X4 false?) Then close door? Actually if next loaded, close door after X3 true. If no next, close after X4 false (arm left furnace). But if no next, we could close while arm in transit. So transition condition: IF (next_loaded OR X3 true) AND (X4 FALSE? for no next?) Wait if next loaded, X3 true; arm may still at furnace? unlikely but could if load started before pick complete? We start load after pick complete. Load 5s, arm travel min4, so X4 false. But to be safe, require NOT X4 before close? Closing onto arm holding? If next loaded and X4 true (arm still at furnace) would be bad. But travel 4-8, load 5; if travel >5, at X3 true arm still in transit X4 false. It cannot be at furnace if in transit. X4 false. If travel 4, X5 true. So require NOT X4. If no next, require X4 false. So close when NOT X4 AND (X3 OR NOT next_presented). But if no next, X3 false. So condition NOT X4 AND (X3 true OR NOT load_next_armed). Need know load_next_armed (we intended to load next). Could use X0 AND D5>0 at pick start. Store M_load_next. If load_next true, wait X3. If false, don't wait X3.

But if next presented but X0 becomes false after D5? It shouldn't. Use M_load_next.

When door starts closing, set Y1 false. State S_CLOSE_AFTER_PICK? Could merge with S_CARRY? Door closing while arm carrying. Need not do anything until X1 true. But arm may still be moving. We can go to state CARRY_TO_TANK after pick complete and door closing started? Actually arm to tank started in PICK_LOAD. We can transition to CARRY once Y1 false (door closing) and pick complete. But if door closed before arm at tank, state CARRY. So state CARRY_TO_TANK handles waiting X5 and Y5. It also should not open door. Good.

But we need know if next loaded to not accidentally Y3. In CARRY, no Y3.

Let's separate:
State 4 S_PICK_DOOR_OPEN: door opening, maybe already picked? Let's make:
4 = S_PICK_LOAD: covers door open for pick and load next. Actions:
   - Y1 := TRUE (keep open) until transition to close.
   - If NOT X2: wait.
   - If X2 AND NOT M_pick_started: M_pick_started:=TRUE; arm_recipe:=furnace_recipe; ...; quench_ms:=0; Y7:=TRUE.
   - If X2 AND M_pick_started AND NOT X7: wait pick.
   - If X2 AND X7 (pick complete) AND NOT M_carry_started: M_carry_started:=TRUE; set Y5:=TRUE (arm to tank); if load_next_armed (M_load_next) AND X3 FALSE (furnace empty) AND NOT (X4 AND NOT X7) THEN start load: M_load_next:=FALSE? Actually set M_load_in_progress:=TRUE; Y3:=TRUE; capture furnace vars from D0-D4; soak_ms:=0; hold_ms:=0. But if D0-D4 update at load start, okay. Need maybe D5>0. Use X0 AND D5>0 to set M_load_next before? At pick start, set M_load_next := X0 AND D5>0. If no next, false.
   - Quench_ms += 10 while X2? from door start. But door start was when state entered? We need start quench timer at door start, not pick start. So set quench_ms:=0 at transition into S_PICK_LOAD. Increment in S_PICK_LOAD and S_CARRY_TO_TANK until X8? Actually quench delay until fully immersed. It includes door travel, pick, carry, lower. We can increment in S_PICK_LOAD, S_CARRY_TO_TANK, and S_LOWER until X8. Simpler: increment in all states from PICK_LOAD through LOWER while arm_basket_active and NOT immersion_started. Use quench_ms += 10 in states 4,5,6 until X8 true. Need ensure not after. Good.
   - Transition: IF NOT X4 AND (X3 OR NOT M_load_next) THEN set Y1:=FALSE; M_door_closing:=TRUE; clear Y3? If X3 true, clear Y3. If not, Y3 false. M_pick_started etc? We can use state flags reset on state change. Maybe keep M_pick_started until state change; when enter new state reset some.
But if we transition to CARRY after door starts closing, Y1 false. Need arm Y5 already true. Good.

State 5 = S_CARRY_TO_TANK:
   - Y1 := FALSE (closing/closed). Y5 := TRUE until X5 true. Y7 := TRUE (grip holding). Y3:=FALSE. Y8:=FALSE.
   - quench_ms += 10.
   - Wait until X5 true (arm at tank). If X5 true, transition S_LOWER.
   - But if door not closed? X1 false; can lower before door closed? Arm at tank, door at furnace; no conflict. It's okay. Could wait X1? Not needed for immersion, but maybe keep door closed for furnace (next basket soaking). The door closes 3-6s; arm travel 4-8; likely door closed before tank. If not, not safety? Door closing at furnace while arm at tank okay. Next basket soak counts only when door closed; delay maybe minor. Could wait for X1 before lowering? No need. But to maximize soak, close door ASAP. We already closed after next loaded/arm left.

State 6 = S_LOWER:
   - Y5 false (at tank). Y7 true? Keep grip. Y8 := TRUE if at tank and maybe water ready. But if water not ready? We gated before door. Still check.
   - If X5 false? should not. If X8 false: wait. If X8 true: start immersion: M_immersion_started:=TRUE; immersion_ms:=0.
   - quench_ms += 10 until X8 true? At scan where X8 true, delay satisfied. Could increment until X8. We'll in state 6 if NOT M_immersion_started quench_ms +=10.
   - Transition when X8 true AND immersion_ms? Actually at X8 true, immersion started. We can transition to S_IMMERSION same scan or wait next. To count, state 6 can if X8 true set M_immersion_started and go S_IMMERSION. Or stay until X8 true then state 7.
Need check water at full immersion: before X8, we can require X10 AND X11 AND D12<=4000 to set Y8. If not ready, don't lower; wait. But if not ready, quench delay may fail. However avoids quench water violation? Quench delay violation also fail. Which is better? Conditions should ready. If not ready, perhaps waiting for water <=40 at tank is necessary; but door already opened, quench delay likely fail. But if water temp slightly >40 and cools in 1s, wait may still within D2? D2 min15, at tank maybe 12-21. Could be tight. We can gate door on ready, but water temp can't change upward before immersion; level/circulation stable. So if ready before door, ready at tank. No need wait. But to be safe, at S_LOWER, if not ready, wait (no Y8). Quench delay may fail but at least water rule not fail. Since both fail, okay. But maybe quench delay only graded if from door start to full immersion; if we delay lower, fail. If we lower with water >40, fail water. No pass. Conditions avoid.

State 7 = S_IMMERSION:
   - Y8 := TRUE, Y10 TRUE, Y7 maybe TRUE? Keep grip? During immersion, basket lowered; X7 may false. Y7 can remain TRUE. At raise, Y8 FALSE. Y7 still true until exit.
   - immersion_ms: IF X8 AND X11 (maybe X10) THEN immersion_ms += 10 ELSE immersion_ms := 0? If X11 false, reset? Could be unsafe. Use reset to be safe. But if X11 flicker, delay. X11 should stable. Use IF X8 AND X11 THEN add ELSE IF X8 AND NOT X11 THEN immersion_ms := 0? If X8 false, state should not be here; if X8 false before complete, reset and maybe stay? But Y8 true should keep X8. If X8 false, maybe not immersed; reset and wait.
   - Transition when immersion_ms >= arm_immersion_ms*1000 AND X8 true: Y8:=FALSE; state S_RAISE. M_immersion_complete.

State 8 = S_RAISE:
   - Y8 := FALSE, Y7 TRUE. Wait until raised: X8 false AND X7 true. But if X7 false? maybe wait. Also ensure at tank X5. Transition when X5 AND NOT X8 AND X7. Could just NOT X8 AND X7. Then move to exit. But before moving, maybe wait exit free? We can either move to exit and wait, or wait at tank. Which state? We can make state S_WAIT_EXIT_FREE at tank: if X9 true, wait. But if we wait at tank, arm holding raised. Is that okay? Yes. But if furnace next basket soaking, door closed. Arm at tank. Good. However, if we wait at tank for exit free, the arm is not moving, but tank circulation on. No issue. Could delay if exit occupied. If we move to exit and wait, same. Which is safer? If arm at tank holding raised, Y8 off, X7 true. If downstream takes exit, X9 false. Then move. I think waiting at tank is okay. But is there a rule "never lower a basket away from tank" only. No rule against holding at tank. The transfer arm runs along furnace/tank/exit; can stand at tank. Good.
   - But maybe the tank needs arm clear to circulate? Not specified.
   - To reduce complexity, combine raise and wait exit free in S_RAISE: when X8 false AND X7, if X9 false start move to exit (Y6 true), state S_TO_EXIT; else wait.
   - But if X9 true and we wait, quench done. Good.

State 9 = S_TO_EXIT:
   - Y6 TRUE until X6. Y7 TRUE. Y8 FALSE.
   - At X6, if X9 false: start place: Y7 FALSE; state S_PLACE. If X9 true: wait at exit? We can stay in S_TO_EXIT with X6 true, Y6 false? If at exit and exit occupied, cannot release. Wait until X9 false. Is it okay to stand at exit holding basket raised? Likely yes. But if exit station occupied, arm above it. Safety release only onto free exit. It doesn't forbid waiting. Could also have waited at tank. Either.
   - To avoid standing at occupied exit, we could wait at tank; but state already moved. It's okay.

State 10 = S_PLACE:
   - At exit X6, exit free X9 false, Y7 FALSE. Wait until X9 true (basket set down). After 1.5s.
   - Transition when X9 true. Arm empty. State S_AFTER_PLACE.
   - Completion count? Not completed until X9 false downstream. But we can increment placed_count. Need completion when all placed and X9 false.

State 11 = S_AFTER_PLACE:
   - Arm at exit empty. Y7 false. Need decide if there is next basket in furnace to service, or completion.
   - There may be a furnace basket (next) if loaded during pick. If yes, move arm to furnace to be ready. If no, maybe completion when exit clear.
   - But what if no next loaded because last basket; furnace empty. Then wait for X9 false to complete. No need move arm.
   - If next in furnace: we need arm at furnace before soak complete. Move arm to furnace. Door closed. Y4 TRUE until X4. State S_RETURN_TO_FURNACE.
   - But what if next basket not loaded yet because no next during pick? That means no furnace basket. If X0/D5>0? Could there be a presented basket not loaded because furnace not empty? In our cycle, if current picked and next not loaded (M_load_next false), then no more baskets. If X0 true but D5? maybe D5>0? We would have loaded. So no.
   - Could there be a scenario where furnace empty, no arm basket, but X0 true (first or after completion of previous exit) and we need load another? Our cycle loads next during pick, so furnace not empty after pick if more. If for some reason furnace empty and X0 true (e.g., after last placed but D5>0? impossible), state S_AFTER_PLACE could go to IDLE_LOAD if NOT X3 AND X0. But need door open; arm empty at furnace? It is at exit, okay. So implement fallback: if X3 false AND X0 true AND D5>0, go to S_IDLE_LOAD to load. But if furnace empty and arm empty, door closed. Good.

State 12 = S_RETURN_TO_FURNACE:
   - Y4 TRUE until X4. Y7 false. Y3 false. Y1 false.
   - At X4, state S_SOAK (or S_SOAK_WAIT). Actually furnace has basket (X3). Soak timer continues? It has been counting while door closed and temp band during return. We should continue counting in return state too. So S_SOAK state can handle arm not at furnace? We can have S_SOAK cover both arm moving to furnace and waiting. Simpler: After load/close, go to S_SOAK. In S_SOAK, if arm not at furnace and not holding, move to furnace. If arm at furnace and preconditions, start pick. This covers first and subsequent. Then after place, if X3 true, just go S_SOAK (arm may move to furnace). If X3 false, go IDLE_LOAD/complete.

Thus states can be:
0 S_IDLE: no furnace basket, no arm basket. Load next/complete.
1 S_LOAD: loading.
2 S_CLOSE_LOAD: closing door after load.
3 S_SOAK: furnace basket present, door closed, arm empty (or maybe arm moving). Soak counts. Move arm to furnace if not. When ready, start pick.
4 S_PICK_LOAD: door open, pick, load next, arm to tank.
5 S_CARRY_TO_TANK.
6 S_LOWER.
7 S_IMMERSION.
8 S_RAISE_OR_WAIT_EXIT.
9 S_TO_EXIT.
10 S_PLACE.
11 S_AFTER_PLACE: transition based on X3/X0.

But S_AFTER_PLACE can just set state to S_SOAK if X3 true else S_IDLE. No separate state. In S_IDLE, if X3 true? maybe go S_SOAK. If X7? go appropriate. Need robust re-sync if state lost? We can include input-based transitions to avoid deadlock.

Need handle arm movement in S_SOAK: If arm empty and not at furnace, set Y4 TRUE. But if arm in transit, keep Y4 true? We need know. We can in S_SOAK: IF NOT X4 THEN Y4 := TRUE ELSE Y4:=FALSE. If arm at furnace, clear. If arm in transit from exit to furnace, X4 false, keep Y4 true. If arm at tank, set Y4 true. If arm at exit, set Y4 true. This will command to furnace. But if arm is currently moving to tank in S_CARRY, state different. Good.
But what if arm is at furnace but holding (X7 true) in S_SOAK? Shouldn't, because arm basket in arm? Could be if state desync. If X7 true, we should follow arm process (carry to tank). We can add fallback: IF X7 OR X8 OR X9? But state machine should handle.

Need manage outputs default: At start of each scan, maybe clear all Ys then set based on state? Or set explicitly. Since outputs keep value, easiest: At top, set all Y to FALSE except Y10 TRUE? But if we clear Y5 every scan, need set in state. We can do:
Y1 := FALSE; Y3 := FALSE; Y4 := FALSE; Y5 := FALSE; Y6 := FALSE; Y7 := FALSE; Y8 := FALSE; Y10 := TRUE;
Then state logic sets required outputs. This ensures no leftover. But if arm in transit, we need keep move command true; state logic can set based on NOT Xdest. For Y7 during carry, state sets true. For Y8 during immersion, state sets true. Good. For door, if state pick open sets Y1 true; closing states false. For load, state load sets Y3 true. This is clean.

But caution: If we clear Y5 at top and in S_CARRY set Y5 := NOT X5, good. If X5 true, clear. If in transit, X5 false, set true. If we transition to S_LOWER when X5 true, top clears, S_LOWER doesn't set Y5. Good.

Y7: In S_PICK_LOAD, after pick started, set Y7 true even before X7? Pick initiated by Y7 on. At furnace, before pick, Y7 false. Once M_pick_started, Y7 true. In carry states, Y7 true. In place state, Y7 false. In idle/soak, false. Good.

Y3: In S_LOAD, set Y3 true until X3. In S_PICK_LOAD, if load next in progress, set Y3 true until X3. But if we clear at top, state logic must set. Need flag M_load_active. Could set Y3 := M_load_active; and when X3 true clear M_load_active. In S_LOAD and S_PICK_LOAD. But M_load_active might persist? We'll manage.

Y1: In S_IDLE, if need open door to load, set Y1 true until X2. In S_LOAD, keep Y1 true. In S_CLOSE_LOAD, Y1 false. In S_SOAK, false. In S_PICK_LOAD, true until transition close. In others false.

Need flags reset on state transitions. Use internal M bits:
M0: pick_started? But state transition to S_PICK_LOAD resets? We can use state-specific flags and reset when entering state. In IEC, we can in CASE state, when transition set state and flags.
Flags:
M1: load_active (Y3 on) - can be true in S_LOAD or S_PICK_LOAD.
M2: pick_started (Y7 on) - true in S_PICK_LOAD after door open.
M3: carry_started (Y5 on) - maybe not needed; state S_CARRY.
M4: immersion_started - true in S_LOWER when X8, or state S_IMMERSION.
M5: load_next_armed - true in S_PICK_LOAD if we intend to load next; maybe used to wait X3.
M6: door_closing? not needed state.
M7: first_scan? maybe.
M8: exit_placed? not.

But we can avoid flags by using inputs/state:
- In S_PICK_LOAD, pick_started can be inferred by X7 OR Y7? Since we set Y7 when X2. If X2 true and X7 false, pick in progress. If X7 true, pick complete. So no M_pick_started needed? But we need transfer recipe at pick start. We can do IF X2 AND NOT X7 AND Y7 FALSE? But Y7 is output; we can set. Use a flag to transfer once. Or use state substate: S_PICK_OPEN (door opening), S_PICK_PICK (pick), S_PICK_LOAD (load). Simpler with flags.

Maybe split S_PICK into substates to reduce flags:
4 = S_PICK_OPEN: door opening, no pick yet. Y1 true. Quench_ms increment. If X2 true -> state 5.
5 = S_PICK_PICK: door open, pick. At entry transfer recipe, set quench_ms? Actually quench_ms started at 4 entry. In 5, Y7 true, X2. Wait X7 true -> state 6.
6 = S_PICK_LOAD: pick complete, arm to tank, optionally load next, door open until close conditions -> state 7 CARRY (or close). But arm to tank can start in 6.
Then S_CARRY_TO_TANK after door close? Could merge 6 with carry; but door close condition. Let's define:
4 S_PICK_OPEN (door opening)
5 S_PICK (picking)
6 S_PICK_LOAD_CARRY (pick complete; arm to tank; load next; wait door close)
7 S_CARRY_TO_TANK (door closing/closed; arm to tank)
But in 6, arm may still be moving; when door close condition met, we can go to 7 with Y5 still true. If no next and arm left furnace, close. If next, X3 true and arm left. Good.

State 6 actions:
- Y1 := TRUE until transition.
- Y7 := TRUE.
- Y5 := TRUE (start/maintain arm to tank) because pick complete. (If already at tank? impossible, at furnace). Keep until X5.
- If M_load_next (set at entry? or at pick complete) and X3 false and X2 true and NOT (X4 AND NOT X7): start load: set furnace recipe from D0-D4, soak/hold reset, M_load_active := TRUE.
- Y3 := M_load_active.
- Transition: IF (NOT M_load_next OR X3) AND NOT X4 THEN Y1:=FALSE; M_load_active:=FALSE? If X3 true, loading done; clear. state := S_CARRY.
But if M_load_next true and X3 true, loading done. If M_load_next false, no load. NOT X4 ensures arm not at furnace. If X4 false in transit or at tank. Good.
Need set M_load_next at pick complete: if X0 AND D5>0. But D0-D4 may change after we start load? We capture when start. If we wait a scan, D0-D4 still next. Fine. Could set at state 5 entry (pick start) based on X0/D5? The next presented is already known during pick. But if D5 decrements at pick start? It decremented at load start earlier. So at pick start, X0/D5 show next. Set M_load_next := X0 AND D5>0 in state 5 maybe. But if X0 false until after pick? Loader may present next after furnace empty? The spec: D0-D4 then show next basket after loaded. It might present next immediately after load, not pick. So at pick start, X0 true if next. Good. But to be safe, at pick complete if X3 false and X0/D5>0, set M_load_next true. If not, false. If X0 becomes true later while door open, we can still load if we haven't closed. Our condition can dynamically load if X0 AND D5>0 and X3 false even if M_load_next false, as long as door open and not transitioning? We can allow: in state 6, if NOT M_load_next AND X3 false AND X2 true AND X0 AND D5>0 AND NOT (X4 AND NOT X7) then start load and set M_load_next TRUE. This handles late presentation. But if no next, X0 false. Good.

State 6 transition should not happen before we have a chance to load if X0/D5 becomes true. If X0 false now but may become true later? If there is a next, it should be presented already. But to be safe, don't close door if X3 false and (X0 OR D5>0)? But if last basket, D5=0. If there is a next but not presented yet? Loader might present after furnace empty? It says Loader presents next basket (X0) with recipe. It probably presents as soon as previous loaded. But maybe X0 becomes true only after previous removed? Let's consider: D5 counts not yet loaded including presented. After previous load, D5 decrements and D0-D4 show next; X0 should be true if D5>0. If D5>0 but X0 false? Could be loader not ready? It says presents the next basket (X0). Maybe X0 true whenever a basket is ready to load. Could be false if not ready? If D5>0 but X0 false, we might need wait. If we close door with X0 false and D5>0, we'd miss next. So transition close should also require NOT (X0 OR D5>0) if furnace empty? But if there is a next not presented, we should keep door open? However door open heat loss; but necessary. The spec says D5 counts baskets not yet loaded, including the presented one. This implies if D5>0, there is a presented basket? "including the presented one" maybe D5>0 iff X0 true. But to be safe, in state 6, if X3 false and (X0 OR D5>0) we should wait for X0? If D5>0 but X0 false, maybe loader will present. We can wait. But if D5>0 and X0 false indefinitely? Conditions? Probably not. Use IF X3 false AND (X0 OR D5>0) then don't close; if X0 true, start load. If D5=0/X0 false, close.

But if we keep door open waiting for X0, arm may arrive at tank, X4 false. Fine. Could load later. But quench delay? Arm at tank, can lower while door open? Yes. Door at furnace. So okay.

However, if we wait in state 6 for X0, arm may reach tank and X5 true. We still in state 6, Y5 true? If X5 true, Y5 false (if we set Y5:=NOT X5). But state 6 expects arm to tank; we can transition to S_CARRY only after door close condition. If X5 true and door still open waiting X0, we shouldn't start lower until maybe door closed? Not necessary, but state 6 not lower. Arm waits at tank. Good. But if X5 true and X4 false, condition NOT X4 true. If no next, close and go S_CARRY (which immediately X5 true -> lower). If next waiting, keep door open. Fine.

But if arm at tank and we keep door open, furnace empty (if no load yet) or has next if loaded. If no load yet and door open, furnace empty; heat loss irrelevant. If next loaded, door open loading? We would close after X3. Good.

Need ensure Y3 load only when door fully open X2. If X2 true throughout state 6. Good.

State 7 S_CARRY_TO_TANK:
- Y1 false, Y7 true, Y5 := NOT X5. If X5 true, state S_LOWER.
- quench_ms += 10.
But if arm already at tank when entering, transition next scan.

State 8 S_LOWER:
- Y8 := TRUE if water ready? We'll set Y8 := TRUE unconditionally? To ensure immersion. But if water not ready, safety. Better: IF X10 AND X11 AND D12 <= 4000 THEN Y8 := TRUE ELSE Y8 := FALSE. But if not ready, wait. However if Y8 false, X8 false. quench delay increments. Could fail. Conditions ready. Use ready condition to avoid water violation. Also require X5 true.
- If X8 true: state S_IMMERSION, immersion_ms:=0, M_immersion_started? state.
- quench_ms +=10 if NOT X8.

State 9 S_IMMERSION:
- Y8 := TRUE (keep immersed). If X8 false? maybe keep Y8 true? If X8 false, not immersed; Y8 true might be trying lower. We can set Y8 := TRUE always. If X8 false, wait and reset immersion.
- immersion count: IF X8 AND X11 (AND X10?) THEN immersion_ms += 10 ELSE immersion_ms := 0.
- Transition if immersion_ms >= target: Y8 := FALSE; state S_RAISE.
Need target = D114 (arm immersion seconds) * 1000. Use DINT.

State 10 S_RAISE:
- Y8 := FALSE, Y7 := TRUE.
- Wait until NOT X8 AND X7. (raised)
- If raised:
   IF X9 false: start move to exit: state S_TO_EXIT (Y6 set in state).
   ELSE: stay, wait exit free. But if X9 true and arm at tank, okay. However, if X9 true, maybe we should not wait at tank indefinitely if arm at tank holding; but downstream takes 20-60, fine.
But what if X7 false while raised? Maybe X7 is only true when raised at furnace? It says X7 = holding a basket, raised. At tank after raise, should be true. If not, we might deadlock. Could use NOT X8 only as raised, but if X8 false while lowering? At this state Y8 off, so false means raised or not holding? We know holding. Use NOT X8 AND (X7 OR NOT X5?) Hmm. To be robust, use IF X5 AND NOT X8 AND X7 THEN. If X7 not true, maybe wait. If X7 never true, fail. But should.

State 11 S_TO_EXIT:
- Y7 := TRUE; Y6 := NOT X6 (if not at exit, command). If X6 true, clear.
- If X6 true:
   IF X9 false: state S_PLACE (Y7 will be false in place).
   ELSE wait.
- If not at exit, keep Y6. But if X6 false and X4/X5? in transit. Good.
Could we move to exit while X9 true? Yes. If we wanted to wait at tank, we'd not enter until X9 false. But we already choose to move regardless. If X9 true, we wait at exit. Is it safe to stand at exit with raised basket above occupied station? Probably. If not, we can modify S_RAISE to only move when X9 false. Let's decide. Which is safer? "At the exit, switching Y7 off sets the basket down (1.5 s) if the exit is free." It doesn't say arm cannot be at exit if occupied. It must be at exit to set down. Standing there holding raised is fine? The arm is a transfer arm; exit station below. It should be okay. But "release a basket anywhere but onto a free exit station" only. I think okay.
However, if downstream is taking basket (X9 true to false), arm waiting at exit could interfere? It is raised, not on station. Likely okay. To be safer, wait at tank until exit free, then move. That avoids any potential conflict. But waiting at tank holding basket: is that allowed? It might block tank? Not specified. Which is more likely accepted? The arm can stand at tank; after raise, it's at tank. Holding raised. No rule forbids. I lean wait at tank for exit free, then move to exit. This also ensures when at exit, can release immediately. It may delay arm reaching furnace? It returns from exit after place. If exit occupied, waiting at tank vs exit same duration, except arm not moving to exit. No issue. Let's wait at tank.
So S_RAISE: when raised, IF X9 false THEN state S_TO_EXIT ELSE stay. In S_TO_EXIT, X9 should be false when entering, but could become true during travel (downstream takes? Actually if false when entering, it might remain false or if another basket? There is only one basket on exit; downstream takes it, X9 false. It cannot become true unless we place. So no re-occupy. Good.
State S_TO_EXIT: if X9 true (unexpected), wait.

State 12 S_PLACE:
- Y7 := FALSE; Y6 := FALSE (at exit). Wait X9 true. Transition state S_AFTER_PLACE? We can directly in state 12 when X9 true: placed_count := placed_count+1; if X3 true then state S_SOAK ELSE state S_IDLE. But need not move arm? It is at exit empty. If X3 true, S_SOAK will move Y4 to furnace. Good. If no X3, S_IDLE.
But what if X9 true and X3 true? Next basket in furnace. Move to furnace. Good.

State S_IDLE (0):
- No arm basket ideally. But could have X9 true (exit occupied) and X3 false (furnace empty) and X0 false (no more). Then completion: wait X9 false. If X9 false and X3 false and X0 false/D5=0: done (no outputs, Y10 maybe true). Need maybe stop? Program continues, no action. Completion condition likely checked by plant when exit clear and all done. We can just idle.
- If X3 true: go S_SOAK (furnace basket).
- If X7 true or X8 true or X9? If arm holding or immersed but state idle (desync), go appropriate: IF X8 THEN S_IMMERSION; ELSIF X7 THEN S_CARRY_TO_TANK? But if at exit? Could go S_RAISE? Use fallbacks to avoid deadlock:
   IF X8 THEN state := S_LOWER? If immersed, S_IMMERSION.
   ELSIF X7 THEN IF X5 THEN S_RAISE ELSIF X4 THEN S_PICK? hard. But should not happen.
- If X3 false and X7 false:
   IF X0 AND D5>0: need load. But before load, door may be closed. Need ensure arm not empty at furnace. If X4 AND NOT X7, move arm to tank first. We can implement substate? Use state 0 and output Y4/Y5? Maybe:
      IF X4 AND NOT X7 THEN
          Y4:=FALSE; Y5:=TRUE; (move to tank)
          -- but if door open? close? Y1 false? In idle, door should closed. If X2 true and arm empty at furnace, we need move arm, but loader cannot load. We can close door? If door open, Y1 false. Arm can travel? Door open maybe okay. We'll set Y1:=FALSE to close? But if door open and arm at furnace, closing might hit? It's empty, but doorway? Better move arm first, keep door open? Loader waiting. We can keep Y1 true? If door open, arm can travel to tank. Then load. But if door open and furnace empty, no heat. Fine.
          state remains 0, wait X5.
      ELSE
          IF NOT X2 THEN Y1:=TRUE ELSE Y1:=FALSE? Wait, to load need door open. If X2 false, set Y1 true. If X2 true and furnace empty and loader ready and arm not at furnace empty, start load: state S_LOAD, M_load_active true, capture recipe, Y3 true.
   But if X9 true (exit occupied) and X0 true, can we load next while previous on exit? Yes, if furnace empty and arm empty. But in our cycle, next loaded during pick, so not. But fallback okay. Need ensure arm not at furnace empty. If arm at exit, okay. Door open, load.
   What if X3 false, X0 true, but X9 true and arm at furnace empty? Move arm to tank. Good.
- If X3 false, X0 false, X9 true: wait exit clear. If X9 false and no baskets: complete.
- Need D30 setpoint. If no recipe known yet and D0>0, set.

State S_LOAD (1):
- Y1 := TRUE (door open). Y3 := TRUE (loading). Other Y false.
- Capture recipe should happen at entry. But if state remains, don't overwrite. Need entry action. In ST, we can when transition from IDLE to LOAD set variables. Similarly in PICK_LOAD load next.
- When X3 true: M_load_active false, state S_CLOSE_LOAD.

State S_CLOSE_LOAD (2):
- Y1 := FALSE; wait X1. When X1 true: state S_SOAK.
- Could start arm move to furnace in S_SOAK.

State S_SOAK (3):
- Y1 := FALSE.
- If X3 false? If no furnace basket but state soak, maybe go S_IDLE or if X7 go carry. But should have X3.
- Soak timer: IF X3 AND X1 (door closed) AND ABS(D10 - furnace_recipe*10) <= 60 THEN soak_ms := soak_ms + 10.
- Hold timer: IF X3 AND soak_ms >= soak_target AND NOT Y1? and door not open? THEN hold_ms += 10. But we can just in state 3: IF soak_complete AND X1 THEN hold_ms += 10. Since door closed. If door open, state not 3. If X1 false due to door moving? state 3 door should closed. Use X1 to be safe.
- Arm movement: If NOT X7 (arm empty) and NOT X4 then Y4 := TRUE; else Y4:=FALSE. But if arm in transit, X4 false, keep Y4. If arm at furnace, clear. If arm not at furnace but X7 true (shouldn't), maybe follow carry: IF X7 THEN state S_CARRY_TO_TANK? But if X7 true at furnace door closed? Could be after pick but state not. We'll add fallback: IF X7 OR X8 THEN state := S_CARRY_TO_TANK? But if X8 true, S_LOWER/IMMERSION. Use: IF X8 THEN state := S_IMMERSION; ELSIF X7 THEN IF X5 THEN state := S_RAISE ELSIF X4 THEN state := S_PICK? Hard. But unlikely.
- Preconditions for start pick: X3 true, door closed X1, soak_complete (soak_ms >= target), arm at furnace X4, NOT X7, tank ready (X10, X11, D12 <= 4000), maybe X0? no. Also ensure no load active. If all true: state := S_PICK_OPEN; quench_ms := 0; M_load_next := FALSE? We'll set later. Also maybe M_pick? no.
- What if soak_complete and tank not ready; hold_ms increments. If hold exceeds D3, fail. We can't do anything. Could we load next? No current in furnace. Could we set D30? no.

Need ensure arm at furnace before door open. In S_SOAK, if arm at furnace but door closed, okay. If arm not, move. The soak timer continues during arm move. Good.

State S_PICK_OPEN (4):
- Y1 := TRUE. quench_ms += 10. Wait X2. If X2 true: state S_PICK; (recipe transfer maybe here).
- Could start quench timer at entry. Set quench_ms:=0 when entering from S_SOAK. Good.

State S_PICK (5):
- Y1 := TRUE; Y7 := TRUE; X2 should true. quench_ms += 10.
- At entry transfer arm variables from furnace variables. Need do once. Could in transition from 4 to 5 set arm_recipe := furnace_recipe etc. Also set M_load_next := X0 AND D5>0? But D0-D4 still show next; if we set here, okay. If D0-D4 update later? They already show next after previous load. Use X0 AND D5>0. But if X0 false now but becomes true later, state 6 can dynamically load. Set M_load_next := X0 AND D5>0.
- Wait X7 true. If X7 true: state S_PICK_LOAD_CARRY.

State S_PICK_LOAD_CARRY (6):
- Y1 := TRUE until close condition; Y7 := TRUE; Y5 := TRUE? Set Y5 := NOT X5? Since arm at furnace, to tank. Use IF NOT X5 THEN Y5 := TRUE ELSE Y5 := FALSE. This will keep until tank.
- quench_ms += 10.
- Load next logic:
   IF NOT X3 AND X2 AND (X0 OR D5>0) AND NOT (X4 AND NOT X7) THEN
       IF NOT M_load_active THEN
           -- start load: capture D0-D4 into furnace variables, reset soak/hold, M_load_active := TRUE;
       END_IF;
   END_IF;
   IF X3 THEN M_load_active := FALSE; END_IF; // loading complete (furnace occupied)
   Y3 := M_load_active;
But if M_load_active false and X0/D5>0, start. If D5>0 but X0 false, we might wait; condition (X0 OR D5>0) true, but if X0 false we shouldn't start load because no presented? It says X0 = loader: a basket is presented. Y3 pushes presented basket. So require X0 true to start. But to avoid closing, use (X0 OR D5>0) as wait condition. So start only if X0 true. If D5>0 but X0 false, wait. Good.
   Start condition: IF NOT M_load_active AND NOT X3 AND X2 AND X0 AND NOT (X4 AND NOT X7) THEN start.
   Wait condition for close: IF (M_load_next OR M_load_active OR X3?)? Actually if X0 OR D5>0 and X3 false, we want wait even if M_load_active false. But if D5=0/X0 false, close. So close_allowed := (NOT X0 AND D5 <= 0) OR X3; AND NOT X4. But what if X0 true but D5=0? D5 should 0. Use X0 OR D5>0.
   close_allowed := (NOT (X0 OR D5>0) OR X3) AND NOT X4.
   But if X0 true and M_load_active false because arm empty at furnace (X4 true NOT X7), we shouldn't start load; close_allowed? X0 true and X3 false => false, so wait. But if X4 true NOT X7, arm empty at furnace; we cannot load. We need move arm away? But in state 6, arm just picked and X7 true, so not empty. If it left, X4 false. So okay. If somehow arm empty at furnace, we are stuck. Could handle: IF X4 AND NOT X7 AND NOT X7? But X7 false, no basket? Shouldn't. Could set Y5 to tank and Y7 false? But no basket. Not needed.
- Transition: IF close_allowed THEN state := S_CARRY_TO_TANK; M_load_active := FALSE; (Y3 will clear). But if X3 true (next loaded), good. If X3 false no next.

But wait: In state 6, Y5 := NOT X5. If X5 true (arm at tank), Y5 false. close_allowed includes NOT X4 (true). If no next, close and go S_CARRY. If next not loaded but X0 false, close. Good.

Need ensure M_load_next not necessary. We can remove. Use dynamic X0/D5. But if X0 becomes false after load starts? M_load_active true, X3 false until load complete. close_allowed: (NOT (X0 OR D5>0) OR X3) AND NOT X4. If X0 becomes false and D5=0 after load start? D5 maybe decremented at load start, so X0 false? But X3 false, close_allowed would become true before loading complete, causing door close while loading. We need use M_load_active to prevent close until X3 if load started. So close_allowed := ((NOT (X0 OR D5>0)) OR X3 OR M_load_active?) Wait if M_load_active true, X3 will be true after 5s. We must not close until X3 true. So close_allowed := (M_load_active OR X3? no, if M_load_active true, we want false until X3. So close_allowed := (NOT M_load_active AND (NOT (X0 OR D5>0) OR X3)) AND NOT X4? But if X3 true and M_load_active false (loading complete), close allowed. If no load, M_load_active false, X0 false => allowed. If X0 true but not started (X0 true, M_load_active false), not allowed. If X0 false but D5>0 (waiting for presentation), not allowed. If M_load_active true, not allowed. So:
   need_wait_for_loader := M_load_active OR (NOT X3 AND (X0 OR D5>0));
   close_allowed := NOT need_wait_for_loader AND NOT X4;
But if X3 true (furnace has next), need_wait false even if X0 still true? After load, D5 maybe decremented; X0 may show next-next? Actually after loading next, D0-D4 show next-next (if any). X0 could be true if another basket not yet loaded (k+2). But furnace now occupied by k+1, so we cannot load k+2. We should close door even if X0 true. So need_wait should be NOT X3 AND (X0 OR D5>0). If X3 true, no wait. Good. M_load_active true implies X3 false until complete. So need_wait := (X3=FALSE AND (M_load_active OR X0 OR D5>0)). But if X3 false and D5>0 but X0 false, wait. If X3 true, false.
   close_allowed := NOT (NOT X3 AND (M_load_active OR X0 OR D5>0)) AND NOT X4.
Simplify: close_allowed := (X3 OR NOT (M_load_active OR X0 OR D5>0)) AND NOT X4.
But if X3 true and X4 true (arm at furnace) not allowed. Good.
Start load: IF NOT M_load_active AND NOT X3 AND X2 AND X0 AND NOT (X4 AND NOT X7) THEN M_load_active:=TRUE; capture.
Note: If X0 true but D5=0? shouldn't. Could require D5>0 too. Use X0 AND D5>0.
need_wait uses D5>0. If D5>0 but X0 false, wait. If X3 true, close even if D5>0 (there are more baskets but furnace occupied). Good.

But what if D5 input is not reliable and after last load D5 remains 1? Then close_allowed would always wait if X3 false. Need rely? It should update. Use X0 primarily? If X0 false, maybe no presented. But D5 says not yet loaded including presented; if D5>0 and X0 false contradictory. To avoid deadlock, maybe use X0 only for wait? If D5>0 but X0 false, perhaps loader not ready; waiting might be needed. Conditions likely X0 true iff D5>0. Use X0 OR D5>0 for safety. If D5 stale, deadlock. Which is more likely? D5 is plant input, should be correct. Use D5>0.

State S_CARRY_TO_TANK (7):
- Y1 false; Y7 true; Y5 := NOT X5. quench_ms += 10. If X5 true: state S_LOWER.
- If X7 false? Shouldn't; if basket dropped? fail. Could if NOT X7 and X3? no.

State S_LOWER (8):
- Y8 := TRUE if ready? Let's set ready := X10 AND X11 AND D12 <= 4000 AND X5; IF ready THEN Y8 := TRUE ELSE Y8 := FALSE.
- If X8 true: state S_IMMERSION; immersion_ms:=0.
- quench_ms += 10 if NOT X8.
- Y7? Should remain TRUE? During lowering, grip on. Set Y7 := TRUE. Even if X7 maybe false, grip on. Good.

State S_IMMERSION (9):
- Y8 := TRUE; Y7 := TRUE? Keep grip. If X8 false, Y8 true may be lowering. okay.
- immersion_ms: IF X8 AND X11 THEN immersion_ms := immersion_ms + 10 ELSE immersion_ms := 0.
Should we require X10? If water level drops during immersion, maybe not. But if X10 false, circulation running? Could be. The spec only requires level at moment. But to be safe, maybe require X10 for counting? If level false, immersion not safe? Not listed. If we reset due to X10 false, may delay and fail time. Better not require X10. Use X8 AND X11. X11 should true. If X11 false, reset.
- Transition if immersion_ms >= arm_immersion*1000: state S_RAISE. (Y8 will be cleared next scan.)

State S_RAISE (10):
- Y8 := FALSE; Y7 := TRUE.
- If X5 AND NOT X8 AND X7:
   IF NOT X9 THEN state S_TO_EXIT ELSE state remains.
- What if X7 false but NOT X8? Could use X7 OR NOT X5? But to be safe, require X7. If X7 not true, maybe waiting. Could also if NOT X8 AND X5 AND (X7 OR (X9? no)). We'll trust X7.
- If X8 true, still raising/lowering? Wait.

State S_TO_EXIT (11):
- Y7 := TRUE; Y6 := NOT X6.
- If X6 AND NOT X9: state S_PLACE.
- If X6 AND X9: wait (but we tried to only enter when X9 false; could become true? no).
- If not X6, keep moving.

State S_PLACE (12):
- Y7 := FALSE; Y6 := FALSE.
- Wait X9 true. If X9 true: placed_count := placed_count + 1; IF X3 THEN state S_SOAK ELSE state S_IDLE.
But what if X9 true and X3 false and X0 true (fallback load)? S_IDLE will load.

Completion: In S_IDLE, if X3 false, X7 false, X9 false, NOT (X0 AND D5>0): do nothing. But placed_count? Not needed. Could set Y10 false? No.

Need ensure when all baskets done, Y10 maybe true, D30 recipe. Fine.

Potential issue: In S_IDLE, if X9 true (exit occupied) and X3 true (furnace basket) but state S_IDLE? This could happen if after place we went S_SOAK, not idle. But fallback.

Need handle first scan: state=0. D30 set. Y10 true. If D0 recipe. X0 true, D5>0, X3 false, X7 false, X4? initial arm at tank X5 true. In S_IDLE, X4 false, so start open door if not X2. But initial door closed X1 true X2 false. So Y1 true. Wait X2. Then start load. Good. But loading first basket while furnace at recipe and door open: door open heat loss for 3-6s + load 5s, then close. This reduces temp maybe 1-2C? At 530, 1.7C/s * ~8s = 13C. Plus cold basket drop? Loading cold basket pulls air down 60-120. So soak timer will wait until reheated within 6. Good.

But could we reduce door open time by having door already open? Initial closed. Need open. Fine.

Need capture recipe before D0-D4 update. In S_IDLE start load: set furnace_recipe := D0, etc. But D0-D4 might be presented. If D0=0? no. Use IF D0 > 0. But if recipe all same, could use recipe_global. We'll store.

When loading next in S_PICK_LOAD, D0-D4 show next. Capture into furnace variables, overwriting current furnace recipe. But we have already transferred current to arm variables in S_PICK. Good.

Need ensure arm variables set for first pick. In S_PICK entry. Good.

Need ensure soak_ms for first basket starts after load? We can reset at load start. But soak only counts when door closed and temp within band. It may count a few ms before door closed? State S_LOAD door open, no. S_CLOSE_LOAD door closing X1 false, no. S_SOAK door closed. Good.

Need ensure hold_ms reset for each basket. Set at load start. If basket loaded while current in arm, soak_ms/hold_ms reset. Good.

Need ensure quench_ms reset at door start. In transition to S_PICK_OPEN set quench_ms:=0. Good. It counts during S_PICK_OPEN, S_PICK, S_PICK_LOAD, S_CARRY, S_LOWER until X8. If we wait in S_PICK_LOAD for loader with door open, quench delay counts. But D2 is enough if tank ready and arm ready; loading next may take 5s, but D2 from door start to immersion. Wait, if we keep door open and wait for loader before closing, arm may be at tank; we can lower while door open. The quench delay does not require door closed. It only counts to immersion. So waiting for loader in state 6 before closing doesn't delay immersion if arm at tank; we can transition to S_CARRY only after close, but if arm at tank and state 6 waiting loader, we are not lowering. That could add delay! Important. In state 6, we planned to wait for loader before going to S_CARRY/lower. But we could lower current basket while door open and loader loading next? Is that allowed? Arm at tank, door open at furnace, loader pushing next into furnace. Current arm at tank can lower. The quench delay is tighter; we should not wait for next load to lower current. The door can remain open while current lowers/immerses; next load takes 5s, but lower takes 2-4s. We can overlap. Our state 6 waiting for X3 before S_CARRY would delay lower by up to 5s, possibly exceed D2. Need redesign: After pick complete, arm to tank. As soon as arm at tank, we should lower current, even if door still open and next loading not complete. The loader can load next in parallel. So we cannot gate S_LOWER on door close/next load. We need concurrent states or allow state to progress to tank/lower while load active. The door close can happen later after X3 true and arm not at furnace. But state machine single cannot both wait X3 and lower.

Need restructure to allow load next in parallel with arm carry/lower. We need track load_active independent of arm state. The arm state can move furnace->tank->lower while door open and load active. Door close should occur when load complete and arm not at furnace, but can happen while arm at tank. We can have a "door close pending" logic separate.

Thus state machine should not wait for load before going to tank. Instead, after pick complete, start arm to tank and start load next. Then transition to S_CARRY_TO_TANK as soon as X4 false (arm left furnace) maybe, even if load active. The door remains open until load complete? But if we set Y1 false too early while loading, loader not fully open. So door close condition: NOT X4 AND X3 (if load active or next existed) or no next. But we can let state S_CARRY handle door: It can keep Y1 true while load_active or (X0/D5>0 and X3 false), and set false when condition met. It can also lower when X5 true. That solves concurrency.

So modify:
State 6 S_PICK_LOAD (pick complete) only briefly? Maybe merge into S_CARRY_TO_TANK with load handling. Let's define state 5 S_PICK (pick), then state 6 S_ARM_TO_TANK_LOAD (arm carrying to tank, load next in progress, door open/closing). This state handles Y5, Y3, Y1, Y7, and transitions to S_LOWER when X5 true (arm at tank) regardless of door/load? But if door still open and load active, can lower? Yes. Is it safe to lower while door open? Arm at tank, door at furnace. Yes. So transition to S_LOWER when X5 true. But what if arm at tank and load not complete; state S_LOWER will lower current. Door close can be handled in S_LOWER too? We need keep door open until X3 true if load active. So in S_LOWER, we can also manage Y1/Y3. But S_LOWER's main is Y8. We can include door close logic there. Or create a global door logic based on flags.

Maybe use global variables for arm_process and furnace_load_process. But simpler: allow Y1/Y3 control in multiple states based on M_load_active and X3.

Define M_load_active: true from load start (either initial S_LOAD or next in S_ARM_TO_TANK) until X3 true.
Define M_load_was_requested? If X0/D5>0 and X3 false, we want door open. But if load active, M_load_active true. If not active but X0/D5>0 and furnace empty, we should start load (if door open and arm not empty). In arm to tank state, if door open and X0 true, start load. If no next, no.

Door open needed conditions:
- Loading a basket (initial or next) in progress: M_load_active true.
- Door open for pick: states S_PICK_OPEN, S_PICK, S_ARM_TO_TANK maybe until pick complete? Actually after pick complete, door can remain open for load. If no next, we can close once arm left furnace.
- If no load and no pick, door closed.

We can implement Y1 in each state:
- S_IDLE: open if need load and not X2.
- S_LOAD: Y1 true.
- S_CLOSE_LOAD: Y1 false.
- S_SOAK: Y1 false.
- S_PICK_OPEN: Y1 true.
- S_PICK: Y1 true.
- S_ARM_TO_TANK: Y1 := (M_load_active OR (NOT X3 AND (X0 OR D5>0)) OR NOT X4?) Wait after pick complete, before arm left furnace, door must stay open? To close door, arm must not be at furnace? If arm at furnace holding, closing maybe bad. So keep open while X4 true (arm at furnace) even if no next. So Y1 true if (M_load_active OR (NOT X3 AND (X0 OR D5>0)) OR X4). Once X4 false and no need load, set false. But if X4 false and no next, close. If X4 false and next not loaded but X0/D5>0, keep open to load. If X4 false and load active, keep open until X3. Good.
- S_LOWER: Arm at tank, X4 false. Door should be open only if load active or (X0/D5>0 and X3 false). If next loaded X3 true, close. So Y1 := M_load_active OR (NOT X3 AND (X0 OR D5>0)). If false, close. But if no next and M_load_active false, close. Good.
- S_IMMERSION, S_RAISE, S_TO_EXIT, S_PLACE, S_AFTER: Y1 false.
This allows door to close after load complete even while arm lowering/immersed.

Need Y3 load logic global maybe:
- M_load_active true means Y3 true.
- Start load in S_LOAD (initial) and in S_ARM_TO_TANK (next) when door open (X2), furnace empty (NOT X3), loader presented (X0 AND D5>0), and arm not empty at furnace (NOT (X4 AND NOT X7)). In S_IDLE also start initial load.
- Clear M_load_active when X3 true.
But initial S_LOAD state could be replaced by global load in S_IDLE: If door open and conditions, set M_load_active true, state S_LOAD? We need wait X3 before closing. Could use state S_LOAD to manage Y1 true and Y3 true. But for next load, we are in arm states. We can use M_load_active across states.

Maybe remove S_LOAD state? Use M_load_active and states:
- In S_IDLE, if need load, open door. When X2 and conditions, set M_load_active true, capture recipe. State S_LOADING (just to wait X3 and keep door open). But for next load, we can be in S_ARM_TO_TANK with M_load_active true. So S_LOADING only for initial load when arm not carrying. We can keep.

Now arm states:
After pick complete (X7 true), transition to S_ARM_TO_TANK. In S_ARM_TO_TANK:
- Y7 true.
- Y5 := NOT X5 (move to tank). (If already at tank? no)
- Start next load if conditions: IF NOT M_load_active AND NOT X3 AND X2 AND X0 AND D5>0 AND NOT (X4 AND NOT X7) THEN capture furnace recipe, M_load_active:=TRUE.
- Y3 := M_load_active; if X3 true M_load_active:=FALSE.
- Y1 := M_load_active OR (NOT X3 AND (X0 OR D5>0)) OR X4; (keep open until arm left and no load)
- quench_ms += 10.
- If X5 true: state S_LOWER. (Arm at tank; can lower even if door open/load active.)
But what if X5 true before door closed? S_LOWER will manage Y1. Good.

State S_LOWER:
- Y7 true, Y8 true if ready.
- Y3 := M_load_active; if X3 true clear.
- Y1 := M_load_active OR (NOT X3 AND (X0 OR D5>0)); (X4 false because at tank)
- quench_ms +=10 until X8.
- If X8 true: state S_IMMERSION.
But if water not ready, we wait; door close logic continues.

State S_IMMERSION:
- Door should close if load complete. We can set Y1 false (no load active? Could load active still? Next load takes 5s; immersion starts maybe after 2-4s lower; load likely complete? Pick 3 + travel 4-8 + lower 2-4 = 9-15s. Load started at pick complete, 5s, so complete before lower usually. But if arm travel fast 4, lower 2, total 9; load complete at 5, so yes. If no next, false. But for robustness, handle M_load_active: Y3 := M_load_active; if X3 true clear. Y1 := M_load_active OR (NOT X3 AND (X0 OR D5>0)); But during immersion, if load active (unlikely), keep door open. If no, close.
- Y8 true, Y7 true.
- immersion count.
- Transition to S_RAISE when done.

State S_RAISE:
- Y8 false, Y7 true.
- Y1 false (load should complete). But handle M_load_active? If somehow active, Y3 true and Y1? Could. But not.
- Wait raised and exit free, then S_TO_EXIT.

State S_TO_EXIT, S_PLACE: Y1 false, Y3 false.

This concurrent approach better.

Need ensure quench delay counts until X8. We increment in S_PICK_OPEN, S_PICK, S_ARM_TO_TANK, S_LOWER. In S_LOWER, if waiting water ready, counts. At X8 true, stop. Good.

Need ensure hold timer counts in S_SOAK. It should stop when door starts open. State S_SOAK transitions to S_PICK_OPEN, so stop.

Need ensure soak timer for next basket during current quench: In states after load next (S_ARM_TO_TANK, S_LOWER, S_IMMERSION, etc.), the furnace has next basket (X3 true). Should soak timer count while door closed and temp within band. Our soak timer currently only in S_SOAK state. But after next loaded and door closed while current in tank, soak timer should continue. We need count soak in all states where X3 true and door closed and temp band, regardless of state. Similarly hold timer after soak complete. So make global timing updates at top based on inputs/state, not only S_SOAK.

Global per scan after state? We can update timers in a section that applies when furnace basket present (X3 true) and door closed (X1 true) and not loading? Soak: IF X3 AND X1 AND ABS(D10 - furnace_recipe*10) <= 60 THEN soak_ms += 10. But if state is S_LOAD/S_ARM with door open, X1 false, no count. If door closed, count. This includes S_SOAK, S_ARM (after door close), S_LOWER, S_IMMERSION, S_RA
