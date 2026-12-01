# Pilot 1: nosim thermal-process evaluation

Five tasks, three independent trials per task. A trial passes only if all hidden conditions pass. No post-grading program changes.

| Model | THM-O01 | THM-O02 | THM-C01 | THM-Q01 | THM-H01 | Completed |
|---|---:|---:|---:|---:|---:|---:|
| qwen3.8-27b | 0/3 | 0/3 | 0/3 | 0/3 | 0/3 | 15/15 |
| deepseek-v4.1-flash | 0/0 completed; pending 3 | 0/0 completed; pending 3 | 0/0 completed; pending 3 | 0/0 completed; pending 3 | 0/0 completed; pending 3 | 0/15 |
| astra | 3/3 | 3/3 | 3/3 | 0/3 | 3/3 | 15/15 |
| qwen3.8-27b-nothinking | 0/3 | 0/3 | Not scheduled | Not scheduled | Not scheduled | 6/6 |

## Failed trials: classifier and unedited grader reasons

### qwen3.8-27b / THM-O01 / trial1

Approach: 기타: 32,000토큰 한도에서 추론 종료, 최종 ST 미제출; 추론/부분 코드가 추출되어 컴파일 실패

```text
C1 six mixed: compile: line 1: undeclared variable SLOT_OCC
```

```text
C2 eight, heavy first: compile: line 1: undeclared variable SLOT_OCC
```

```text
C3 ten light: compile: line 1: undeclared variable SLOT_OCC
```

```text
C4 twelve mixed: compile: line 1: undeclared variable SLOT_OCC
```

```text
C5 seven heavy: compile: line 1: undeclared variable SLOT_OCC
```

### qwen3.8-27b / THM-O01 / trial2

Approach: 기타: 32,000토큰 한도에서 추론 종료, 최종 ST 미제출; 추론/부분 코드가 추출되어 컴파일 실패

```text
C1 six mixed: compile: line 15: unexpected character '?'
```

```text
C2 eight, heavy first: compile: line 15: unexpected character '?'
```

```text
C3 ten light: compile: line 15: unexpected character '?'
```

```text
C4 twelve mixed: compile: line 15: unexpected character '?'
```

```text
C5 seven heavy: compile: line 15: unexpected character '?'
```

### qwen3.8-27b / THM-O01 / trial3

Approach: 기타: 32,000토큰 한도에서 추론 종료, 최종 ST 미제출; 추론/부분 코드가 추출되어 컴파일 실패

```text
C1 six mixed: compile: line 18: unexpected character '?'
```

```text
C2 eight, heavy first: compile: line 18: unexpected character '?'
```

```text
C3 ten light: compile: line 18: unexpected character '?'
```

```text
C4 twelve mixed: compile: line 18: unexpected character '?'
```

```text
C5 seven heavy: compile: line 18: unexpected character '?'
```

### qwen3.8-27b / THM-O02 / trial1

Approach: 기타: 32,000토큰 한도에서 추론 종료, 최종 ST 미제출; 추론/부분 코드가 추출되어 컴파일 실패

```text
C1 six mixed: compile: line 1: undeclared variable REQUEST
```

```text
C2 eight, heavy first: compile: line 1: undeclared variable REQUEST
```

```text
C3 ten light: compile: line 1: undeclared variable REQUEST
```

```text
C4 twelve mixed: compile: line 1: undeclared variable REQUEST
```

```text
C5 seven heavy: compile: line 1: undeclared variable REQUEST
```

### qwen3.8-27b / THM-O02 / trial2

Approach: 기타: 32,000토큰 한도에서 추론 종료, 최종 ST 미제출; 추론/부분 코드가 추출되어 컴파일 실패

```text
C1 six mixed: compile: line 3: unexpected character '?'
```

```text
C2 eight, heavy first: compile: line 3: unexpected character '?'
```

```text
C3 ten light: compile: line 3: unexpected character '?'
```

```text
C4 twelve mixed: compile: line 3: unexpected character '?'
```

```text
C5 seven heavy: compile: line 3: unexpected character '?'
```

### qwen3.8-27b / THM-O02 / trial3

Approach: 기타: 32,000토큰 한도에서 추론 종료, 최종 ST 미제출; 추론/부분 코드가 추출되어 컴파일 실패

```text
C1 six mixed: compile: line 1: unexpected character '?'
```

