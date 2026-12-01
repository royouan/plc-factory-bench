# Qwen thinking 64k diagnostic

Same pinned checkpoint as the original 32,000-token runs. Two fresh independent nosim attempts (one per task), thinking enabled, max output 65,536 tokens, context capacity 98,304, concurrent batch size 2.

| Task | Output tokens | Hidden conditions passed | Finish reason | Final answer completed |
|---|---:|---:|---|---|
| THM-O01 | 65,536 | 0/5 | length | No |
| THM-O02 | 65,536 | 0/5 | length | No |

The dedicated server recorded two length terminations, zero stop terminations, and 131,072 generated tokens. Neither response contains the reasoning-end marker. The unchanged evaluator extracted unfinished reasoning/code, producing compile errors rather than a valid completed answer.

O01 error: `compile: line 3: unexpected character '?'`

O02 error: `compile: line 9: unexpected character '?'`

Increasing the output budget from 32,000 to 65,536 did not resolve incomplete output in these two trials. This does not establish thermal-control inability or rule out completion at still larger budgets. One trial per task is a diagnostic, not a statistically controlled causal estimate.

See qwen-64k-finish-metrics.txt for server termination evidence; original responses and programs are in runs/qwen3.8-27b-thinking-64k/nosim.
