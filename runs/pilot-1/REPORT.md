# Pilot 1: nosim thermal-process evaluation

Five tasks, three independent trials per task. A trial passes only if all hidden conditions pass. No post-grading program changes.

| Model | THM-O01 | THM-O02 | THM-C01 | THM-Q01 | THM-H01 | Completed |
|---|---:|---:|---:|---:|---:|---:|
| qwen3.8-27b | 0/3 | 0/3 | 0/2 completed; pending 1 | 0/0 completed; pending 3 | 0/0 completed; pending 3 | 8/15 |
| deepseek-v4.1-flash | 0/0 completed; pending 3 | 0/0 completed; pending 3 | 0/0 completed; pending 3 | 0/0 completed; pending 3 | 0/0 completed; pending 3 | 0/15 |
| astra | 3/3 | 3/3 | 3/3 | 0/3 | 3/3 | 15/15 |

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

## Interpretation and protocol

- Astra: 15 fresh independent agents, one task/trial each, without parent conversation or prior submissions. Files were frozen and hashed before grading.
- Qwen and DeepSeek: local OpenAI-compatible serving through the unchanged eval/run_api.py. Candidate input consists only of SYSTEM and the task instruction. Hidden reports are not returned to the model.
- Astra and API runs use different harnesses. This is a pilot comparison, not a controlled claim about base-model superiority.
- score.py reports cost 0.00 when cost_usd is missing. This is not evidence that GPU or subscription usage was free.
- THM-O01 is medium, the other four selected tasks are hard. PFI weights the easy/medium and hard strata equally; it differs from the simple 15-run pass rate.
- Full condition details, including every violation, remain in reward.json. The reasons above reproduce grade.py, which prints at most two violation details per condition.
- Hardware, model revisions and infrastructure adjustments are in provenance.json and startup scripts.
