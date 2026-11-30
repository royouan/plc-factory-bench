PROGRAM BatchOvenRobot

VAR
    lastX1        : BOOL;
    lastD2        : INT;

    ovenSlots     : ARRAY[1..4] OF BOOL;
    rackPlaces    : ARRAY[1..6] OF BOOL;
    slotPartTemp  : ARRAY[1..4] OF DINT;
    slotPartType  : ARRAY[1..4] OF INT;
    slotBakeTime  : ARRAY[1..4] OF DINT;

    pyrometer     : ARRAY[1..6] OF DINT;
    rackPartType  : ARRAY[1..6] OF INT;
    rackBakeTime  : ARRAY[1..6] OF DINT;
    rackPartTemp  : ARRAY[1..6] OF DINT;

    i             : INT;
    temp          : DINT;
    partType      : INT;
    loadSlot      : INT;
    unloadSlot    : INT;
    unloadPlace   : INT;
    sendPlace     : INT;
    minPlace      : INT;
    maxBakeTime   : DINT;
    minTemp       : DINT;

    prevX0        : BOOL;
    prevX10       : BOOL;
    prevX11       : BOOL;
    prevX12       : BOOL;
    prevX13       : BOOL;

    firstScan     : BOOL := TRUE;
END_VAR

(* Initialize on first scan *)
IF firstScan THEN
    firstScan := FALSE;
    Y1 := FALSE;
    D20 := 0;
    D21 := 0;
    D22 := 0;
    lastX1 := X1;
    lastD2 := D2;
    prevX0 := X0;
    prevX10 := X10;
    prevX11 := X11;
    prevX12 := X12;
    prevX13 := X13;
    RETURN;
END_IF;

(* Read inputs into local arrays *)
ovenSlots[1] := X10;
ovenSlots[2] := X11;
ovenSlots[3] := X12;
ovenSlots[4] := X13;

rackPlaces[1] := X20;
rackPlaces[2] := X21;
rackPlaces[3] := X22;
rackPlaces[4] := X23;
rackPlaces[5] := X24;
rackPlaces[6] := X25;

(* Initialize part temps for new loads based on pyrometer readings at rack places *)
(* Actually, for oven slots, we initialize when a part enters. We track this via state changes. *)

(* Read pyrometers for rack places *)
pyrometer[1] := D40;
pyrometer[2] := D41;
pyrometer[3] := D42;
pyrometer[4] := D43;
pyrometer[5] := D44;
pyrometer[6] := D45;

(* Detect slot occupancy changes to initialize part state *)
(* Load completed: X10..X13 rose *)
IF X10 AND NOT prevX10 THEN
    ovenSlots[1] := TRUE;
    slotPartTemp[1] := 250; (* 25.0 C * 10 *)
    slotBakeTime[1] := 0;
    IF D0 > 0 AND D0 < 4 THEN
        slotPartType[1] := D0;
    END_IF;
END_IF;
IF X11 AND NOT prevX11 THEN
    ovenSlots[2] := TRUE;
    slotPartTemp[2] := 250;
    slotBakeTime[2] := 0;
    IF D0 > 0 AND D0 < 4 THEN
        slotPartType[2] := D0;
    END_IF;
END_IF;
IF X12 AND NOT prevX12 THEN
    ovenSlots[3] := TRUE;
    slotPartTemp[3] := 250;
    slotBakeTime[3] := 0;
    IF D0 > 0 AND D0 < 4 THEN
        slotPartType[3] := D0;
    END_IF;
END_IF;
IF X13 AND NOT prevX13 THEN
    ovenSlots[4] := TRUE;
    slotPartTemp[4] := 250;
    slotBakeTime[4] := 0;
    IF D0 > 0 AND D0 < 4 THEN
        slotPartType[4] := D0;
    END_IF;
END_IF;

(* Detect rack place occupancy changes to initialize part state from pyrometer *)
(* We need to capture the pyrometer value at the moment the part appears *)
(* Since pyrometer is an input, we just copy it to internal state when place becomes occupied *)

