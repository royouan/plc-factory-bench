(* Baseline: switches the oven to the next board's recipe as soon as that board is presented, without waiting for the oven to empty *)
PROGRAM ReflowChangeover
VAR
  (* recipes from the real oven: 11 zone set-points (C) and belt speed (mm/min) *)
  sp1 : ARRAY[1..11] OF INT := [100, 130, 160, 180, 215, 215, 215, 215, 215, 215, 230];   (* Durafuse LT *)
  sp2 : ARRAY[1..11] OF INT := [145, 155, 155, 170, 175, 175, 185, 190, 190, 270, 265];   (* SAC305 *)
  spd : ARRAY[1..2] OF INT := [900, 800];
  gapScans : ARRAY[1..2] OF DINT := [2200, 2500];  (* 0.33 m between front edges at recipe speed, 10 ms scans *)
  cur : INT := 0;              (* recipe in the oven *)
  k : INT;
  sp : INT;
  tc : DINT;
  inBand : BOOL;
  stable : TON;
  sinceEntry : DINT := 999999;
  feeding : BOOL;
  started : BOOL;
  entered, passed : INT;
  exitGone : F_TRIG;
END_VAR

(* change recipe only when the oven conveyor is empty *)
IF X0 AND D0 <> cur AND NOT feeding THEN
  cur := D0;
END_IF;

inBand := cur > 0;
FOR k := 1 TO 11 DO
  IF cur = 1 THEN sp := sp1[k]; ELSIF cur = 2 THEN sp := sp2[k]; ELSE sp := 0; END_IF;
  CASE k OF
    1: D30 := sp; tc := D10;   2: D31 := sp; tc := D11;   3: D32 := sp; tc := D12;
    4: D33 := sp; tc := D13;   5: D34 := sp; tc := D14;   6: D35 := sp; tc := D15;
    7: D36 := sp; tc := D16;   8: D37 := sp; tc := D17;   9: D38 := sp; tc := D18;
    10: D39 := sp; tc := D19;  11: D40 := sp; tc := D20;
  END_CASE;
  IF ABS(tc - sp * 10) > 20 THEN inBand := FALSE; END_IF;
END_FOR;
stable(IN := inBand, PT := T#10s);

IF cur > 0 THEN D50 := spd[cur]; started := TRUE; END_IF;
exitGone(CLK := X1);
IF exitGone.Q THEN passed := passed + 1; END_IF;
IF started AND D1 = 0 AND passed = entered AND NOT feeding THEN
  Y1 := FALSE;
ELSIF started THEN
  Y1 := TRUE;
END_IF;

IF sinceEntry < 999999 THEN sinceEntry := sinceEntry + 1; END_IF;
IF feeding THEN
  Y0 := TRUE;
  IF NOT X0 THEN feeding := FALSE; Y0 := FALSE; sinceEntry := 0; entered := entered + 1; END_IF;
ELSIF X0 AND D0 = cur AND stable.Q AND Y1 AND D51 >= spd[cur] - 5 AND sinceEntry >= gapScans[cur] THEN
  feeding := TRUE;
  Y0 := TRUE;
ELSE
  Y0 := FALSE;
END_IF;

Y2 := X1 AND X2;
END_PROGRAM
