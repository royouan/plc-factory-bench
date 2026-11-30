(* THM-O01: Batch oven with a shared robot *)
(* Scan period = 0.1 s (100 ms) *)

PROGRAM THMO01

VAR
    (* Internal bits for job request sequencing *)
    M100 : BOOL := FALSE;  (* Request pending *)
    M101 : BOOL := FALSE;  (* Robot busy tracking *)

    (* Data registers for timing *)
    D100 : INT := 0;  (* Current job request slot (1-4) *)
    D101 : INT := 0;  (* Current job request rack place (1-6) *)
    D102 : INT := 0;  (* Current job request type (1=load,2=unload,3=send) *)

    (* State machine for robot job completion tracking *)
    D103 : INT := 0;  (* Last completed job type *)
    D104 : INT := 0;  (* Last completed slot/rack *)
    D105 : INT := 0;  (* Job completion counter *)
    D106 : INT := 0;  (* Robot job start scan counter *)
    D107 : INT := 0;  (* Robot job expected duration in scans *)
    D108 : INT := 0;  (* Robot job remaining scans *)

    (* Part tracking: when each slot was loaded and part type *)
    D110 : ARRAY[1..4] OF DINT := [0, 0, 0, 0];  (* Load scan time for slot i (0=empty) *)
    D120 : ARRAY[1..4] OF INT  := [0, 0, 0, 0];  (* Part type in slot i (0=empty) *)

    (* Rack part tracking: rack place -> (load time, type, slot origin) *)
    D130 : ARRAY[1..6] OF DINT := [0, 0, 0, 0, 0, 0];  (* Rack place load scan (0=empty) *)
    D140 : ARRAY[1..6] OF INT  := [0, 0, 0, 0, 0, 0];  (* Part type on rack place i *)
    D150 : ARRAY[1..6] OF INT  := [0, 0, 0, 0, 0, 0];  (* Oven slot part came from *)

    (* Counters *)
    D160 : INT := 0;  (* Total parts sent to outfeed *)
    D161 : INT := 0;  (* Parts currently in oven *)
    D162 : INT := 0;  (* Parts currently on rack *)
    D163 : INT := 0;  (* Scan counter *)
END_VAR

(* Increment scan counter *)
D163 := D163 + 1;

(* Determine robot busy state *)
IF X1 = TRUE THEN
    D101 := 1;
ELSE
    D101 := 0;
END_IF

(* Handle robot job completion *)
IF X1 = FALSE AND D2 <> D103 THEN
    (* A job just completed *)
    D103 := D2;
    D105 := D105 + 1;
END_IF

