(* THM-O02: Batch oven with a shared robot and door losses *)

VAR
    b_robot_cmd : BOOL := FALSE;
    b_edge_done : BOOL := FALSE;

    (* Estimated part temperature in each oven slot (0.1 C) *)
    D110 : DINT := 0; (* slot 1 *)
    D111 : DINT := 0; (* slot 2 *)
    D112 : DINT := 0; (* slot 3 *)
    D113 : DINT := 0; (* slot 4 *)

    (* Bake time accumulator per slot in scan units (0.1 s each) *)
    D200 : DINT := 0;
    D201 : DINT := 0;
    D202 : DINT := 0;
    D203 : DINT := 0;

    (* Part type loaded in each slot *)
    D210 : DINT := 0;
    D211 : DINT := 0;
    D212 : DINT := 0;
    D213 : DINT := 0;

    (* Part type on each rack place *)
    D300 : DINT := 0;
    D301 : DINT := 0;
    D302 : DINT := 0;
    D303 : DINT := 0;
    D304 : DINT := 0;
    D305 : DINT := 0;

    (* Counters *)
    D400 : DINT := 0; (* total parts sent to outfeed *)
    D500 : DINT := 0; (* parts that have been unloaded from oven *)

    (* Timer for send cooldown - prevent immediate re-send *)
    t_send : TON;

    i : INT := 0;
    j : INT := 0;
    n : INT := 0;
    temp_air : DINT := 0;
    temp_part : DINT := 0;
    bake_time : DINT := 0;
    part_type : DINT := 0;
    tau_s : DINT := 0;
    dt_factor : REAL := 0.0;
    alpha : REAL := 0.0;
    est_temp : DINT := 0;
    target_slot : DINT := 0;
    target_place : DINT := 0;
    best_slot : DINT := 0;
    best_bake : DINT := 0;
    found_slot : BOOL := FALSE;
    found_place : BOOL := FALSE;

    trig_robot : R_TRIG;
END_VAR

(* ============================================================
   1. Update estimated part temperatures in oven slots
   ============================================================ *)
temp_air := DINT_TO_DINT(D10);

(* Slot 1 *)
IF X10 THEN
    IF D210 = 1 THEN
        tau_s := 150;
    ELSIF D210 = 2 THEN
        tau_s := 250;
    ELSIF D210 = 3 THEN
        tau_s := 400;
    ELSE
        tau_s := 150; (* default *)
    END_IF;
    (* dt = 0.1s, tau in seconds *)
    alpha := 1.0 / REAL_TO_REAL(DINT_TO_REAL(tau_s) * 10.0);
    est_temp := DINT_TO_DINT(REAL_TO_DINT(
        DINT_TO_REAL(D110) + (DINT_TO_REAL(temp_air) - DINT_TO_REAL(D110)) * alpha
    ));
    D110 := est_temp;

    (* Update bake time if part temp >= 180.0 C (1800 in 0.1C) *)
    IF D110 >= 1800 THEN
        D200 := D200 + 1; (* 1 scan = 0.1 s *)
    END_IF;
END_IF;

(* Slot 2 *)
IF X11 THEN
    IF D211 = 1 THEN
        tau_s := 150;
    ELSIF D211 = 2 THEN
        tau_s := 250;
    ELSIF D211 = 3 THEN
        tau_s := 400;
    ELSE
        tau_s := 150;
    END_IF;
    alpha := 1.0 / REAL_TO_REAL(DINT_TO_REAL(tau_s) * 10.0);
    est_temp := DINT_TO_DINT(REAL_TO_DINT(
        DINT_TO_REAL(D111) + (DINT_TO_REAL(temp_air) - DINT_TO_REAL(D111)) * alpha
    ));
    D111 := est_temp;

    IF D111 >= 1800 THEN
        D201 := D201 + 1;
    END_IF;
END_IF;

(* Slot 3 *)
IF X12 THEN
    IF D212 = 1 THEN
        tau_s := 150;
    ELSIF D212 = 2 THEN
        tau_s := 250;
    ELSIF D212 = 3 THEN
        tau_s := 400;
    ELSE
        tau_s := 150;
    END_IF;
    alpha := 1.0 / REAL_TO_REAL(DINT_TO_REAL(tau_s) * 10.0);
    est_temp := DINT_TO_DINT(REAL_TO_DINT(
        DINT_TO_REAL(D112) + (DINT_TO_REAL(temp_air) - DINT_TO_REAL(D112)) * alpha
    ));
    D112 := est_temp;

    IF D112 >= 1800 THEN
        D202 := D202 + 1;
    END_IF;
END_IF;

(* Slot 4 *)
IF X13 THEN
    IF D213 = 1 THEN
        tau_s := 150;
    ELSIF D213 = 2 THEN
        tau_s := 250;
    ELSIF D213 = 3 THEN
        tau_s := 400;
    ELSE
        tau_s := 150;
    END_IF;
    alpha := 1.0 / REAL_TO_REAL(DINT_TO_REAL(tau_s) * 10.0);
    est_temp := DINT_TO_DINT(REAL_TO_DINT(
        DINT_TO_REAL(D113) + (DINT_TO_REAL(temp_air) - DINT_TO_REAL(D113)) * alpha
    ));
    D113 := est_temp;

    IF D113 >= 1800 THEN
        D203 := D203 + 1;
    END_IF;
END_IF;

(* ============================================================
   2. Handle robot job completion
   ============================================================ *)
