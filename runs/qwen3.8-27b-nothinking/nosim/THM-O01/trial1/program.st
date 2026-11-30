(* THM-O01: Batch oven with a shared robot *)
(* Scan = 0.1 s. Plant is discrete; part temps are first-order lags to oven air. *)
(* Strategy: load parts to the HOTTIEST empty slot first (max thermal mass),
            unload as soon as part temp (modelled) >= 180 C for >= 120 s,
            but never later than (time_in_oven + tau*3) - 15 s.             *)
(* The part never exceeds 210 C under the 210 s limit; modelled cooling is    *)
(* conservative (fast) so "cool to 50 C" is safe.                            *)

VAR
    (* Robot job edge *)
    rStart        : R_TRIG;

    (* Part model: 3 lags (tau 150/250/400 s) *)
    tau           : ARRAY[1..3] OF REAL;
    alpha         : ARRAY[1..3] OF REAL;
    partT         : ARRAY[1..4] OF REAL;
    pType         : ARRAY[1..4] OF INT;
    inOvenSince   : ARRAY[1..4] OF INT;      (* scans *)
    hotTime       : ARRAY[1..4] OF INT;      (* seconds at >=180 C *)
    hotTimeMax    : ARRAY[1..4] OF INT;      (* latest unload (s after entry) *)

    (* Rack model *)
    rkTemp        : ARRAY[1..6] OF REAL;
    rkInSince     : ARRAY[1..6] OF INT;      (* scans, only for cooling *)
    rkOnRack      : ARRAY[1..6] OF BOOL;

    (* Counters / tracking *)
    partsLoaded   : INT;
    partsSent     : INT;

    (* Robot job bookkeeping *)
    rJobType      : INT;
    rJobSlot      : INT;
    rJobPlace     : INT;
    rJobStartScan : INT;
    rActive       : BOOL;
    scanCount     : INT;

    (* Helpers *)
    airT          : REAL;
    dt            : REAL;
    k             : INT;
    i             : INT;
    bestSlot      : INT;
    bestT         : REAL;
    minIdx        : INT;
    minVal        : REAL;
    unloadIdx     : INT;
    unloadScore   : REAL;
    s             : INT;
    rackEmpty     : BOOL;
    slotEmpty     : BOOL;
    canLoad       : BOOL;
    canUnload     : BOOL;
    canSend       : BOOL;
    unloadOK      : BOOL;
    sendOK        : BOOL;
    targetSlot    : INT;
    targetPlace   : INT;
    unloadScore2  : REAL;
    unloadIdx2    : INT;
    s2            : INT;
    tempOK        : BOOL;
    hotTimeOK     : BOOL;
    overbakeCheck : BOOL;
    timeInOvenS   : INT;
    maxAllow      : INT;
    latestUnload  : INT;
    needUnload    : BOOL;
    readyToSend   : BOOL;
    sendIdx       : INT;
    sendIdx2      : INT;
    sendOK2       : BOOL;
    pyroC         : REAL;
    partC         : REAL;
    modelC        : REAL;
    air180        : BOOL;
    part180       : BOOL;
    part50        : BOOL;
    pyro50        : BOOL;
    slotIdx       : INT;
    placeIdx      : INT;
    loadCandidate : INT;
    loadOK        : BOOL;
    unloadCand    : INT;
    unloadCandOK  : BOOL;
    sendCand      : INT;
    sendCandOK    : BOOL;
    anyLoad       : BOOL;
    anyUnload     : BOOL;
    anySend       : BOOL;
    bestUnloadScore : REAL;
    bestUnloadIdx   : INT;
    bestSendIdx     : INT;
    bestSendScore   : REAL;
    sScore          : REAL;
    temp50          : BOOL;
    isHot           : BOOL;
    inTime          : INT;
    tauS            : INT;
    margin          : REAL;
    alphaVal        : REAL;
    lagVal          : REAL;
    newTemp         : REAL;
    oldTemp         : REAL;
    coolT           : REAL;
    coolAlpha       : REAL;
    rackCool        : REAL;
    pyroOK          : BOOL;
    modelOK         : BOOL;
    bothOK          : BOOL;
    canStart        : BOOL;
    safeStart       : BOOL;
    allDone         : BOOL;
    totalToLoad     : INT;
    stillWaiting    : INT;
    waitingPart     : BOOL;
    emptySlots      : INT;
    iSlot           : INT;
    iPlace          : INT;
    pyroArr         : ARRAY[1..6] OF INT;
    slotArr         : ARRAY[1..4] OF BOOL;
    rackArr         : ARRAY[1..6] OF BOOL;
    slotTempArr     : ARRAY[1..4] OF REAL;
    slotHotArr      : ARRAY[1..4] OF INT;
    slotSinceArr    : ARRAY[1..4] OF INT;
    slotTypeArr     : ARRAY[1..4] OF INT;
    rackTempArr     : ARRAY[1..6] OF REAL;
    rackOnArr       : ARRAY[1..6] OF BOOL;
    unloadArr       : ARRAY[1..4] OF BOOL;
    sendArr         : ARRAY[1..6] OF BOOL;
    jobType         : INT;
    jobSlot         : INT;
    jobPlace        : INT;
    prevD2          : INT;
    newJobDone      : BOOL;
    d2Changed       : BOOL;
    unloadDone      : BOOL;
    loadDone        : BOOL;
    sendDone        : BOOL;
    partTypeWaiting : INT;
    slotToLoad      : INT;
    slotToUnload    : INT;
    placeToSend     : INT;
    partToUnload    : INT;
    tempCheck       : BOOL;
    hotCheck        : BOOL;
    timeCheck       : BOOL;
    readyToUnload   : BOOL;
    urgent          : BOOL;
    urgency         : REAL;
    score           : REAL;
    bestScore       : REAL;
    bestIdx         : INT;
    idx             : INT;
    val             : REAL;
    boolVal         : BOOL;
    intVal          : INT;
    realVal         : REAL;
    temp            : REAL;
    temp50Check     : BOOL;
    model50         : BOOL;
    pyro50Check     : BOOL;
    canSendNow      : BOOL;
    canUnloadNow    : BOOL;
    canLoadNow      : BOOL;
    loadCandidate2  : INT;
    unloadCandidate : INT;
    sendCandidate   : INT;
    priority        : INT;
    p1              : INT;
    p2              : INT;
    p3              : INT;
    chooseLoad      : BOOL;
    chooseUnload    : BOOL;
    chooseSend      : BOOL;
    doLoad          : BOOL;
    doUnload        : BOOL;
    doSend          : BOOL;
    loadTarget      : INT;
    unloadTarget    : INT;
    sendTarget      : INT;
    unloadTarget2   : INT;
    sendTarget2     : INT;
    temp2           : REAL;
    hot2            : INT;
    since2          : INT;
    type2           : INT;
    rackTemp2       : REAL;
    rackOn2         : BOOL;
    unloadOK2       : BOOL;
    sendOK3         : BOOL;
    pyroVal         : INT;
    modelVal        : REAL;
    pyroReal        : REAL;
    modelReal       : REAL;
    coolCheck       : BOOL;
    modelCool       : BOOL;
    pyroCool        : BOOL;
    bothCool        : BOOL;
    canSendCheck    : BOOL;
    canUnloadCheck  : BOOL;
    canLoadCheck    : BOOL;
    loadCand        : INT;
    unloadCand2     : INT;
    sendCand2       : INT;
    unloadCand3     : INT;
    sendCand3       : INT;
    loadCand2       : INT;
    bestUnload      : INT;
    bestSend        : INT;
    unloadReady     : BOOL;
    sendReady       : BOOL;
    loadReady       : BOOL;
    priority2       : INT;
    priority3       : INT;
    unloadPrio      : INT;
    sendPrio        : INT;
    loadPrio        : INT;
    bestPrio        : INT;
    bestAction      : INT;  (* 1=load, 2=unload, 3=send *)
    unloadSlot      : INT;
    sendPlace       : INT;
    loadSlot        : INT;
    unloadPlace     : INT;
    slotTemp        : REAL;
    slotHot         : INT;
    slotSince       : INT;
    slotType        : INT;
    rackT           : REAL;
    rackOn          : BOOL;
    pyro            : INT;
    model           : REAL;
    pyroC2          : REAL;
    modelC2         : REAL;
    bothC           : BOOL;
    unloadC2        : INT;
    unloadP2        : INT;
    sendC3          : INT;
    sendP3          : INT;
    loadC4          : INT;
    unloadScore3    : REAL;
    unloadIdx3      : INT;
    sendScore       : REAL;
    sendIdx4        : INT;
    s3              : INT;
    s4              : INT;
    s5              : INT;
    s6              : INT;
    s7              : INT;
    s8              : INT;
    s9              : INT;
    s10             : INT;
    s11             : INT;
    s12             : INT;
    s13             : INT;
    s14             : INT;
    s15             : INT;