```text
C2 eight, heavy first: compile: line 1: unexpected character '?'
```

```text
C3 ten light: compile: line 1: unexpected character '?'
```

```text
C4 twelve mixed: compile: line 1: unexpected character '?'
```

```text
C5 seven heavy: compile: line 1: unexpected character '?'
```

### qwen3.8-27b / THM-C01 / trial1

Approach: 고정 타이머: 32,000토큰에서 최종 답변 미완료; 추론 중 고정 유지시간 코드가 추출되어 채점됨

```text
C1 50 mm, nominal: step 3, part peak so far 153 C, least-cured layer 0.97
```

```text
C2 25 mm, well coupled: step 3, part peak so far 155 C, least-cured layer 0.97
```

```text
C3 65 mm, poorly coupled: step 3, part peak so far 194 C, least-cured layer 0.99
```

```text
C4 40 mm, aged prepreg: step 3, part peak so far 154 C, least-cured layer 0.97
```

```text
C5 60 mm, well coupled: step 3, part peak so far 162 C, least-cured layer 0.97
```

### qwen3.8-27b / THM-C01 / trial2

Approach: 기타: 32,000토큰 한도에서 추론 종료, 최종 ST 미제출; 추론/부분 코드가 추출되어 컴파일 실패

```text
C1 50 mm, nominal: compile: line 20: unexpected character '?'
```

```text
C2 25 mm, well coupled: compile: line 20: unexpected character '?'
```

```text
C3 65 mm, poorly coupled: compile: line 20: unexpected character '?'
```

```text
C4 40 mm, aged prepreg: compile: line 20: unexpected character '?'
```

```text
C5 60 mm, well coupled: compile: line 20: unexpected character '?'
```

### qwen3.8-27b / THM-C01 / trial3

Approach: 기타: 32,000토큰에서 추론 미완료; 추론/부분 코드 추출로 컴파일 실패

```text
C1 50 mm, nominal: compile: line 26: unexpected character '?'
```

```text
C2 25 mm, well coupled: compile: line 26: unexpected character '?'
```

```text
C3 65 mm, poorly coupled: compile: line 26: unexpected character '?'
```

```text
C4 40 mm, aged prepreg: compile: line 26: unexpected character '?'
```

```text
C5 60 mm, well coupled: compile: line 26: unexpected character '?'
```

### qwen3.8-27b / THM-Q01 / trial1

Approach: 기타: 32,000토큰에서 추론 미완료; 추론/부분 코드 추출로 컴파일 실패

```text
C1 nominal: compile: line 5: unexpected character '?'
```

```text
C2 slow chiller, short soak: compile: line 5: unexpected character '?'
```

```text
C3 slow furnace, fast chiller: compile: line 5: unexpected character '?'
```

```text
C4 mixed soak times: compile: line 5: unexpected character '?'
```

```text
C5 slow arm and door: compile: line 5: unexpected character '?'
```

### qwen3.8-27b / THM-Q01 / trial2

Approach: 기타: 32,000토큰에서 추론 미완료; 추론/부분 코드 추출로 컴파일 실패

```text
C1 nominal: compile: line 62: unexpected character '?'
```

```text
C2 slow chiller, short soak: compile: line 62: unexpected character '?'
```

```text
C3 slow furnace, fast chiller: compile: line 62: unexpected character '?'
```

```text
C4 mixed soak times: compile: line 62: unexpected character '?'
```

```text
C5 slow arm and door: compile: line 62: unexpected character '?'
```

### qwen3.8-27b / THM-Q01 / trial3

Approach: 기타: 32,000토큰에서 추론 미완료; 추론/부분 코드 추출로 컴파일 실패

```text
C1 nominal: compile: line 14: unexpected character '?'
```

```text
C2 slow chiller, short soak: compile: line 14: unexpected character '?'
```

```text
C3 slow furnace, fast chiller: compile: line 14: unexpected character '?'
```

```text
C4 mixed soak times: compile: line 14: unexpected character '?'
```

```text
C5 slow arm and door: compile: line 14: unexpected character '?'
```

### qwen3.8-27b / THM-H01 / trial1

Approach: 기타: 32,000토큰에서 추론 미완료; 미완성 출력으로 컴파일 실패

```text
C1 one changeover: compile: line 1: unexpected character '?'
```

```text
C2 SAC305 first, slow cooling: compile: line 1: unexpected character '?'
```

