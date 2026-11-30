PROGRAM THMO01

VAR
    (* Local variables - names must not conflict with device names X, Y, M, D *)
    i : INT;
    j : INT;
    k : INT;
    v_jobType : INT := 0;
    v_slot : INT := 0;
    v_rack : INT := 0;
    v_robotBusy : BOOL := FALSE;
    v_lastJob : INT := 0;
    v_jobDone : BOOL := FALSE;
    v_loadScan : ARRAY[1..4] OF DINT := [0, 0, 0, 0];
    v_partType : ARRAY[1..4] OF INT := [0, 0, 0, 0];
    v_rackLoadScan : ARRAY[1..6] OF DINT := [0, 0, 0, 0, 0, 0];
    v_rackPartType : ARRAY[1..6] OF INT := [0, 0, 0, 0, 0, 0];
    v_scanCount : DINT := 0;
    v_sentCount : INT := 0;
END_VAR

(* Scan counter *)
v_scanCount := v_scanCount + 1;

(* Robot busy state from X1 *)
v_robotBusy := X1;

(* Detect job completion *)
v_jobDone := FALSE;
IF X1 = FALSE AND D2 > v_lastJob THEN
    v_jobDone := TRUE;
END_IF;

IF v_jobDone = TRUE THEN
    (* Process completed job *)
    IF D2 = 1 THEN
        (* Load completed *)
        IF D21 >= 1 AND D21 <= 4 THEN
            v_loadScan[D21] := v_scanCount;
            v_partType[D21] := D0;
        END_IF;
    ELSIF D2 = 2 THEN
        (* Unload completed *)
        IF D21 >= 1 AND D21 <= 4 AND D22 >= 1 AND D22 <= 6 THEN
            v_rackLoadScan[D22] := v_scanCount;
            v_rackPartType[D22] := v_partType[D21];
            v_loadScan[D21] := 0;
            v_partType[D21] := 0;
        END_IF;
    ELSIF D2 = 3 THEN
        (* Send completed *)
        IF D22 >= 1 AND D22 <= 6 THEN
            v_sentCount := v_sentCount + 1;
            v_rackLoadScan[D22] := 0;
            v_rackPartType[D22] := 0;
        END_IF;
    END_IF;
    v_lastJob := D2;
END_IF;

(* Dispatch logic - only when robot is free *)
IF v_robotBusy = FALSE THEN
    v_jobType := 0;
    v_slot := 0;
    v_rack := 0;

    (* Priority 1: Send from rack if part is cold enough (<= 50.0 C) *)
    FOR k := 1 TO 6 DO
        IF X20 + k - 1 = TRUE THEN
            IF (D40 + k - 1) <= 500 THEN
                v_jobType := 3;
                v_rack := k;
                EXIT;
            END_IF;
        END_IF;
    END_FOR;

    (* Priority 2: Unload from oven if part has met minimum bake time *)
    IF v_jobType = 0 THEN
        FOR i := 1 TO 4 DO
            IF X10 + i - 1 = TRUE AND v_loadScan[i] > 0 AND v_partType[i] > 0 THEN
                (* Calculate minimum scans needed based on part type *)
                (* Type 1: tau=150s, reach 180C at ~2961 scans, min bake 1200 scans -> 4161 total *)
                (* Type 2: tau=250s, reach 180C at ~4935 scans, min bake 1200 scans -> 6135 total *)
                (* Type 3: tau=400s, reach 180C at ~7896 scans, min bake 1200 scans -> 9096 total *)
                IF v_partType[i] = 1 THEN
                    IF v_scanCount - v_loadScan[i] >= 4161 THEN
                        v_jobType := 2;
                        v_slot := i;
                        EXIT;
                    END_IF;
                ELSIF v_partType[i] = 2 THEN
                    IF v_scanCount - v_loadScan[i] >= 6135 THEN
                        v_jobType := 2;
                        v_slot := i;
                        EXIT;
                    END_IF;
                ELSIF v_partType[i] = 3 THEN
                    IF v_scanCount - v_loadScan[i] >= 9096 THEN
                        v_jobType := 2;
                        v_slot := i;
                        EXIT;
                    END_IF;
                END_IF;
            END_IF;
        END_FOR;
    END_IF;

    (* Priority 3: Load from infeed if part is waiting and slot is free *)
    IF v_jobType = 0 THEN
        IF X0 = TRUE AND D0 > 0 AND D1 > 0 THEN
            FOR j := 1 TO 4 DO
                IF X10 + j - 1 = FALSE THEN
                    v_jobType := 1;
                    v_slot := j;
                    EXIT;
                END_IF;
            END_FOR;
        END_IF;
    END_IF;

    (* Execute the job *)
    IF v_jobType > 0 THEN
        IF v_jobType = 1 THEN
            D20 := 1;
            D21 := v_slot;
            D22 := 0;
            Y1 := TRUE;
        ELSIF v_jobType = 2 THEN
            (* Find an empty rack place *)
            FOR k := 1 TO 6 DO
                IF X20 + k - 1 = FALSE THEN
                    D20 := 2;
                    D21 := v_slot;
                    D22 := k;
                    Y1 := TRUE;
                    EXIT;
                END_IF;
            END_FOR;
        ELSIF v_jobType = 3 THEN
            D20 := 3;
            D21 := 0;
            D22 := v_rack;
            Y1 := TRUE;
        END_IF;
    END_IF;
ELSE
    (* Robot busy, do nothing *)
END_IF;

(* Reset Y1 to avoid repeated triggering *)
Y1 := FALSE;

END_PROGRAM