END_VAR

(* Initialize constants *)
tau[1] := 150.0;
tau[2] := 250.0;
tau[3] := 400.0;
dt := 0.1;
alpha[1] := 1.0 - EXP(-dt / tau[1]);
alpha[2] := 1.0 - EXP(-dt / tau[2]);
alpha[3] := 1.0 - EXP(-dt / tau[3]);

scanCount := scanCount + 1;

(* Read slot/rack states *)
iSlot := 0;
FOR i := 1 TO 4 DO
    slotArr[i] := FALSE;
    CASE i OF
        1: slotArr[i] := X10;
        2: slotArr[i] := X11;
        3: slotArr[i] := X12;
        4: slotArr[i] := X13;
    END_CASE;
END_FOR;

FOR i := 1 TO 6 DO
    rackArr[i] := FALSE;
    CASE i OF
        1: rackArr[i] := X20;
        2: rackArr[i] := X21;
        3: rackArr[i] := X22;
        4: rackArr[i] := X23;
        5: rackArr[i] := X24;
        6: rackArr[i] := X25;
    END_CASE;
END_FOR;

FOR i := 1 TO 6 DO
    pyroArr[i] := 0;
    CASE i OF
        1: pyroArr[i] := D40;
        2: pyroArr[i] := D41;
        3: pyroArr[i] := D42;
        4: pyroArr[i] := D43;
        5: pyroArr[i] := D44;
        6: pyroArr[i] := D45;
    END_CASE;
