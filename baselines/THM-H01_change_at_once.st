(* Baseline: switches the oven to the next board's recipe as soon as that board is presented, without waiting for the oven to empty *)
PROGRAM ReflowChangeover
VAR
  sp1 : ARRAY[1..6] OF INT := [100, 140, 180, 215, 245, 100];   (* thin *)
  sp2 : ARRAY[1..6] OF INT := [120, 160, 200, 230, 255, 60];   (* thick *)
  spd : ARRAY[1..2] OF INT := [60, 70];                         (* 0.1 mm/s *)
  gapScans : ARRAY[1..2] OF DINT := [7000, 6000];               (* 0.42 m at recipe speed, in 10 ms scans *)
  cur : INT := 0;              (* recipe in the oven *)
  k : INT;
  sp : INT;
  err : DINT;
  inBand : BOOL;
  stable : TON;
  sinceEntry : DINT := 999999;
  feeding : BOOL;
  started : BOOL;
  entered, passed : INT;
  exitGone : F_TRIG;
END_VAR

(* choose the recipe: only change when the oven conveyor is empty *)
IF X0 AND D0 <> cur AND NOT feeding THEN
  cur := D0;
END_IF;

(* zone setpoints and band check *)
inBand := cur > 0;
FOR k := 1 TO 6 DO
  IF cur = 1 THEN sp := sp1[k]; ELSIF cur = 2 THEN sp := sp2[k]; ELSE sp := 0; END_IF;
  CASE k OF
    1: D30 := sp; err := D10 - sp * 10;
    2: D31 := sp; err := D11 - sp * 10;
    3: D32 := sp; err := D12 - sp * 10;
    4: D33 := sp; err := D13 - sp * 10;
    5: D34 := sp; err := D14 - sp * 10;
    6: D35 := sp; err := D15 - sp * 10;
  END_CASE;
  IF ABS(err) > 20 THEN inBand := FALSE; END_IF;
END_FOR;
stable(IN := inBand, PT := T#10s);

(* conveyor: run at the recipe speed once work has started; stop when everything has left *)
IF cur > 0 THEN D20 := spd[cur]; started := TRUE; END_IF;
exitGone(CLK := X1);
IF exitGone.Q THEN passed := passed + 1; END_IF;
IF started AND D1 = 0 AND passed = entered AND NOT feeding THEN
  Y1 := FALSE;
ELSIF started THEN
  Y1 := TRUE;
END_IF;

(* admit a board: right recipe, zones settled, belt at speed, enough space behind the last board *)
IF sinceEntry < 999999 THEN sinceEntry := sinceEntry + 1; END_IF;
IF feeding THEN
  Y0 := TRUE;
  IF NOT X0 THEN feeding := FALSE; Y0 := FALSE; sinceEntry := 0; entered := entered + 1; END_IF;
ELSIF X0 AND D0 = cur AND stable.Q AND Y1 AND D21 >= spd[cur] - 1 AND sinceEntry >= gapScans[cur] THEN
  feeding := TRUE;
  Y0 := TRUE;
ELSE
  Y0 := FALSE;
END_IF;

(* exit handshake *)
Y2 := X1 AND X2;
END_PROGRAM