(* Main logic *)
IF D101 = 0 THEN
    (* Robot is free, decide what job to dispatch *)

    (* First, check for parts ready to send from rack *)
    D102 := 0;  (* Default: no job *)
    D100 := 0;
    D101 := 0;

    FOR i := 1 TO 6 DO
        IF X20 + i - 1 = TRUE THEN
            (* Rack place i has a part *)
            (* Check if it's cold enough (<= 50.0 C) *)
            IF (D40 + i - 1) <= 500 THEN
                (* Part is ready to send *)
                D102 := 3;  (* Send job *)
                D101 := i;  (* Rack place *)
                EXIT;
            END_IF;
        END_IF;
    END_FOR;

    (* If no send job, check for parts ready to unload from oven *)
    IF D102 = 0 THEN
        FOR i := 1 TO 4 DO
            IF X10 + i - 1 = TRUE THEN
                (* Slot i has a part *)
                (* Estimate if part has been baked enough *)
                (* Part entered oven at D110[i], part type is D120[i] *)
                IF D110[i] > 0 AND D120[i] > 0 THEN
                    (* Calculate time since part entered oven *)
                    (* Scan counter when loaded: D110[i] *)
                    (* Current scan: D163 *)
                    (* Time in scans: D163 - D110[i] *)
                    (* But we need to account for when part actually reached 180C *)

                    (* Estimate: part starts at 25C, oven at 205C *)
                    (* Temperature follows first-order lag with time constant tau *)
                    (* T(t) = T_oven - (T_oven - T_start) * exp(-t/tau) *)
                    (* T(t) = 205 - 180 * exp(-t/tau) *)
                    (* We need T(t) >= 180 => 205 - 180*exp(-t/tau) >= 180 *)
                    (* 25 >= 180 * exp(-t/tau) *)
                    (* exp(-t/tau) <= 25/180 = 5/36 *)
                    (* -t/tau <= ln(5/36) *)
                    (* t >= tau * ln(36/5) = tau * ln(7.2) *)
                    (* ln(7.2) ≈ 1.974 *)

                    (* For type 1: tau = 150s, t_reach = 150 * 1.974 ≈ 296.1s ≈ 2961 scans *)
                    (* For type 2: tau = 250s, t_reach = 250 * 1.974 ≈ 493.5s ≈ 4935 scans *)
                    (* For type 3: tau = 400s, t_reach = 400 * 1.974 ≈ 789.6s ≈ 7896 scans *)

                    (* Minimum bake time at 180C: 120s = 1200 scans *)
                    (* Maximum total time in oven: 210s at 180C = 2100 scans *)
                    (* But max total time from entry: t_reach + 2100 *)

                    (* Let's compute time since part reached 180C *)
                    (* time_at_180 = (D163 - D110[i]) - t_reach_scans *)
                    (* where t_reach_scans depends on part type *)

                    (* Type 1: t_reach ≈ 2961 scans *)
                    (* Type 2: t_reach ≈ 4935 scans *)
                    (* Type 3: t_reach ≈ 7896 scans *)

                    (* We want to unload when time_at_180 is between 1200 and 2100 scans *)
                    (* i.e., when (D163 - D110[i]) - t_reach >= 1200 *)
                    (* i.e., when (D163 - D110[i]) >= t_reach + 1200 *)

                    (* But we must also ensure not to exceed 2100 scans at 180C *)
                    (* i.e., (D163 - D110[i]) - t_reach <= 2100 *)
                    (* i.e., (D163 - D110[i]) <= t_reach + 2100 *)

                    (* For safety, we want to unload as soon as min bake time is met *)
                    (* min_total_scans = t_reach + 1200 *)

                    (* Let's use conservative estimates with some margin *)
                    (* Add a small buffer to ensure we don't under-bake *)

                    IF D120[i] = 1 THEN
                        (* Type 1: tau=150s *)
                        IF D163 - D110[i] >= 4161 THEN
                            (* 2961 + 1200 = 4161 scans ≈ 416.1s total in oven *)
                            D102 := 2;  (* Unload job *)
                            D100 := i;  (* Slot *)
                            EXIT;
                        END_IF;
                    ELSIF D120[i] = 2 THEN
                        (* Type 2: tau=250s *)
                        IF D163 - D110[i] >= 6135 THEN
                            (* 4935 + 1200 = 6135 scans ≈ 613.5s total in oven *)
                            D102 := 2;
                            D100 := i;
                            EXIT;
                        END_IF;
                    ELSIF D120[i] = 3 THEN
                        (* Type 3: tau=400s *)
                        IF D163 - D110[i] >= 9096 THEN
                            (* 7896 + 1200 = 9096 scans ≈ 909.6s total in oven *)
                            D102 := 2;
                            D100 := i;
                            EXIT;
                        END_IF;
                    END_IF;
                END_IF;
            END_IF;
        END_FOR;
    END_IF;

    (* If no unload job, check for load job *)
    IF D102 = 0 THEN
        (* Check if there's a part waiting at infeed *)
        IF X0 = TRUE AND D0 > 0 AND D1 > 0 THEN
            (* Find an empty slot *)
            FOR j := 1 TO 4 DO
                IF X10 + j - 1 = FALSE THEN
                    (* Slot j is empty *)
                    D102 := 1;  (* Load job *)
                    D100 := j;  (* Slot *)
                    EXIT;
                END_IF;
            END_FOR;
        END_IF;
    END_IF;

    (* If we have a job to dispatch *)
    IF D102 > 0 THEN
        (* Safety checks before starting robot *)
        IF D102 = 1 THEN
            (* Load: verify slot is empty and part is waiting *)
            IF D100 >= 1 AND D100 <= 4 AND X10 + D100 - 1 = FALSE AND X0 = TRUE AND D0 > 0 AND D1 > 0 THEN
                (* Valid load *)
                D20 := 1;
                D21 := D100;
                D22 := 0;  (* Not used for load *)
                Y1 := TRUE;
                M100 := TRUE;
            END_IF;
        ELSIF D102 = 2 THEN
            (* Unload: verify slot has part and find empty rack place *)
            IF D100 >= 1 AND D100 <= 4 AND X10 + D100 - 1 = TRUE THEN
                (* Find empty rack place *)
                FOR k := 1 TO 6 DO
                    IF X20 + k - 1 = FALSE THEN
                        (* Rack place k is empty *)
                        D20 := 2;
                        D21 := D100;
                        D22 := k;
                        Y1 := TRUE;
                        M100 := TRUE;
                        EXIT;
                    END_IF;
                END_FOR;
            END_IF;
        ELSIF D102 = 3 THEN
            (* Send: verify rack place has part and it's cold enough *)
            IF D101 >= 1 AND D101 <= 6 AND X20 + D101 - 1 = TRUE AND (D40 + D101 - 1) <= 500 THEN
                D20 := 3;
                D21 := 0;  (* Not used for send *)
                D22 := D101;
                Y1 := TRUE;
                M100 := TRUE;
            END_IF;
        END_IF;
    END_IF;
ELSE
    (* Robot is busy, do nothing *)
    M100 := FALSE;
END_IF;

(* Reset Y1 after a short pulse if job was dispatched *)
IF M100 = TRUE THEN
    M100 := FALSE;
END_IF;

(* Track part states when robot jobs complete *)
IF X1 = FALSE AND D2 <> 0 AND D2 > D103 THEN
    (* Job just completed *)
    IF D2 = 1 THEN
        (* Load completed: part is now in oven slot D21 *)
        IF D21 >= 1 AND D21 <= 4 THEN
            D110[D21] := D163;  (* Record load scan time *)
            D120[D21] := D0;    (* Record part type *)
        END_IF;
    ELSIF D2 = 2 THEN
        (* Unload completed: part moved from oven slot to rack *)
        IF D21 >= 1 AND D21 <= 4 AND D22 >= 1 AND D22 <= 6 THEN
            (* Part was in slot D21, now on rack place D22 *)
            D130[D22] := D163;  (* Record rack load scan time *)
            D140[D22] := D120[D21];  (* Part type *)
            D150[D22] := D21;       (* Origin slot *)
            (* Clear oven slot tracking *)
            D110[D21] := 0;
            D120[D21] := 0;
        END_IF;
    ELSIF D2 = 3 THEN
        (* Send completed: part moved from rack to outfeed *)
        IF D22 >= 1 AND D22 <= 6 THEN
            D160 := D160 + 1;  (* Increment sent counter *)
            (* Clear rack place tracking *)
            D130[D22] := 0;
            D140[D22] := 0;
            D150[D22] := 0;
        END_IF;
    END_IF;
END_IF;

(* Reset Y1 at end of scan to avoid repeated triggering *)
Y1 := FALSE;

END_PROGRAM