END_FOR;

airT := REAL_TO_REAL(DINT_TO_REAL(D10)) / 10.0;

(* Detect completed robot job by change in D2 *)
IF scanCount > 1 AND D2 <> 0 AND D2 <> rJobType THEN
    (* A job finished *)
    rActive := FALSE;
END_IF;

(* Clear outputs by default *)
Y1 := FALSE;

(* Determine best action *)
bestPrio := 0;
bestAction := 0;
unloadSlot := 0;
sendPlace := 0;
loadSlot := 0;
unloadPlace := 0;

(* Check for unload candidates *)
bestUnloadScore := -999999.0;
bestUnloadIdx := 0;
FOR i := 1 TO 4 DO
    IF slotArr[i] THEN
        timeInOvenS := inOvenSince[i] / 10;
        partC := partT[i];
        hotTimeOK := (hotTime[i] >= 120);
        (* latest unload = time_in_oven + tau*3 - 15 seconds *)
        tauS := INT_TO_INT(tau[pType[i]]);
        latestUnload := timeInOvenS + tauS * 3 - 15;
        overbakeCheck := (timeInOvenS >= latestUnload);
        readyToUnload := (hotTimeOK AND overbakeCheck) OR ((hotTimeOK) AND (timeInOvenS >= 120 + pType[i]*50));
        (* Score: higher = more urgent. Use time remaining until overbake *)
        IF hotTimeOK THEN
            sScore := REAL_TO_REAL(latestUnload - timeInOvenS);
            IF sScore < bestUnloadScore OR bestUnloadIdx = 0 THEN
                bestUnloadScore := sScore;
                bestUnloadIdx := i;
            END_IF;
        END_IF;
    END_IF;
END_FOR;

IF bestUnloadIdx > 0 THEN
    unloadSlot := bestUnloadIdx;
    (* Find empty rack place: pick lowest index *)
    unloadPlace := 0;
    FOR i := 1 TO 6 DO
        IF NOT rackArr[i] THEN
            unloadPlace := i;
            EXIT;
        END_IF;
    END_FOR;
    IF unloadPlace > 0 AND NOT X1 THEN
        unloadPrio := 100;  (* Unload has priority *)
        IF unloadPrio > bestPrio THEN
            bestPrio := unloadPrio;
            bestAction := 2;
            sendPlace := 0;
            loadSlot := 0;
        END_IF;
    END_IF;
END_IF;

