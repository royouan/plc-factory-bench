"""Reflow oven and board model calibrated on measured profiles.

Calibration data: S. Meier, A. Gökçen, J. Franke, M. Ockel, "Reflow soldering data: low-melting-point and
recycled solder pastes in SMT", FAU FAPS, Zenodo 24473325 (CC BY 4.0). Oven: Rehm VXP+ Nitro 4200/834 VAC.
Fit: calib/fit.py on all 17 measured profiles (11 Study 1 runs, 6 Study 2 SAC305 batches), RMSE 12.4 C.

What is calibrated:     zone layout and length, board time constant, air factor, zone blending,
                        cooling-section air and time constant, real recipes and conveyor speeds.
What is NOT calibrated: how fast zone air follows a set-point change (the dataset holds no warm-up or
                        changeover logs). Those time constants are assumptions, varied by condition.
"""
from __future__ import annotations

import math

import numpy as np

AMB = 25.0
N_HEATED = 11                      # 8 preheat, 2 peak, 1 vacuum (used as a third peak zone)
N_COOL = 4
ZONE_M = 4.550 / N_HEATED          # 0.4136 m; equal zone lengths assumed (not documented)
HEATED_M = ZONE_M * N_HEATED       # 4.55 m
OVEN_M = ZONE_M * (N_HEATED + N_COOL)  # 6.20 m

# calibrated parameters (calib/fit_result.json)
TAU_BOARD = 30.1                   # s, 100 x 100 x 1.6 mm FR-4 test board with 100 components
AIR_FACTOR = 1.046                 # effective air temperature = AMB + AIR_FACTOR * (set-point - AMB)
BLEND_M = 0.825                    # width over which neighbouring zones' air mixes
COOL_AIR = 53.5                    # C, cooling section air
TAU_COOL = 5.6                     # s, board time constant in the cooling section (forced convection)

# real recipes from the dataset (oven_setpoints.csv): 11 heated set-points (C), conveyor speed (mm/s)
RECIPES = {
    1: {"name": "Durafuse LT (low-temperature paste), reference profile",
        "zones": [100, 130, 160, 180, 215, 215, 215, 215, 215, 215, 230], "speed": 900 / 60.0},
    2: {"name": "SAC305, standard profile",
        "zones": [145, 155, 155, 170, 175, 175, 185, 190, 190, 270, 265], "speed": 800 / 60.0},
}

_EDGES = np.arange(N_HEATED + N_COOL + 1) * ZONE_M
_GRID = np.arange(-1.0, OVEN_M + 1.0, 0.01)          # 1 cm air-temperature grid


def air_grid(zone_temps):
    """Air temperature on _GRID for the 11 heated zone air temperatures."""
    vals = [AMB] + [AMB + AIR_FACTOR * (z - AMB) for z in zone_temps] + [COOL_AIR] * N_COOL + [AMB]
    T = np.full_like(_GRID, vals[0])
    s = BLEND_M / 4.0
    for i, e in enumerate(_EDGES):
        T += (vals[i + 1] - vals[i]) / (1.0 + np.exp(-(_GRID - e) / s))
    return T


def air_at(grid, x):
    i = int(round((x + 1.0) / 0.01))
    if i <= 0:
        return float(grid[0])
    if i >= len(grid):
        return float(grid[-1])
    return float(grid[i])


def board_step(T, air, x, dt, tau_board=TAU_BOARD):
    tau = TAU_COOL if x > HEATED_M else tau_board
    return T + (air - T) * (1.0 - math.exp(-dt / tau))


def board_profile(zone_temps, speed_mm_s, tau_board=TAU_BOARD, dt=0.5, x0=-0.3, x_end=None):
    """Board temperature every dt seconds for a board crossing the oven at constant zones and speed."""
    grid = air_grid(zone_temps)
    v = speed_mm_s / 1000.0
    x_end = OVEN_M + 0.3 if x_end is None else x_end
    x, T, out = x0, AMB, []
    while x < x_end:
        T = board_step(T, air_at(grid, x), x, dt, tau_board)
        out.append(T)
        x += v * dt
    return out


def profile_metrics(hist, dt, liquidus=None, above=None):
    """peak, max ramp before the peak (2 s windows), time above a threshold, max cooling rate."""
    peak = max(hist)
    ip = hist.index(peak)
    n = max(1, int(round(2.0 / dt)))
    ramp = max(((hist[i + n] - hist[i]) / (n * dt) for i in range(0, max(0, ip - n))), default=0.0)
    cool = max(((hist[i] - hist[i + n]) / (n * dt) for i in range(ip, len(hist) - n)), default=0.0)
    thr = above if above is not None else (liquidus if liquidus is not None else peak - 20)
    tal = sum(1 for T in hist if T > thr) * dt
    return {"peak": peak, "ramp": ramp, "tal": tal, "cool": cool}


def golden_window(recipe_id, peak_tol=8.0, tal_tol=0.35):
    """Golden-profile window: the profile the recipe gives on the nominal board, with tolerances.

    Peak within +-peak_tol C of the golden peak; time above (golden peak - 20 C) within +-tal_tol of the
    golden value; ramp at most 3 C/s. A line qualifies its profile this way when it matches a known-good
    profile; the solder datasheet windows are not used (not part of the calibration data).
    """
    r = RECIPES[recipe_id]
    g = profile_metrics(board_profile(r["zones"], r["speed"]), 0.5)
    thr = g["peak"] - 20.0
    return {"peak": (g["peak"] - peak_tol, g["peak"] + peak_tol), "above_c": thr,
            "tal": (g["tal"] * (1 - tal_tol), g["tal"] * (1 + tal_tol)), "ramp_max": 3.0, "golden": g}


def judge(hist, dt, window):
    m = profile_metrics(hist, dt, above=window["above_c"])
    why = []
    lo, hi = window["peak"]
    if not lo <= m["peak"] <= hi:
        why.append(f"peak {m['peak']:.1f} C outside {lo:.0f}-{hi:.0f}")
    lo, hi = window["tal"]
    if not lo <= m["tal"] <= hi:
        why.append(f"{m['tal']:.0f} s above {window['above_c']:.0f} C, outside {lo:.0f}-{hi:.0f} s")
    if m["ramp"] > window["ramp_max"]:
        why.append(f"ramp {m['ramp']:.2f} C/s above {window['ramp_max']}")
    return not why, {k: round(v, 1) for k, v in m.items()}, why
