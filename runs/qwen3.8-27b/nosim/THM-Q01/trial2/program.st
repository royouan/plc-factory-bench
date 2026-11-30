CASE FURN_STATE OF
0: // init handled earlier, but if state 0 set state 1? maybe.
1:
   IF total_baskets > loaded_count AND X0 AND NOT X3 AND X1 AND NOT (X4 AND NOT X7) THEN
      FURN_STATE := 2;
      load_capture := FALSE;
   END_IF;
2:
   Y1 := TRUE;
   IF X2 THEN FURN_STATE := 3;
3:
   IF NOT load_capture THEN
      cur_recipe_C := D0;
      cur_recipe_10C := DINT(D0)*10;
      cur_soak_ms := DINT(D1)*1000;
      cur_quench_delay_ms := DINT(D2)*1000;
      cur_hold_ms := DINT(D3)*1000;
      cur_immersion_ms := DINT(D4)*1000;
      setpoint_C := cur_recipe_C - 5;
      IF setpoint_C < 0 THEN setpoint_C := 0; END_IF;
      IF setpoint_C > 600 THEN setpoint_C := 600; END_IF;
      soak_elapsed_ms := 0;
      load_capture := TRUE;
   END_IF;
   Y3 := X0 AND X2 AND NOT X3 AND NOT (X4 AND NOT X7);
   IF X3 THEN
      loaded_count := loaded_count + 1;
      load_capture := FALSE;
      FURN_STATE := 4;
   END_IF;
4:
   Y1 := FALSE;
   IF X1 AND NOT (X4 AND NOT X7) THEN
      IF X3 THEN FURN_STATE := 5;
      ELSE FURN_STATE := 9; // wait done
   END_IF;
5:
   Y1 := FALSE;
   IF X3 AND X1 THEN
      IF D10 <= cur_recipe_10C + 600 AND D10 >= cur_recipe_10C - 600 THEN
         soak_elapsed_ms := soak_elapsed_ms + 10;
      END_IF;
   END_IF;
   IF NOT X7 AND (ARM_STATE = 0) THEN
      ARM_STATE := 1;
   END_IF;
   IF soak_elapsed_ms >= cur_soak_ms THEN
      hold_elapsed_ms := 0;
      FURN_STATE := 6;
   END_IF;
6:
   Y1 := FALSE;
   hold_elapsed_ms := hold_elapsed_ms + 10;
   IF NOT X7 AND (ARM_STATE = 0) THEN ARM_STATE := 1; END_IF;
   IF X3 AND X4 AND NOT X7 AND X10 AND X11 AND D12 <= 4000 AND hold_elapsed_ms <= cur_hold_ms THEN
      quench_delay_ms := 0;
      quench_delay_active := TRUE;
      FURN_STATE := 7;
   END_IF;
7:
   Y1 := TRUE;
   IF X2 AND X3 AND NOT X7 AND (ARM_STATE = 2 OR ARM_STATE = 0 OR ARM_STATE = 1?) THEN
      ARM_STATE := 3;
   END_IF;
   IF X7 THEN
      FURN_STATE := 8;
   END_IF;
8:
   Y1 := TRUE;
   IF X7 AND ARM_STATE = 3 THEN ARM_STATE := 5; END_IF; // arm FSM may already
   IF NOT load_capture AND loaded_count < total_baskets AND X0 AND X2 AND NOT X3 AND NOT (X4 AND NOT X7) THEN
      // capture recipe
      cur_recipe_C := D0; ... soak_elapsed_ms := 0; load_capture := TRUE;
   END_IF;
   Y3 := load_capture AND X0 AND X2 AND NOT X3 AND NOT (X4 AND NOT X7);
   IF X3 THEN
      loaded_count := loaded_count + 1;
      load_capture := FALSE;
      FURN_STATE := 4;
   ELSE IF NOT (loaded_count < total_baskets) OR NOT X0 THEN
      IF NOT X4 THEN
         Y1 := FALSE;
         FURN_STATE := 4;
      END_IF;
   END_IF;
9:
   Y1 := FALSE;
   IF done_count >= total_baskets THEN FURN_STATE := 10; END_IF;
10:
   Y1 := FALSE;
END_CASE;