(* However, we need to track which part is at which rack place to know its bake time for sending? *)
(* No, the bake time is already graded when it leaves the oven. *)
(* The rack state is only needed to check if a place is empty for unloading. *)
(* The pyrometer is only needed to check if a part is cool enough to send. *)
(* So we just need to know which places are occupied. The pyrometer inputs D40-D45 are always available. *)

(* Update internal model of part temperatures in oven *)
(* Oven air temp in D10 (0.1 C) *)
(* Part temp follows first order lag. dt = 0.1 s *)
(* T_new = T_old + (T_air - T_old) * dt / tau *)
(* In 0.1 C units:
(* T_air = D10
(* T_part = slotPartTemp[i]
(* tau in scans: 150s / 0.1s = 1500 scans for type 1
(*               250s / 0.1s = 2500 scans for type 2
(*               400s / 0.1s = 4000 scans for type 3

(* To avoid floating point, use integer arithmetic carefully.
(* Delta = (T_air - T_part) * dt / tau
(* We are in 0.1 C units. dt/tau is a small fraction.
(* Let's use REAL for simplicity? The spec says REAL is supported.
(* But to be safe and accurate, let's use integer math with scaling.
(* Actually, REAL is listed as supported. Let's use REAL for temperature calculation.

(* Convert to REAL *)
VAR
    tAir    : REAL;
    tPart   : REAL;
    tau     : REAL;
    dt      : REAL := 0.1;
    iType   : INT;
    newTemp : REAL;
END_VAR

tAir := DINT_TO_REAL(D10) * 0.1; (* Convert 0.1C units to C *)

FOR i := 1 TO 4 DO
    IF ovenSlots[i] THEN
        tPart := DINT_TO_REAL(slotPartTemp[i]) * 0.1;
        
        CASE slotPartType[i] OF
            1: tau := 150.0;
            2: tau := 250.0;
            3: tau := 400.0;
            ELSE: tau := 150.0;
        END_CASE;
        
        newTemp := tPart + (tAir - tPart) * dt / tau;
        slotPartTemp[i] := TRUNC(newTemp * 10.0);
        
        (* Update bake time if part is at or above 180 C *)
        IF slotPartTemp[i] >= 1800 THEN (* 180.0 C *)
            slotBakeTime[i] := slotBakeTime[i] + 1; (* 0.1 s per scan *)
        END_IF;
    END_IF;
END_FOR;

(* Handle Robot Job Completion *)
(* Detect rising edge of X1 to falling? No, X1 is on while job runs.
(* We detect completion by falling edge of X1. *)
(* Wait, the spec says "X1 is on while a job runs".
(* So when a job finishes, X1 goes from TRUE to FALSE.
(* Also D2 shows the last job finished.

(* Let's detect falling edge of X1. *)
IF NOT X1 AND lastX1 THEN
    (* A job just finished. D2 contains the job type. *)
    CASE D2 OF
        1:
            (* Load finished. The part is now in the slot D21. *)
            (* We already handled the slot occupancy rising edge, but let's make sure.
               The rising edge of the slot X input might have happened before X1 went low.
               The sequence: Robot starts (Y1 pulse), X1 goes high.
               During job, at some point the slot becomes occupied.
               At the end of job, X1 goes low.
               So by the time X1 goes low, the slot X input is already high.
               Our rising edge detection for slots (prevX10, etc.) will handle initialization.
            
        2:
            (* Unload finished. The part is now at rack place D22. *)
            (* The slot D21 is now empty. The rack place D22 is now occupied. *)
            (* We need to transfer the bake time and type to the rack state?
               Actually, we don't need to track bake time in the rack.
               The bake time is a property of the part.
               But we need to know which rack place has which part's bake time?
               No, the bake time is graded when the part leaves the oven.
               The safety check for sending is only temperature.
               So we don't need to track bake time per rack place.
            
            (* However, we DO need to know the part type if we want to simulate cooling?
               No, cooling is handled by the plant via pyrometer inputs.
               We just read the pyrometer to check temp.
            
            (* So for job 2, we just note that the rack place is now occupied.
               Our rising edge detection for rack places isn't implemented yet.
               Let's add it.
            
        3:
            (* Send finished. The part is gone from rack place D22. *)
    END_CASE;
    
    lastD2 := D2;
END_IF;

(* We need to detect rack place occupancy rising edges to initialize rackPartTemp? *)
(* We don't actually need to track the temperature in the rack internally,
   because the pyrometer inputs D40-D45 are always available.
   We just need to know if a place is occupied to avoid double unloading or sending from empty.
   The inputs X20-X25 tell us that directly.

(* Let's refine the logic. We don't need internal rack state for temp.
   We just use the inputs.

(* Now, decide the next action. *)

Y1 := FALSE; (* Default: no job start this scan *)

IF NOT X1 THEN
    (* Robot is idle. Check if we can start a job. *)
    
    (* Priority: 
       1. Send parts from rack to outfeed if they are cool enough (<= 50 C).
          This is important to free up rack space.
       2. Unload parts from oven if they are done baking (or even if not, to prevent overbaking? 
          Spec: "at most 210 s". If we don't unload, they might overbake.
          But we also need to make sure they are at least 120 s baked.
          So unload when bake time is between 1200 and 2100 (120s to 210s).
          Actually, if a part has been baking for < 120s, we should not unload it yet.
          If it has been baking for > 210s, it's already overbaked (failure).
          So we should unload as soon as bake time >= 1200 (120s) AND < 2100 (210s).
          Ideally, we want to unload right when it hits 120s to be safe.
          
          However, if we unload too early, it might not be 120s.
          We check slotBakeTime[i] >= 1200.
          And we should ensure it's not over 2100. If it is, it's already a failure.
          So we unload when slotBakeTime[i] >= 1200.
          
          What if multiple slots are ready? Pick the one with the longest bake time?
          Or the first one? Let's pick the first ready slot (1, then 2, etc.).
          
       3. Load parts from infeed to oven if there is a waiting part and an empty slot.
    *)
    
    (* Priority 1: Send from rack *)
    (* Check rack places 1 to 6. If occupied and pyrometer <= 500 (50.0 C), send it. *)
    sendPlace := 0;
    FOR i := 1 TO 6 DO
        IF rackPlaces[i] THEN
            temp := pyrometer[i];
            IF temp <= 500 THEN
                sendPlace := i;
                EXIT;
            END_IF;
        END_IF;
    END_FOR;
    
    IF sendPlace > 0 THEN
        D20 := 3;
        D21 := 0;
        D22 := sendPlace;
        Y1 := TRUE;
    END_IF;
    
    (* Priority 2: Unload from oven *)
    IF NOT Y1 THEN
        unloadSlot := 0;
        FOR i := 1 TO 4 DO
            IF ovenSlots[i] AND slotBakeTime[i] >= 1200 THEN
                unloadSlot := i;
                EXIT;
            END_IF;
        END_FOR;
        
        IF unloadSlot > 0 THEN
            (* Find an empty rack place *)
            unloadPlace := 0;
            FOR i := 1 TO 6 DO
                IF NOT rackPlaces[i] THEN
                    unloadPlace := i;
                    EXIT;
                END_IF;
            END_FOR;
            
            IF unloadPlace > 0 THEN
                D20 := 2;
                D21 := unloadSlot;
                D22 := unloadPlace;
                Y1 := TRUE;
            END_IF;
        END_IF;
    END_IF;
    
    (* Priority 3: Load from infeed *)
    IF NOT Y1 THEN
        IF X0 AND D0 > 0 AND D1 > 0 THEN
            (* Find an empty oven slot *)
            loadSlot := 0;
            FOR i := 1 TO 4 DO
                IF NOT ovenSlots[i] THEN
                    loadSlot := i;
                    EXIT;
                END_IF;
            END_FOR;
            
            IF loadSlot > 0 THEN
                D20 := 1;
                D21 := loadSlot;
                D22 := 0;
                Y1 := TRUE;
            END_IF;
        END_IF;
    END_IF;
END_IF;

(* Update previous states *)
lastX1 := X1;
prevX0 := X0;
prevX10 := X10;
prevX11 := X11;
prevX12 := X12;
prevX13 := X13;

END_PROGRAM
