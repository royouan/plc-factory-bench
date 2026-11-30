request := FALSE;
job_req := 0;
slot_req := 0;
rack_req := 0;
IF NOT X1 AND NOT start_wait THEN
  IF ready_slot > 0 AND rack_free > 0 THEN
    job_req := 2; slot_req := ready_slot; rack_req := free_rack; request := TRUE;
  ELSIF NOT any_hot80 AND send_place > 0 THEN
    job_req := 3; rack_req := send_place; request := TRUE;
  ELSIF NOT any_hot80 AND X0 AND load_slot > 0 AND rack_free > oven_cnt THEN
    job_req := 1; slot_req := load_slot; rack_req := 0; request := TRUE;
  END_IF;
END_IF;
IF request THEN
  D20 := job_req;
  IF job_req = 1 THEN D21 := slot_req; D22 := 0; END_IF;
  IF job_req = 2 THEN D21 := slot_req; D22 := rack_req; END_IF;
  IF job_req = 3 THEN D21 := 0; D22 := rack_req; END_IF;
  Y1 := TRUE;
  start_wait := TRUE;
  start_wait_scan := scan_count;
  job_now := job_req;
  job_slot := slot_req;
  job_rack := rack_req;
  // if load, preload slot
  IF job_req = 1 THEN
    slot_type[slot_req] := D0;
    slot_preload[slot_req] := TRUE;
    slot_hot[slot_req] := 0.0;
    slot_temp[slot_req] := 25.0;
    slot_hot_on[slot_req] := FALSE;
  END_IF;
END_IF;