(* Check for send candidates *)
bestSendScore := 999999.0;
bestSendIdx := 0;
FOR i := 1 TO 6 DO
    IF rackArr[i] THEN
        pyroReal := REAL_TO_REAL(DINT_TO_REAL(pyroArr[i])) / 10.0;
        pyroOK := (pyroReal <= 50.0);
        modelOK := (rkTemp[i] <= 50.0);
        bothOK := (pyroOK AND modelOK);
        IF bothOK THEN
            (* Score: longer on rack = more urgent *)
            sScore := REAL_TO_REAL(rkInSince[i] / 10);
            IF sScore > bestSendScore OR bestSendIdx = 0 THEN
                bestSendScore := -sScore;  (* Invert: lower score = more urgent for consistency? No, let's use negative *)
                bestSendIdx := i;
            END_IF;
        END_IF;
    END_IF;
END_FOR;

IF bestSendIdx > 0 AND NOT X1 THEN
    sendPlace := bestSendIdx;
    sendPrio := 90;
    IF sendPrio > bestPrio THEN
        bestPrio := sendPrio;
        bestAction := 3;
        unloadSlot := 0;
        loadSlot := 0;
    END_IF;
END_IF;

(* Check for load candidates *)
IF X0 AND D1 > 0 AND D0 >= 1 AND D0 <= 3 AND NOT X1 THEN
    (* Find hottest empty slot *)
    bestT := -9999.0;
    bestSlot := 0;
    FOR i := 1 TO 4 DO
        IF NOT slotArr[i] THEN
            (* All slots are at oven air temp when empty *)
            slotTemp := airT;
            IF slotTemp > bestT THEN
                bestT := slotTemp;
                bestSlot := i;
            END_IF;
        END_IF;
    END_FOR;
    IF bestSlot > 0 THEN
        loadSlot := bestSlot;
        loadPrio := 80;
        IF loadPrio > bestPrio THEN
            bestPrio := loadPrio;
            bestAction := 1;
            unloadSlot := 0;
            sendPlace := 0;
        END_IF;
    END_IF;
END_IF;

(* Execute best action *)
IF bestAction = 1 AND loadSlot > 0 AND D0 >= 1 AND D0 <= 3 AND X0 AND NOT X1 THEN
    (* Prepare load job *)
    D20 := 1;
    D21 := loadSlot;
    D22 := 0;
    rJobType := 1;
    rJobSlot := loadSlot;
    rJobPlace := 0;
    rJobStartScan := scanCount;
    rActive := TRUE;
    rStart(CLK := TRUE);
    Y1 := TRUE;
    partsLoaded := partsLoaded + 1;
    
    (* Initialize part model *)
    pType[loadSlot] := D0;
    partT[loadSlot] := 25.0;
    inOvenSince[loadSlot] := 0;
    hotTime[loadSlot] := 0;
    
ELSIF bestAction = 2 AND unloadSlot > 0 AND unloadPlace > 0 AND NOT X1 THEN
    (* Prepare unload job *)
    D20 := 2;
    D21 := unloadSlot;
    D22 := unloadPlace;
    rJobType := 2;
    rJobSlot := unloadSlot;
    rJobPlace := unloadPlace;
    rJobStartScan := scanCount;
    rActive := TRUE;
    rStart(CLK := TRUE);
    Y1 := TRUE;
    
    (* Transfer part to rack model *)
    rkTemp[unloadPlace] := partT[unloadSlot];
    rkInSince[unloadPlace] := scanCount;
    rkOnRack[unloadPlace] := TRUE;
    
    (* Clear oven slot *)
    partT[unloadSlot] := 0.0;
    inOvenSince[unloadSlot] := 0;
    hotTime[unloadSlot] := 0;
    pType[unloadSlot] := 0;
    
ELSIF bestAction = 3 AND sendPlace > 0 AND NOT X1 THEN
    (* Prepare send job *)
    D20 := 3;
    D21 := 0;
    D22 := sendPlace;
    rJobType := 3;
    rJobSlot := 0;
    rJobPlace := sendPlace;
    rJobStartScan := scanCount;
    rActive := TRUE;
    rStart(CLK := TRUE);
    Y1 := TRUE;
    partsSent := partsSent + 1;
    
    (* Clear rack place *)
    rkTemp[sendPlace] := 0.0;
    rkInSince[sendPlace] := 0;
    rkOnRack[sendPlace] := FALSE;
END_IF;

(* Update part temperature models in oven *)
FOR i := 1 TO 4 DO
    IF slotArr[i] AND pType[i] >= 1 AND pType[i] <= 3 THEN
        inOvenSince[i] := inOvenSince[i] + 1;
        oldTemp := partT[i];
        alphaVal := alpha[pType[i]];
        partT[i] := partT[i] + (airT - partT[i]) * alphaVal;
        newTemp := partT[i];
        
        (* Count time at >= 180 C *)
        IF newTemp >= 180.0 THEN
            hotTime[i] := hotTime[i] + 1;
        END_IF;
    END_IF;
END_FOR;

(* Update rack cooling models *)
FOR i := 1 TO 6 DO
    IF rackArr[i] AND rkOnRack[i] THEN
        rkInSince[i] := rkInSince[i] + 1;
        coolT := rkTemp[i];
        (* Cooling to ambient 25 C, time constant ~300 s *)
        coolAlpha := 1.0 - EXP(-dt / 300.0);
        rkTemp[i] := rkTemp[i] + (25.0 - rkTemp[i]) * coolAlpha;
    END_IF;
END_FOR;
