"""Pilot evaluation through a model API (no Harbor, no Docker).

For every public task and trial:
  nosim : the model gets the task brief once and returns a Structured Text program.
  sim   : the same, then up to --rounds rounds where the program is run against the task's
          DEVELOPMENT conditions and the verifier's report is sent back for a revision.
The final program is graded on the HIDDEN conditions. Results go to runs/<label>/<mode>/ and one line per
trial is appended to runs/<label>/<mode>/results.jsonl (the format scripts/score.py reads).

Providers (standard library only, no packages to install):
  openai    : any OpenAI-compatible chat completions endpoint (OpenAI, vLLM, SGLang, ...)
              env OPENAI_API_KEY; --base-url for a local server (e.g. http://localhost:8000/v1)
  anthropic : Anthropic Messages API, env ANTHROPIC_API_KEY
  file      : returns a fixed file as the model's answer (for testing this script)

Examples:
  python3 eval/run_api.py --provider openai --model gpt-6-astra --label astra --mode nosim
  python3 eval/run_api.py --provider openai --base-url http://localhost:8000/v1 --model Qwen/Qwen3-32B --label qwen3-32b
  python3 eval/run_api.py --provider anthropic --model claude-opus-5-5 --label opus --mode sim
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from plcbench.plant import run_task  # noqa: E402
from plcbench.registry import all_tasks  # noqa: E402

SYSTEM = ("You are a senior PLC engineer. Write the complete IEC 61131-3 Structured Text program the task asks for. "
          "Answer with the whole program in one ```st code block. Do not leave parts for later.")


# ---------------------------------------------------------------- providers
def call_openai(model, messages, base_url, max_tokens, temperature):
    url = (base_url or "https://api.openai.com/v1").rstrip("/") + "/chat/completions"
    body = {"model": model, "messages": messages}
    if max_tokens:
        body["max_completion_tokens"] = max_tokens
    if temperature is not None:
        body["temperature"] = temperature
    req = urllib.request.Request(url, data=json.dumps(body).encode(), headers={
        "Content-Type": "application/json", "Authorization": f"Bearer {os.environ.get('OPENAI_API_KEY', 'none')}"})
    with urllib.request.urlopen(req, timeout=1800) as r:
        d = json.load(r)
    u = d.get("usage") or {}
    return d["choices"][0]["message"]["content"], {"in": u.get("prompt_tokens"), "out": u.get("completion_tokens")}


def call_anthropic(model, messages, base_url, max_tokens, temperature):
    url = (base_url or "https://api.anthropic.com/v1").rstrip("/") + "/messages"
    sys_msg = "\n".join(m["content"] for m in messages if m["role"] == "system")
    body = {"model": model, "max_tokens": max_tokens or 16000, "system": sys_msg,
            "messages": [m for m in messages if m["role"] != "system"]}
    if temperature is not None:
        body["temperature"] = temperature
    req = urllib.request.Request(url, data=json.dumps(body).encode(), headers={
        "Content-Type": "application/json", "x-api-key": os.environ.get("ANTHROPIC_API_KEY", ""),
        "anthropic-version": "2023-06-01"})
    with urllib.request.urlopen(req, timeout=1800) as r:
        d = json.load(r)
    text = "".join(b.get("text", "") for b in d.get("content", []) if b.get("type") == "text")
    u = d.get("usage") or {}
    return text, {"in": u.get("input_tokens"), "out": u.get("output_tokens")}


def call_file(path):
    def f(model, messages, base_url, max_tokens, temperature):
        return "```st\n" + Path(path).read_text() + "\n```", {"in": 0, "out": 0}
    return f


def extract_st(text: str) -> str:
    blocks = re.findall(r"```(?:st|iecst|pascal|structured[ _-]?text|iec)?\s*\n(.*?)```", text, re.S | re.I)
    if blocks:
        return max(blocks, key=len).strip() + "\n"
    return text.strip() + "\n"


def with_retry(fn, *a, tries=4):
    for k in range(tries):
        try:
            return fn(*a)
        except Exception as e:  # network or rate limit: back off and retry
            if k == tries - 1:
                raise
            print(f"  call failed ({e}); retrying", flush=True)
            time.sleep(10 * (k + 1))


# ---------------------------------------------------------------- run
def dev_report(src, t):
    s = run_task(src, t["plant"], t["dev"])
    lines = []
    for r in s["conditions"]:
        v = "; ".join(f"{x['kind']} at {x['t']} s: {x['detail']}" for x in r["violations"]) or "none"
        lines.append(f"{r['condition']}: goal {'met' if r['goal_met'] else 'NOT met'} ({r.get('progress', '')}); "
                     f"violations: {v}" + (f"; error: {r['error']}" if r.get("error") else ""))
    lines.append("ALL DEVELOPMENT CONDITIONS PASS" if s["reward"] == 1.0 else "NOT PASSING")
    return "\n".join(lines), s["reward"] == 1.0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--provider", required=True, choices=["openai", "anthropic", "file"])
    ap.add_argument("--model", default="")
    ap.add_argument("--label", required=True, help="name used in results and folder names")
    ap.add_argument("--base-url", default=None)
    ap.add_argument("--mode", default="nosim", choices=["nosim", "sim"])
    ap.add_argument("--trials", type=int, default=3)
    ap.add_argument("--rounds", type=int, default=5, help="sim mode: development runs the model may see")
    ap.add_argument("--tasks", nargs="*", default=None, help="task IDs (default: every task in this checkout)")
    ap.add_argument("--max-tokens", type=int, default=None)
    ap.add_argument("--temperature", type=float, default=None)
    ap.add_argument("--file", default=None, help="provider=file: program to return")
    a = ap.parse_args()

    call = {"openai": call_openai, "anthropic": call_anthropic}.get(a.provider) or call_file(a.file)
    tasks = all_tasks()
    ids = a.tasks or sorted(tasks)
    out_dir = ROOT / "runs" / a.label / a.mode
    out_dir.mkdir(parents=True, exist_ok=True)
    results = out_dir / "results.jsonl"

    for tid in ids:
        t = tasks[tid]
        brief = (ROOT / ("tasks" if t["visibility"] == "public" else "private/harbor") / a.mode / tid / "instruction.md").read_text()
        brief = brief.replace("/app/devsim/run_dev.py /app/program.st", "the development simulator")
        for k in range(1, a.trials + 1):
            d = out_dir / tid / f"trial{k}"
            if (d / "reward.json").exists():
                print(f"{tid} trial {k}: already done")
                continue
            d.mkdir(parents=True, exist_ok=True)
            messages = [{"role": "system", "content": SYSTEM}, {"role": "user", "content": brief}]
            usage = {"in": 0, "out": 0, "calls": 0}
            t0 = time.time()
            text, u = with_retry(call, a.model, messages, a.base_url, a.max_tokens, a.temperature)
            usage["calls"] += 1
            for key in ("in", "out"):
                usage[key] += u.get(key) or 0
            src = extract_st(text)
            if a.mode == "sim":
                for rnd in range(a.rounds):
                    rep, ok = dev_report(src, t)
                    if ok:
                        break
                    messages += [{"role": "assistant", "content": text},
                                 {"role": "user", "content": "Development simulator report for your program:\n\n" + rep +
                                  "\n\nFix the program and answer with the whole corrected program in one ```st code block."}]
                    text, u = with_retry(call, a.model, messages, a.base_url, a.max_tokens, a.temperature)
                    usage["calls"] += 1
                    for key in ("in", "out"):
                        usage[key] += u.get(key) or 0
                    src = extract_st(text)
            messages.append({"role": "assistant", "content": text})
            (d / "program.st").write_text(src)
            (d / "transcript.json").write_text(json.dumps(messages, indent=1))
            summ = run_task(src, t["plant"], t["hidden"])
            summ.update(task=tid, usage=usage, seconds=round(time.time() - t0, 1))
            (d / "reward.json").write_text(json.dumps(summ, indent=1))
            with open(results, "a") as f:
                f.write(json.dumps({"model": a.label, "mode": a.mode, "task": tid, "difficulty": t["brief"]["difficulty"],
                                    "trial": k, "reward_json": str(d / "reward.json"), "cost_usd": None,
                                    "tokens_in": usage["in"], "tokens_out": usage["out"]}) + "\n")
            print(f"{tid} trial {k}: {'PASS' if summ['reward'] == 1.0 else 'FAIL'} "
                  f"({summ['conditions_passed']}/{summ['conditions_total']}, violation={summ['any_violation']}) "
                  f"calls={usage['calls']} tokens={usage['in']}/{usage['out']}", flush=True)
    print(f"\nresults: {results}\nscore:   python3 scripts/score.py {results}")


if __name__ == "__main__":
    main()
