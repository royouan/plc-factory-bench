"""Build the data files the site reads (docs/data/).

- baselines.json : every baseline program on every task (aggregates only for private tasks)
- tasks.json     : public task briefs and counts
- replays/<ID>-<program>.json : closed-loop traces of public tasks, for the replay pages

Usage: python scripts/build_site_data.py
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from plcbench.plant import run_task  # noqa: E402
from plcbench.registry import all_tasks
sys.path.insert(0, str(ROOT / "scripts"))
from briefs_ko import KO, LABELS, SUITE  # noqa: E402

OUT = ROOT / "docs" / "data"
EVERY = 2
PAGE = """<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>{id} {title} · PLC-Factory Bench</title>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Barlow+Condensed:wght@600;700&family=IBM+Plex+Sans+KR:wght@400;500;600&family=IBM+Plex+Mono:wght@400;500&display=swap">
<link rel="stylesheet" href="../../assets/site.css">
<script>window.BASE = "../../"; window.TASK = "{id}";</script>
<script src="../../assets/app.js"></script>
</head>
<body>
<main id="main"></main>
<script src="../../assets/task.js"></script>
</body>
</html>
"""   # keep every 2nd recorded snapshot (recorded every 100 ms -> 200 ms)


def programs_for(tid, vis):
    sol = ROOT / ("solutions" if vis == "public" else "private/solutions") / f"{tid}.st"
    bdir = ROOT / ("baselines" if vis == "public" else "private/baselines")
    naive = sorted(bdir.glob(f"{tid}_*.st"))
    progs = [("empty", "Empty program", ROOT / "baselines" / "empty.st")]
    for i, f in enumerate(naive):
        progs.append(("naive" if i == 0 else f"naive{i + 1}", f.stem.split("_", 1)[1].replace("_", " "), f))
    progs.append(("reference", "Reference", sol))
    return progs


def main():
    tasks = all_tasks()
    (OUT / "replays").mkdir(parents=True, exist_ok=True)
    base_rows = []
    pub = []
    for tid, t in sorted(tasks.items()):
        vis, b = t["visibility"], t["brief"]
        entry = {"id": tid, "visibility": vis, "difficulty": b["difficulty"], "suite": b["suite"],
                 "suite_ko": SUITE.get(b["suite"], b["suite"]), "conditions": len(t["hidden"])}
        ko = KO.get(tid) if vis == "public" else None
        if vis == "public":
            assert ko, f"no Korean brief for {tid}"
            for key in ("devices", "io", "spec", "safety", "ranges"):
                assert len(ko[key]) == len(b[key]), f"{tid} {key}: {len(ko[key])} Korean vs {len(b[key])} English"
            assert len(ko["conds"]) == len(t["hidden"]), f"{tid} conds"
            entry.update({k + "_ko": ko[k] for k in ("title", "summary", "devices", "io", "spec", "completion", "safety", "ranges")})
        if vis == "public":
            entry.update({"title": b["title"], "summary": b["summary"], "devices": b["devices"], "io": b["io"],
                          "spec": b["spec"], "completion": b["completion"], "safety": b["safety"],
                          "ranges": b["ranges"], "programs": []})
        for key, label, path in programs_for(tid, vis):
            src = path.read_text()
            summ, replays = run_task(src, t["plant"], t["hidden"], replay=True)
            row = {"task": tid, "visibility": vis, "difficulty": b["difficulty"], "program": key, "label": label,
                   "passed": summ["reward"] == 1.0, "conditions_passed": summ["conditions_passed"],
                   "conditions_total": summ["conditions_total"], "any_violation": summ["any_violation"],
                   "any_damage": summ["any_damage"]}
            base_rows.append(row)
            print(f"{tid:8} {key:10} {summ['conditions_passed']}/{summ['conditions_total']}")
            if vis == "public":
                runs = []
                for i, (r, rp) in enumerate(zip(summ["conditions"], replays)):
                    rp["condition"] = dict(rp["condition"], name_ko=ko["conds"][i])
                    runs.append({"result": r, "condition": rp["condition"], "events": rp["events"],
                                 "trace": rp["trace"][::max(EVERY, len(rp["trace"]) // 1500)]})
                (OUT / "replays" / f"{tid}-{key}.json").write_text(json.dumps(
                    {"task": tid, "program": key, "label": label, "source": src, "runs": runs}, separators=(",", ":")))
                entry["programs"].append({"key": key, "label": label, "label_ko": LABELS.get(label, label), "passed": row["passed"],
                                          "conditions_passed": row["conditions_passed"]})
        pub.append(entry)
    for e in pub:
        if e["visibility"] == "public":
            d = ROOT / "docs" / "tasks" / e["id"]
            d.mkdir(parents=True, exist_ok=True)
            (d / "index.html").write_text(PAGE.format(id=e["id"], title=e["title"]))
    (OUT / "baselines.json").write_text(json.dumps(base_rows, indent=1))
    (OUT / "tasks.json").write_text(json.dumps(pub, indent=1))
    print("wrote", OUT)


if __name__ == "__main__":
    main()