IF X1 = FALSE THEN
    IF D2 = 1 THEN
        (* Load job completed: part is now in slot D21 *)
        (* Record the part type and initialize temp and bake time *)
        CASE D21 OF
            1:
                D210 := DINT_TO_DINT(D0);
                D110 := 250; (* 25.0 C in 0.1 C units *)
                D200 := 0;
            2:
                D211 := DINT_TO_DINT(D0);
                D111 := 250;
                D201 := 0;
            3:
                D212 := DINT_TO_DINT(D0);
                D112 := 250;
                D202 := 0;
            4:
                D213 := DINT_TO_DINT(D0);
                D113 := 250;
                D203 := 0;
        END_CASE;
    ELSIF D2 = 2 THEN
        (* Unload job completed: part was moved from slot to rack *)
        (* The part type was stored in the slot's type register *)
        CASE D21 OF
            1:
                D300 := D210;
                D210 := 0;
                D110 := 0;
                D200 := 0;
            2:
                D301 := D211;
                D211 := 0;
                D111 := 0;
                D201 := 0;
            3:
                D302 := D212;
                D212 := 0;
                D112 := 0;
                D202 := 0;
            4:
                D303 := D213;
                D213 := 0;
                D113 := 0;
                D203 := 0;
        END_CASE;
        D500 := D500 + 1;
    ELSIF D2 = 3 THEN
        (* Send job completed: part from rack place D22 sent to outfeed *)
        CASE D22 OF
            1: D300 := 0;
            2: D301 := 0;
            3: D302 := 0;
            4: D303 := 0;
            5: D304 := 0;
            6: D305 := 0;
        END_CASE;
        D400 := D400 + 1;
    END_IF;
END_IF;

(* ============================================================
   3. Issue robot commands (one at a time, only when robot free)
   ============================================================ *)
Y1 := FALSE; (* default *)

IF X1 = FALSE THEN
    (* Robot is free, decide what to do *)

    (* Priority 1: Unload a part that has met bake criteria (>= 120s at >=180C) *)
    (* Prefer the slot with the longest bake time to avoid over-baking (>210s) *)
    found_slot := FALSE;
    best_bake := 0;
    best_slot := 0;

    IF X10 AND D200 >= 1200 THEN (* 120s = 1200 scans *)
        found_slot := TRUE;
        best_bake := D200;
        best_slot := 1;
    END_IF;
    IF X11 AND D201 >= 1200 THEN
        IF NOT found_slot OR D201 > best_bake THEN
            found_slot := TRUE;
            best_bake := D201;
            best_slot := 2;
        END_IF;
    END_IF;
    IF X12 AND D202 >= 1200 THEN
        IF NOT found_slot OR D202 > best_bake THEN
            found_slot := TRUE;
            best_bake := D202;
            best_slot := 3;
        END_IF;
    END_IF;
    IF X13 AND D203 >= 1200 THEN
        IF NOT found_slot OR D203 > best_bake THEN
            found_slot := TRUE;
            best_bake := D203;
            best_slot := 4;
        END_IF;
    END_IF;

    IF found_slot THEN
        (* Find an empty rack place *)
        found_place := FALSE;
        target_place := 0;
        IF NOT X20 THEN
            found_place := TRUE;
            target_place := 1;
        ELSIF NOT X21 THEN
            found_place := TRUE;
            target_place := 2;
        ELSIF NOT X22 THEN
            found_place := TRUE;
            target_place := 3;
        ELSIF NOT X23 THEN
            found_place := TRUE;
            target_place := 4;
        ELSIF NOT X24 THEN
            found_place := TRUE;
            target_place := 5;
        ELSIF NOT X25 THEN
            found_place := TRUE;
            target_place := 6;
        END_IF;

        IF found_place THEN
            D20 := 2; (* unload *)
            D21 := DINT_TO_DINT(best_slot);
            D22 := DINT_TO_DINT(target_place);
            Y1 := TRUE;
        END_IF;
    END_IF;

    (* If no unload, check for load *)
    IF Y1 = FALSE THEN
        IF X0 AND D1 > 0 THEN
            (* Find an empty oven slot *)
            found_slot := FALSE;
            target_slot := 0;
            IF NOT X10 THEN
                found_slot := TRUE;
                target_slot := 1;
            ELSIF NOT X11 THEN
                found_slot := TRUE;
                target_slot := 2;
            ELSIF NOT X12 THEN
                found_slot := TRUE;
                target_slot := 3;
            ELSIF NOT X13 THEN
                found_slot := TRUE;
                target_slot := 4;
            END_IF;

            IF found_slot THEN
                D20 := 1; (* load *)
                D21 := DINT_TO_DINT(target_slot);
                D22 := 0; (* not used for load *)
                Y1 := TRUE;
            END_IF;
        END_IF;
    END_IF;

    (* If no load/unload, check for send *)
    IF Y1 = FALSE THEN
        (* Find a rack place with a part cooled to <= 50C (500 in 0.1C) *)
        found_place := FALSE;
        target_place := 0;
        IF X20 AND D40 <= 500 THEN
            found_place := TRUE;
            target_place := 1;
        ELSIF X21 AND D41 <= 500 THEN
            found_place := TRUE;
            target_place := 2;
        ELSIF X22 AND D42 <= 500 THEN
            found_place := TRUE;
            target_place := 3;
        ELSIF X23 AND D43 <= 500 THEN
            found_place := TRUE;
            target_place := 4;
        ELSIF X24 AND D44 <= 500 THEN
            found_place := TRUE;
            target_place := 5;
        ELSIF X25 AND D45 <= 500 THEN
            found_place := TRUE;
            target_place := 6;
        END_IF;

        IF found_place THEN
            D20 := 3; (* send *)
            D21 := 0; (* not used *)
            D22 := DINT_TO_DINT(target_place);
            Y1 := TRUE;
        END_IF;
    END_IF;
END_IF;
