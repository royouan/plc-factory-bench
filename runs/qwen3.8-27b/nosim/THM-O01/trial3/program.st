robot_free := NOT X1 AND NOT M_job_active;
IF robot_free THEN
  // 1. Urgent unload: high_time >= URGENT_HIGH (e.g., 170) and any free rack.
  IF exists slot with high_time >= URGENT_HIGH and X true THEN
     IF free_rack > 0 THEN
        start unload max urgent slot to first free rack
     ELSE
        // try send any cool place
        IF exists rack occupied and pyro <=500 THEN start send it
        // else wait
     END_IF
  // 2. Normal unload: high_time >= READY_HIGH and free_rack > maybe 1? and not too many? 
  ELSIF exists slot with high_time >= READY_HIGH AND free_rack >= 1 THEN
     // maybe require if free_rack low, send first? 
     start unload max ready slot
  // 3. Send if beneficial: any cool place and (free_rack <= 2 OR D1=0 OR no ready oven? maybe)
  ELSIF exists cool rack THEN
     IF free_rack <= 2 OR (oven_count = 0 AND D1 = 0?) OR (not exists ready oven) THEN
        start send
     END_IF
  // 4. Load if infeed, empty slot, and safe rack condition
  ELSIF infeed_ready AND empty_slot EXISTS AND free_rack >= oven_count + 1 THEN
     start load
  END_IF
