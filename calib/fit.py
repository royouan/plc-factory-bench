"""Fit a lumped board model to the FAPS Study 1 profiles.

Board:  dT/dt = (T_air(x) - T) / tau,   x = v * (t - t0)
Air:    zone set-points over 11 equal heated zones (4550 mm), blended across a boundary width B,
        scaled toward ambient by an air factor k (T_air = 25 + k (SP - 25)); 4 cooling zones after.
Fitted: global tau, k, B, cooling air temperature, per-run entry time t0.
"""
import math, sys
import numpy as np
from faps import study1_runs, ZONE_MM, N_HEATED, COOL_ZONES

AMB = 25.0


def air_profile(zones, cool_air, k, B, x):
    edges = np.arange(N_HEATED + COOL_ZONES + 1) * ZONE_MM
    vals = [AMB] + [AMB + k * (z - AMB) for z in zones] + [cool_air] * COOL_ZONES + [AMB]
    # piecewise constant on segments (-inf,0), zones..., (end, inf), blended by a smooth step of width B
    seg = np.zeros_like(x) + vals[0]
    for i, e in enumerate(edges):
        w = 1.0 / (1.0 + np.exp(-(x - e) / max(B / 4.0, 1e-3)))
        seg = seg + (vals[i + 1] - vals[i]) * w
    return seg


def position(t, v, t0, dwell):
    """Conveyor position; with dwell > 0 the board stops for `dwell` s in the middle of the vacuum zone."""
    x = v * (t - t0)
    if dwell > 0:
        xv = (N_HEATED - 0.5) * ZONE_MM
        tv = t0 + xv / v
        x = np.where(t < tv, x, np.where(t < tv + dwell, xv, v * (t - t0 - dwell)))
    return x


def simulate(run, tau, k, B, cool_air, t0, tau_cool=None, dwell=0.0, beta=0.0):
    t = np.array(run["t"])
    v = run["speed_mm_s"]
    x = position(t, v, t0, dwell)
    Ta = air_profile(run["set"]["zones"], cool_air, k, B, x)
    dt = 0.5
    end_heat = N_HEATED * ZONE_MM
    tc = np.where(x > end_heat, tau_cool or tau, tau)
    a = 1 - np.exp(-dt / tc)
    T = np.empty_like(t)
    T[0] = first_valid(run)
    # first-order filter, written as a loop over numpy scalars is slow; use the closed form per sample
    Tv = T[0]
    out = T
    av, Tav = a.tolist(), Ta.tolist()
    for i in range(1, len(av)):
        # beta: heat transfer grows with temperature (radiation, gas properties); 0 = constant coefficient
        g = 1.0 + beta * ((Tav[i] + Tv) / 2.0 - 100.0) / 100.0
        Tv += (Tav[i] - Tv) * min(1.0, av[i] * max(g, 0.05))
        out[i] = Tv
    return out


def first_valid(run):
    return np.nanmean([c[0] for c in run["ch"] if c[0] is not None])


def series(run, c):
    return np.array([np.nan if v is None else v for v in run["ch"][c]])


def primary_channel(run):
    peaks = [np.nanmax(series(run, c)) for c in range(len(run["ch"]))]
    return int(np.argmax(peaks))


def rmse(a, b):
    m = ~np.isnan(b)
    return float(np.sqrt(np.mean((a[m] - b[m]) ** 2)))


def best_t0(run, meas, tau, k, B, cool_air, tau_cool):
    best = (1e9, 0)
    for t0 in np.arange(-20, 60, 2.0):
        e = rmse(simulate(run, tau, k, B, cool_air, t0, tau_cool), meas)
        if e < best[0]:
            best = (e, t0)
    return best


if __name__ == "__main__":
    from scipy.optimize import minimize
    runs = study1_runs()
    data = [(r, series(r, primary_channel(r))) for r in runs]

    def per_run(params, r, m):
        tau, k, B, cool_air, tc = params
        res = minimize(lambda z: rmse(simulate(r, tau, k, B, cool_air, z[0], tc), m), [15.0], method="Nelder-Mead",
                       options={"xatol": 0.2, "fatol": 0.01, "maxiter": 60})
        return res.fun, res.x[0]

    def total(p):
        if p[0] < 5 or p[4] < 5 or p[2] < 10 or not 0.5 < p[1] < 1.3:
            return 1e9
        return float(np.mean([per_run(p, r, m)[0] for r, m in data]))

    x0 = [60.0, 0.95, 200.0, 50.0, 40.0]
    res = minimize(total, x0, method="Nelder-Mead", options={"maxiter": 160, "xatol": 0.5, "fatol": 0.01})
    tau, k, B, ca, tc = res.x
    print("fit: tau %.1f s, air factor %.3f, blend %.0f mm, cooling air %.1f C, tau_cool %.1f s, mean RMSE %.2f C" % (tau, k, B, ca, tc, res.fun))
    import json
    rows = []
    for r, m in data:
        e, t0 = per_run(res.x, r, m)
        sim = simulate(r, tau, k, B, ca, t0, tc)
        pk_m, pk_s = float(np.nanmax(m)), float(sim.max())
        print(f"{r['id']:4} {r['paste'][:11]:11} {r['profile']:10} v={r['speed_mm_s']:.1f} RMSE {e:5.2f}  peak meas {pk_m:6.1f} sim {pk_s:6.1f}  t0 {t0:5.1f}")
        rows.append({"id": r["id"], "paste": r["paste"], "profile": r["profile"], "speed_mm_s": r["speed_mm_s"], "rmse": e,
                     "peak_meas": pk_m, "peak_sim": pk_s, "t0": t0, "t": r["t"], "meas": [None if np.isnan(v) else v for v in m],
                     "sim": sim.tolist()})
    json.dump({"params": {"tau": tau, "air_factor": k, "blend_mm": B, "cool_air": ca, "tau_cool": tc, "mean_rmse": res.fun},
               "runs": rows}, open("fit_result.json", "w"))
