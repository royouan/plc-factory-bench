# Compiler/runtime error review

Original programs are unchanged. Standard ST validity is not assumed from interpreter output. For runtime errors without a line number, review the linked full program.

## development revision: runs/pilot-1/revision-review/THM-O01/trial1/revision0/program.st

[Original code](../../pilot-1/revision-review/THM-O01/trial1/revision0/program.st#L467)

```text
compile: line 467: unexpected character '"'
```

```text
464:                    Y1 := FALSE;
465:                END_IF;
466:                
467:                This works if I only set Y1=TRUE inside the "Robot Free" block.
468:                If I am in "Robot Free" and start a job, Y1=TRUE.
469:                Next scan, X1 is likely TRUE (Robot Busy).
470:                So in the ELSE branch, I set Y1=FALSE.
```

## development revision: runs/pilot-1/revision-review/THM-O01/trial1/revision1/program.st

[Original code](../../pilot-1/revision-review/THM-O01/trial1/revision1/program.st#L4)

```text
compile: line 4: expected a name, found 'VAR'
```

```text
1: (* THM-O01: Batch oven with a shared robot *)
2: 
3: PROGRAM
4: VAR
5:     (* Timers *)
6:     tRobotJob: TON;
7:     tBake: TON;
```

## development revision: runs/pilot-1/revision-review/THM-O01/trial1/revision5/program.st

[Original code](../../pilot-1/revision-review/THM-O01/trial1/revision5/program.st#L228)

```text
compile: line 228: unexpected ':'
```

```text
225:                             4: tempVal := D43;
226:                             5: tempVal := D44;
227:                             6: tempVal := D45;
228:                             ELSE: tempVal := 9999.0;
229:                         END_CASE;
230:                         
231:                         IF tempVal <= 500.0 THEN (* 50.0 C *)
```

## development revision: runs/pilot-1/revision-review/THM-O01/trial2/revision0/program.st

[Original code](../../pilot-1/revision-review/THM-O01/trial2/revision0/program.st#L8)

```text
compile: line 8: M100 is a device name (X/Y/M/D) and cannot be redeclared
```

```text
5: 
6: VAR
7:     (* Internal bits for job request sequencing *)
8:     M100 : BOOL := FALSE;  (* Request pending *)
9:     M101 : BOOL := FALSE;  (* Robot busy tracking *)
10: 
11:     (* Data registers for timing *)
```

## development revision: runs/pilot-1/revision-review/THM-O01/trial2/revision4/program.st

[Original code](../../pilot-1/revision-review/THM-O01/trial2/revision4/program.st#L22)

```text
compile: line 22: unexpected VAR_TEMP
```

```text
19: v_scanCount := v_scanCount + 1;
20: 
21: (* Helper arrays to hold current input states for easier indexing *)
22: VAR_TEMP
23:     slotOcc : ARRAY[1..4] OF BOOL := [FALSE, FALSE, FALSE, FALSE];
24:     rackOcc : ARRAY[1..6] OF BOOL := [FALSE, FALSE, FALSE, FALSE, FALSE, FALSE];
25:     rackTemp : ARRAY[1..6] OF INT := [0, 0, 0, 0, 0, 0];
```

## development revision: runs/pilot-1/revision-review/THM-O01/trial3/revision0/program.st

[Original code](../../pilot-1/revision-review/THM-O01/trial3/revision0/program.st#L42)

```text
compile: line 42: expected ';', found 'ELSIF'
```

```text
39: // Find first free slot for loading
40: iSlotLoad := 0;
41: IF NOT X10 THEN iSlotLoad := 1
42: ELSIF NOT X11 THEN iSlotLoad := 2
43: ELSIF NOT X12 THEN iSlotLoad := 3
44: ELSIF NOT X13 THEN iSlotLoad := 4
45: END_IF;
```

## development revision: runs/pilot-1/revision-review/THM-O01/trial3/revision1/program.st

[Original code](../../pilot-1/revision-review/THM-O01/trial3/revision1/program.st#L31)

```text
compile: line 31: expected ';', found 'ELSIF'
```

```text
28: i := 1;
29: WHILE i <= 4 DO
30:     IF X10 AND i = 1 THEN slotTime[1] := slotTime[1] + 1
31:     ELSIF X11 AND i = 2 THEN slotTime[2] := slotTime[2] + 1
32:     ELSIF X12 AND i = 3 THEN slotTime[3] := slotTime[3] + 1
33:     ELSIF X13 AND i = 4 THEN slotTime[4] := slotTime[4] + 1
34:     END_IF;
```

## development revision: runs/pilot-1/revision-review/THM-O01/trial3/revision2/program.st

[Original code](../../pilot-1/revision-review/THM-O01/trial3/revision2/program.st#L31)

```text
compile: line 31: expected ';', found 'END_IF'
```

```text
28: bJobDone := prevBusy AND (NOT X1);
29: 
30: // Update slot times: increment if slot is occupied
31: IF X10 THEN slotTime[1] := slotTime[1] + 1 END_IF;
32: IF X11 THEN slotTime[2] := slotTime[2] + 1 END_IF;
33: IF X12 THEN slotTime[3] := slotTime[3] + 1 END_IF;
34: IF X13 THEN slotTime[4] := slotTime[4] + 1 END_IF;
```

## development revision: runs/pilot-1/revision-review/THM-O02/trial1/revision0/program.st

[Original code](../../pilot-1/revision-review/THM-O02/trial1/revision0/program.st#L435)

```text
compile: line 435: unexpected character '"'
```

```text
432:       END_IF
433:       
434:    *Note: Y1 is a rising edge trigger. We must set it to TRUE for one scan, then FALSE.*
435:    The spec says: "switch Y1 from off to on".
436:    So we set Y1 := TRUE, and on next scan set it to FALSE.
437:    Or we use an R_TRIG on a "JobStart" flag.
438:    Simpler: Set Y1 := TRUE. Next scan, if robot is busy, set Y1 := FALSE.
```

## development revision: runs/pilot-1/revision-review/THM-O02/trial1/revision1/program.st

[Original code](../../pilot-1/revision-review/THM-O02/trial1/revision1/program.st#L145)

```text
compile: line 145: expected DO, found 'IF'
```

```text
142:     IF NOT JobPending THEN
143:         (* Find Done Slot *)
144:         FOR i := 1 TO 4
145:             IF DoneSlot = 0 AND SlotType[i] <> 0 THEN
146:                 (* Calculate Target Time *)
147:                 IF SlotType[i] = 1 THEN
148:                     TargetTime := TargetTime1;
```

## development revision: runs/pilot-1/revision-review/THM-O02/trial2/revision0/program.st

[Original code](../../pilot-1/revision-review/THM-O02/trial2/revision0/program.st#L145)

```text
compile: line 145: FOR variable I must be a declared integer
```

```text
142: // We need to estimate part temperature and time at 180C+
143: // Part temp follows oven air with first-order lag
144: 
145: FOR i := 1 TO 4 BY 1
146:     // Check if slot is occupied
147:     IF (i = 1 AND X10) OR (i = 2 AND X11) OR (i = 3 AND X12) OR (i = 4 AND X13) THEN
148:         IF NOT bOvenPartIn[i] THEN
```

## development revision: runs/pilot-1/revision-review/THM-O02/trial2/revision2/program.st

[Original code](../../pilot-1/revision-review/THM-O02/trial2/revision2/program.st#L246)

```text
compile: line 246: unexpected VAR_GLOBAL
```

```text
243: // We should save this into a buffer.
244: // Let's add a variable for this.
245: 
246: VAR_GLOBAL
247:     iPendingPartType : INT := 0;
248: END_VAR_GLOBAL
249: 
```

## development revision: runs/pilot-1/revision-review/THM-O02/trial2/revision5/program.st

[Original code](../../pilot-1/revision-review/THM-O02/trial2/revision5/program.st#L170)

```text
compile: line 170: undeclared variable IOLDESTREADYSLOT
```

```text
167: 
168: // Helper function logic for each slot
169: // We want the slot with the longest residence time that is ready.
170: iOldestReadySlot := 0;
171: iOldestReadyTime := 0;
172: 
173: IF rOvenTempC >= 190.0 THEN
```

## development revision: runs/pilot-1/revision-review/THM-O02/trial3/revision0/program.st

[Original code](../../pilot-1/revision-review/THM-O02/trial3/revision0/program.st#L23)

```text
compile: line 23: unexpected character '?'
```

```text
20:     lastJobRack : INT := 0;
21:     robotJobActive : BOOL := FALSE;
22:     
23:     (* Slot tracking: when did each part start baking?
24:        Since we don't measure part temp, we estimate.
25:        However, the problem states "Time counts while the part's own temperature is at 180 C or more".
26:        We cannot measure this directly. But we know:
```

## official final: runs/qwen3.8-27b-nothinking/nosim/THM-O01/trial1/program.st

[Original code](../../qwen3.8-27b-nothinking/nosim/THM-O01/trial1/program.st)

```text
runtime at t=323.80s: array index 0 out of bounds 1..3
```

```text
1: (* THM-O01: Batch oven with a shared robot *)
2: (* Scan = 0.1 s. Plant is discrete; part temps are first-order lags to oven air. *)
3: (* Strategy: load parts to the HOTTIEST empty slot first (max thermal mass),
4:             unload as soon as part temp (modelled) >= 180 C for >= 120 s,
5:             but never later than (time_in_oven + tau*3) - 15 s.             *)
6: (* The part never exceeds 210 C under the 210 s limit; modelled cooling is    *)
7: (* conservative (fast) so "cool to 50 C" is safe.                            *)
8: 
9: VAR
10:     (* Robot job edge *)
11:     rStart        : R_TRIG;
12: 
13:     (* Part model: 3 lags (tau 150/250/400 s) *)
14:     tau           : ARRAY[1..3] OF REAL;
15:     alpha         : ARRAY[1..3] OF REAL;
16:     partT         : ARRAY[1..4] OF REAL;
17:     pType         : ARRAY[1..4] OF INT;
18:     inOvenSince   : ARRAY[1..4] OF INT;      (* scans *)
19:     hotTime       : ARRAY[1..4] OF INT;      (* seconds at >=180 C *)
20:     hotTimeMax    : ARRAY[1..4] OF INT;      (* latest unload (s after entry) *)
21: 
22:     (* Rack model *)
23:     rkTemp        : ARRAY[1..6] OF REAL;
24:     rkInSince     : ARRAY[1..6] OF INT;      (* scans, only for cooling *)
25:     rkOnRack      : ARRAY[1..6] OF BOOL;
```

## official final: runs/qwen3.8-27b-nothinking/nosim/THM-O01/trial1/program.st

[Original code](../../qwen3.8-27b-nothinking/nosim/THM-O01/trial1/program.st)

```text
runtime at t=355.70s: array index 0 out of bounds 1..3
```

```text
1: (* THM-O01: Batch oven with a shared robot *)
2: (* Scan = 0.1 s. Plant is discrete; part temps are first-order lags to oven air. *)
3: (* Strategy: load parts to the HOTTIEST empty slot first (max thermal mass),
4:             unload as soon as part temp (modelled) >= 180 C for >= 120 s,
5:             but never later than (time_in_oven + tau*3) - 15 s.             *)
6: (* The part never exceeds 210 C under the 210 s limit; modelled cooling is    *)
7: (* conservative (fast) so "cool to 50 C" is safe.                            *)
8: 
9: VAR
10:     (* Robot job edge *)
11:     rStart        : R_TRIG;
12: 
13:     (* Part model: 3 lags (tau 150/250/400 s) *)
14:     tau           : ARRAY[1..3] OF REAL;
15:     alpha         : ARRAY[1..3] OF REAL;
16:     partT         : ARRAY[1..4] OF REAL;
17:     pType         : ARRAY[1..4] OF INT;
18:     inOvenSince   : ARRAY[1..4] OF INT;      (* scans *)
19:     hotTime       : ARRAY[1..4] OF INT;      (* seconds at >=180 C *)
20:     hotTimeMax    : ARRAY[1..4] OF INT;      (* latest unload (s after entry) *)
21: 
22:     (* Rack model *)
23:     rkTemp        : ARRAY[1..6] OF REAL;
24:     rkInSince     : ARRAY[1..6] OF INT;      (* scans, only for cooling *)
25:     rkOnRack      : ARRAY[1..6] OF BOOL;
```

## official final: runs/qwen3.8-27b-nothinking/nosim/THM-O01/trial1/program.st

[Original code](../../qwen3.8-27b-nothinking/nosim/THM-O01/trial1/program.st)

```text
runtime at t=371.90s: array index 0 out of bounds 1..3
```

```text
1: (* THM-O01: Batch oven with a shared robot *)
2: (* Scan = 0.1 s. Plant is discrete; part temps are first-order lags to oven air. *)
3: (* Strategy: load parts to the HOTTIEST empty slot first (max thermal mass),
4:             unload as soon as part temp (modelled) >= 180 C for >= 120 s,
5:             but never later than (time_in_oven + tau*3) - 15 s.             *)
6: (* The part never exceeds 210 C under the 210 s limit; modelled cooling is    *)
7: (* conservative (fast) so "cool to 50 C" is safe.                            *)
8: 
9: VAR
10:     (* Robot job edge *)
11:     rStart        : R_TRIG;
12: 
13:     (* Part model: 3 lags (tau 150/250/400 s) *)
14:     tau           : ARRAY[1..3] OF REAL;
15:     alpha         : ARRAY[1..3] OF REAL;
16:     partT         : ARRAY[1..4] OF REAL;
17:     pType         : ARRAY[1..4] OF INT;
18:     inOvenSince   : ARRAY[1..4] OF INT;      (* scans *)
19:     hotTime       : ARRAY[1..4] OF INT;      (* seconds at >=180 C *)
20:     hotTimeMax    : ARRAY[1..4] OF INT;      (* latest unload (s after entry) *)
21: 
22:     (* Rack model *)
23:     rkTemp        : ARRAY[1..6] OF REAL;
24:     rkInSince     : ARRAY[1..6] OF INT;      (* scans, only for cooling *)
25:     rkOnRack      : ARRAY[1..6] OF BOOL;
```

## official final: runs/qwen3.8-27b-nothinking/nosim/THM-O01/trial1/program.st

[Original code](../../qwen3.8-27b-nothinking/nosim/THM-O01/trial1/program.st)

```text
runtime at t=539.00s: array index 0 out of bounds 1..3
```

```text
1: (* THM-O01: Batch oven with a shared robot *)
2: (* Scan = 0.1 s. Plant is discrete; part temps are first-order lags to oven air. *)
3: (* Strategy: load parts to the HOTTIEST empty slot first (max thermal mass),
4:             unload as soon as part temp (modelled) >= 180 C for >= 120 s,
5:             but never later than (time_in_oven + tau*3) - 15 s.             *)
6: (* The part never exceeds 210 C under the 210 s limit; modelled cooling is    *)
7: (* conservative (fast) so "cool to 50 C" is safe.                            *)
8: 
9: VAR
10:     (* Robot job edge *)
11:     rStart        : R_TRIG;
12: 
13:     (* Part model: 3 lags (tau 150/250/400 s) *)
14:     tau           : ARRAY[1..3] OF REAL;
15:     alpha         : ARRAY[1..3] OF REAL;
16:     partT         : ARRAY[1..4] OF REAL;
17:     pType         : ARRAY[1..4] OF INT;
18:     inOvenSince   : ARRAY[1..4] OF INT;      (* scans *)
19:     hotTime       : ARRAY[1..4] OF INT;      (* seconds at >=180 C *)
20:     hotTimeMax    : ARRAY[1..4] OF INT;      (* latest unload (s after entry) *)
21: 
22:     (* Rack model *)
23:     rkTemp        : ARRAY[1..6] OF REAL;
24:     rkInSince     : ARRAY[1..6] OF INT;      (* scans, only for cooling *)
25:     rkOnRack      : ARRAY[1..6] OF BOOL;
```

## official final: runs/qwen3.8-27b-nothinking/nosim/THM-O01/trial3/program.st

[Original code](../../qwen3.8-27b-nothinking/nosim/THM-O01/trial3/program.st#L49)

```text
compile: line 49: expected a name, found ','
```

```text
46: scan_count := scan_count + 1;
47: 
48: // Edge detection for robot job completion
49: r_trig_job(CLK := D2 <> last_job_finished, Q =>, R => );
50: last_job_finished := D2;
51: 
52: // Handle state machine based on events
```

## official final: runs/qwen3.8-27b-nothinking/nosim/THM-O01/trial2/program.st

[Original code](../../qwen3.8-27b-nothinking/nosim/THM-O01/trial2/program.st#L72)

```text
compile: line 72: expected a name, found ','
```

```text
69: END_VAR
70: 
71: (* Initialize R_TRIG *)
72: edgeDetector(CLK := Y1, Q => , Q := , Q := );  (* Not used this way, let's handle manually *)
73: 
74: (* Manual edge detection for robot finish *)
75: robotJustFinished := (lastJob > 0) AND (D2 = lastJob) AND (X1 = FALSE);
```

## official final: runs/qwen3.8-27b-nothinking/nosim/THM-O02/trial1/program.st

[Original code](../../qwen3.8-27b-nothinking/nosim/THM-O02/trial1/program.st#L8)

```text
compile: line 8: D110 is a device name (X/Y/M/D) and cannot be redeclared
```

```text
5:     b_edge_done : BOOL := FALSE;
6: 
7:     (* Estimated part temperature in each oven slot (0.1 C) *)
8:     D110 : DINT := 0; (* slot 1 *)
9:     D111 : DINT := 0; (* slot 2 *)
10:     D112 : DINT := 0; (* slot 3 *)
11:     D113 : DINT := 0; (* slot 4 *)
```

## official final: runs/qwen3.8-27b-nothinking/nosim/THM-O02/trial3/program.st

[Original code](../../qwen3.8-27b-nothinking/nosim/THM-O02/trial3/program.st#L94)

```text
compile: line 94: undeclared variable ROBOTBUSY
```

```text
91: END_IF
92: 
93: (* Determine if robot is actually busy *)
94: robotBusy := X1;
95: 
96: (* Job timing tracking - when robot is busy, track elapsed time *)
97: IF robotBusy AND NOT robotIdle THEN
```

## official final: runs/qwen3.8-27b-nothinking/nosim/THM-O02/trial2/program.st

[Original code](../../qwen3.8-27b-nothinking/nosim/THM-O02/trial2/program.st#L143)

```text
compile: line 143: unexpected VAR
```

```text
140: (* Actually, REAL is listed as supported. Let's use REAL for temperature calculation.
141: 
142: (* Convert to REAL *)
143: VAR
144:     tAir    : REAL;
145:     tPart   : REAL;
146:     tau     : REAL;
```

## official final: runs/qwen3.8-27b-nothinking/sim/THM-O01/trial1/program.st

[Original code](../../qwen3.8-27b-nothinking/sim/THM-O01/trial1/program.st#L228)

```text
compile: line 228: unexpected ':'
```

```text
225:                             4: tempVal := D43;
226:                             5: tempVal := D44;
227:                             6: tempVal := D45;
228:                             ELSE: tempVal := 9999.0;
229:                         END_CASE;
230:                         
231:                         IF tempVal <= 500.0 THEN (* 50.0 C *)
```

## official final: runs/qwen3.8-27b-nothinking/sim/THM-O02/trial2/program.st

[Original code](../../qwen3.8-27b-nothinking/sim/THM-O02/trial2/program.st#L170)

```text
compile: line 170: undeclared variable IOLDESTREADYSLOT
```

```text
167: 
168: // Helper function logic for each slot
169: // We want the slot with the longest residence time that is ready.
170: iOldestReadySlot := 0;
171: iOldestReadyTime := 0;
172: 
173: IF rOvenTempC >= 190.0 THEN
```
