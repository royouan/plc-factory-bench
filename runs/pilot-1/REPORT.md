# Pilot 1: nosim thermal-process evaluation

Five tasks, three independent trials per task. A trial passes only if all hidden conditions pass. No post-grading program changes.

| Model | THM-O01 | THM-O02 | THM-C01 | THM-Q01 | THM-H01 | Completed |
|---|---:|---:|---:|---:|---:|---:|
| qwen3.8-27b | 0/2 completed; pending 1 | 0/0 completed; pending 3 | 0/0 completed; pending 3 | 0/0 completed; pending 3 | 0/0 completed; pending 3 | 2/15 |
| deepseek-v4.1-flash | 0/0 completed; pending 3 | 0/0 completed; pending 3 | 0/0 completed; pending 3 | 0/0 completed; pending 3 | 0/0 completed; pending 3 | 0/15 |
| astra | 3/3 | 3/3 | 3/3 | 0/3 | 3/3 | 15/15 |

## Failed trials: classifier and unedited grader reasons

### qwen3.8-27b / THM-O01 / trial1

Approach: 기타: 32,000토큰 상한에서 최종 답안 미완성, 추출된 프로그램은 선언 없는 코드 조각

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

Approach: 기타: 32,000토큰 상한에서 최종 ST 미제출, 자연어 추론이 프로그램으로 처리됨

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