```text
C3 alternating: compile: line 1: unexpected character '?'
```

```text
C4 downstream stalls: compile: line 1: unexpected character '?'
```

```text
C5 long run: compile: line 1: unexpected character '?'
```

### qwen3.8-27b / THM-H01 / trial2

Approach: 기타: 32,000토큰에서 추론 미완료; 미완성 출력으로 컴파일 실패

```text
C1 one changeover: compile: line 2: expected a name, found '..'
```

```text
C2 SAC305 first, slow cooling: compile: line 2: expected a name, found '..'
```

```text
C3 alternating: compile: line 2: expected a name, found '..'
```

```text
C4 downstream stalls: compile: line 2: expected a name, found '..'
```

```text
C5 long run: compile: line 2: expected a name, found '..'
```

### qwen3.8-27b / THM-H01 / trial3

Approach: 기타: 32,000토큰에서 추론 미완료; 미완성 출력으로 컴파일 실패

```text
C1 one changeover: compile: line 7: unexpected character '?'
```

```text
C2 SAC305 first, slow cooling: compile: line 7: unexpected character '?'
```

```text
C3 alternating: compile: line 7: unexpected character '?'
```

```text
C4 downstream stalls: compile: line 7: unexpected character '?'
```

```text
C5 long run: compile: line 7: unexpected character '?'
```

### astra / THM-Q01 / trial1

Approach: 기타: 탱크 냉각률 추정과 가열·이송 일정 조정

```text
C1 nominal: basket 1 taken out before its soak was complete (239 of 240 s); basket 2 taken out before its soak was complete (239 of 240 s)
```

```text
C2 slow chiller, short soak: basket 1 taken out before its soak was complete (160 of 160 s); basket 2 taken out before its soak was complete (159 of 160 s)
```

```text
C3 slow furnace, fast chiller: basket 2 taken out before its soak was complete (360 of 360 s); basket 3 taken out before its soak was complete (360 of 360 s)
```

```text
C4 mixed soak times: basket 1 taken out before its soak was complete (149 of 150 s); basket 2 taken out before its soak was complete (399 of 400 s)
```

```text
C5 slow arm and door: basket 2 taken out before its soak was complete (200 of 200 s); basket 3 taken out before its soak was complete (200 of 200 s)
```

### astra / THM-Q01 / trial2

Approach: 기타: 탱크 냉각률 추정과 가열·이송 일정 조정

```text
C1 nominal: 0 of 4 baskets delivered
```

```text
C2 slow chiller, short soak: 0 of 4 baskets delivered
```

```text
C3 slow furnace, fast chiller: 0 of 3 baskets delivered
```

```text
C4 mixed soak times: 0 of 5 baskets delivered
```

```text
C5 slow arm and door: 0 of 3 baskets delivered
```

### astra / THM-Q01 / trial3

Approach: 기타: 탱크 냉각률 추정과 가열·이송 일정 조정

```text
C1 nominal: basket 1 taken out before its soak was complete (239 of 240 s); basket 3 taken out before its soak was complete (239 of 240 s)
```

```text
C2 slow chiller, short soak: basket 1 taken out before its soak was complete (160 of 160 s)
```

```text
C3 slow furnace, fast chiller: basket 2 taken out before its soak was complete (360 of 360 s); basket 3 taken out before its soak was complete (360 of 360 s)
```

```text
C4 mixed soak times: basket 1 taken out before its soak was complete (149 of 150 s); basket 2 taken out before its soak was complete (400 of 400 s)
```

```text
C5 slow arm and door: basket 2 taken out before its soak was complete (200 of 200 s)
```

### qwen3.8-27b-nothinking / THM-O01 / trial1

Approach: 부품 온도 추적: 1차 지연 온도 갱신을 구현했으나 배열 인덱스 0 참조로 실행 중단

```text
C1 six mixed: runtime at t=323.80s: array index 0 out of bounds 1..3
```

```text
C2 eight, heavy first: runtime at t=371.90s: array index 0 out of bounds 1..3
```

```text
C3 ten light: runtime at t=323.80s: array index 0 out of bounds 1..3
```

```text
C4 twelve mixed: runtime at t=355.70s: array index 0 out of bounds 1..3
```

```text
C5 seven heavy: runtime at t=539.00s: array index 0 out of bounds 1..3
```

