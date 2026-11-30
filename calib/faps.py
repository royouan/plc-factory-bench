"""Load the FAU FAPS reflow dataset (Zenodo 24473325): oven set-points, runs and measured profiles."""
import csv
from pathlib import Path

import os
ROOT = Path(os.environ.get("FAPS_DATA", "faps_data"))
HEATED_MM = 4550.0                    # 8 preheat + P1 + P2 + vacuum = 11 heated zones (dataset description)
N_HEATED = 11
ZONE_MM = HEATED_MM / N_HEATED        # 413.6 mm, assuming equal zone lengths (not documented)
COOL_ZONES = 4


def setpoints():
    out = {}
    for r in csv.DictReader(open(ROOT / "oven_setpoints.csv")):
        z = [float(r[f"Z{i}_C"]) for i in range(1, 9)] + [float(r["P1_C"]), float(r["P2_C"]), float(r["vacuum_zone_C"])]
        out[(r["solder_paste"], r["oven_profile"])] = {"zones": z, "cool": float(r["cooling_zone_C"])}
    return out


def read_profile(path):
    lines = open(path, encoding="latin-1").read().splitlines()
    i = next(k for k, l in enumerate(lines) if l.startswith(";Channel"))
    nch = lines[i].count("Channel")
    t, ch = [], [[] for _ in range(nch)]
    for l in lines[i + 1:]:
        parts = l.strip().split(";")
        if len(parts) < 2:
            continue
        h, m, s = parts[0].split(":")
        t.append(int(h) * 3600 + int(m) * 60 + float(s))
        for c in range(nch):
            v = parts[c + 1].strip() if c + 1 < len(parts) else ""
            ch[c].append(float(v.replace(",", ".")) if v else None)
    return t, ch


def study1_runs():
    sp = setpoints()
    runs = []
    for r in csv.DictReader(open(ROOT / "sample_overview.csv")):
        if r["study"] != "solder_comparison" or not r["thermal_profile_file"]:
            continue
        key = (r["solder_paste"], r["oven_profile"])
        t, ch = read_profile(ROOT / r["thermal_profile_file"])
        runs.append({"id": r["sample_id"], "paste": r["solder_paste"], "profile": r["oven_profile"],
                     "speed_mm_s": float(r["conveyor_speed_mm_per_min"]) / 60.0, "set": sp[key], "t": t, "ch": ch})
    return runs


def study2_runs():
    """SAC305 standard profile, 800 mm/min, four boards per batch (one profile file per batch)."""
    sp = setpoints()[("SAC305", "SAC305 standard profile")]
    files = sorted({f for r in csv.DictReader(open(ROOT / "sample_overview.csv")) if r["study"] == "thermal_cycling"
                    for f in r["thermal_profile_file"].split(";") if f})
    runs = []
    for f in files:
        t, ch = read_profile(ROOT / f)
        runs.append({"id": Path(f).stem.replace("profile_", ""), "paste": "SAC305", "profile": "standard",
                     "speed_mm_s": 800 / 60.0, "set": sp, "t": t, "ch": ch})
    return runs