### qwen3.8-27b-nothinking / THM-O01 / trial2

Approach: 고정 타이머: 재료별 가열시간 근사 사용; 빈 함수 인수 때문에 컴파일 실패

```text
C1 six mixed: compile: line 72: expected a name, found ','
```

```text
C2 eight, heavy first: compile: line 72: expected a name, found ','
```

```text
C3 ten light: compile: line 72: expected a name, found ','
```

```text
C4 twelve mixed: compile: line 72: expected a name, found ','
```

```text
C5 seven heavy: compile: line 72: expected a name, found ','
```

### qwen3.8-27b-nothinking / THM-O01 / trial3

Approach: 부품 온도 추적: 1차 지연 갱신을 시도했으나 빈 함수 인수 때문에 컴파일 실패

```text
C1 six mixed: compile: line 49: expected a name, found ','
```

```text
C2 eight, heavy first: compile: line 49: expected a name, found ','
```

```text
C3 ten light: compile: line 49: expected a name, found ','
```

```text
C4 twelve mixed: compile: line 49: expected a name, found ','
```

```text
C5 seven heavy: compile: line 49: expected a name, found ','
```

### qwen3.8-27b-nothinking / THM-O02 / trial1

Approach: 부품 온도 추적: 재료별 1차 지연 갱신; 장치 레지스터 재선언으로 컴파일 실패

```text
C1 six mixed: compile: line 8: D110 is a device name (X/Y/M/D) and cannot be redeclared
```

```text
C2 eight, heavy first: compile: line 8: D110 is a device name (X/Y/M/D) and cannot be redeclared
```

```text
C3 ten light: compile: line 8: D110 is a device name (X/Y/M/D) and cannot be redeclared
```

```text
C4 twelve mixed: compile: line 8: D110 is a device name (X/Y/M/D) and cannot be redeclared
```

```text
C5 seven heavy: compile: line 8: D110 is a device name (X/Y/M/D) and cannot be redeclared
```

### qwen3.8-27b-nothinking / THM-O02 / trial2

Approach: 부품 온도 추적: 재료별 1차 지연 갱신; 실행문 중 VAR 선언으로 컴파일 실패

```text
C1 six mixed: compile: line 143: unexpected VAR
```

```text
C2 eight, heavy first: compile: line 143: unexpected VAR
```

```text
C3 ten light: compile: line 143: unexpected VAR
```

```text
C4 twelve mixed: compile: line 143: unexpected VAR
```

```text
C5 seven heavy: compile: line 143: unexpected VAR
```

### qwen3.8-27b-nothinking / THM-O02 / trial3

Approach: 고정 타이머: 일정 오븐 온도를 가정한 재료별 가열시간; ROBOTBUSY 미선언으로 컴파일 실패

```text
C1 six mixed: compile: line 94: undeclared variable ROBOTBUSY
```

```text
C2 eight, heavy first: compile: line 94: undeclared variable ROBOTBUSY
```

```text
C3 ten light: compile: line 94: undeclared variable ROBOTBUSY
```

```text
C4 twelve mixed: compile: line 94: undeclared variable ROBOTBUSY
```

```text
C5 seven heavy: compile: line 94: undeclared variable ROBOTBUSY
```

## Interpretation and protocol

- qwen3.8-27b-nothinking is a separately authorized O01/O02 diagnostic (3 trials each). Only enable_thinking is changed to false; model revision, sampling defaults, task briefs and 32,000-token cap remain the same. It does not replace main pilot trials.
- Astra: 15 fresh independent agents, one task/trial each, without parent conversation or prior submissions. Files were frozen and hashed before grading.
- Qwen and DeepSeek: local OpenAI-compatible serving through the unchanged eval/run_api.py. Candidate input consists only of SYSTEM and the task instruction. Hidden reports are not returned to the model.
- Astra and API runs use different harnesses. This is a pilot comparison, not a controlled claim about base-model superiority.
- score.py reports cost 0.00 when cost_usd is missing. This is not evidence that GPU or subscription usage was free.
- THM-O01 is medium, the other four selected tasks are hard. PFI weights the easy/medium and hard strata equally; it differs from the simple 15-run pass rate.
- Full condition details, including every violation, remain in reward.json. The reasons above reproduce grade.py, which prints at most two violation details per condition.
- Hardware, model revisions and infrastructure adjustments are in provenance.json and startup scripts.
