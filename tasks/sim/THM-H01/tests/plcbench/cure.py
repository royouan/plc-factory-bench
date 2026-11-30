"""Thick-laminate cure model: 1-D through-thickness heat conduction with cure kinetics and reaction heat.

Kinetics: Lee, Loos & Springer (1982), Hercules 3501-6 epoxy, as tabulated in NASA CR (NTRS 19870017604),
Table 4.1:
    alpha <= 0.3 : da/dt = (K1 + K2 a)(1 - a)(B - a)
    alpha  > 0.3 : da/dt = K3 (1 - a)
    Ki = Ai exp(-dEi / R T);  A1 = 2.101e9, A2 = -2.014e9, A3 = 1.960e5 1/min;
    dE1 = 80.7, dE2 = 77.8, dE3 = 56.6 kJ/mol; B = 0.47; heat of reaction 113.4 cal/g (474 J/g) of resin.
Laminate properties (density, specific heat, through-thickness conductivity, resin mass fraction) are typical
values for carbon/epoxy prepreg, not fitted to a specific part. Heat transfer coefficient from the autoclave
air to the part depends on load and position and varies by condition.
"""
from __future__ import annotations

import numpy as np

R = 8.314
A1, A2, A3 = 2.101e9 / 60.0, -2.014e9 / 60.0, 1.960e5 / 60.0      # 1/s
E1, E2, E3 = 8.07e4, 7.78e4, 5.66e4
B = 0.47
HR = 474e3                       # J/kg resin
WR = 0.42                        # resin mass fraction
RHO, CP, K = 1580.0, 1260.0, 0.45
N_NODES = 21

# approved oven programme steps (the oven's own controller runs them)
STEPS = {
    1: (116.0, 2.5),             # ramp 2.5 C/min to 116 C, hold
    2: (177.0, 2.5),             # ramp 2.5 C/min to 177 C, hold
    3: (177.0, 0.5),             # approved gentle ramp 0.5 C/min to 177 C, hold
    9: (25.0, 3.0),              # end of cure, cool at 3 C/min
}


def rate(a, T):
    TK = T + 273.15
    k1 = A1 * np.exp(-E1 / (R * TK))
    k2 = A2 * np.exp(-E2 / (R * TK))
    k3 = A3 * np.exp(-E3 / (R * TK))
    lo = (k1 + k2 * a) * (1.0 - a) * (B - a)
    hi = k3 * (1.0 - a)
    return np.where(a <= 0.3, np.maximum(lo, 0.0), hi)


class Laminate:
    def __init__(self, thickness_m, h, a0=0.0, T0=25.0):
        self.L, self.h = thickness_m, h
        self.dx = thickness_m / (N_NODES - 1)
        self.T = np.full(N_NODES, T0, dtype=float)
        self.a = np.full(N_NODES, a0, dtype=float)
        self.dmax = 0.3 * self.dx ** 2 * RHO * CP / K

    def copy(self, h=None):
        c = Laminate.__new__(Laminate)
        c.L, c.h, c.dx, c.dmax = self.L, self.h if h is None else h, self.dx, self.dmax
        c.T, c.a = self.T.copy(), self.a.copy()
        return c

    def step(self, Tair, dt):
        n = max(1, int(np.ceil(dt / self.dmax)))
        h = dt / n
        for _ in range(n):
            T, a, dx = self.T, self.a, self.dx
            r = rate(a, T)
            lap = np.empty_like(T)
            lap[1:-1] = (T[2:] - 2 * T[1:-1] + T[:-2]) / dx ** 2
            lap[0] = 2 * (T[1] - T[0]) / dx ** 2 + 2 * self.h * (Tair - T[0]) / (K * dx)
            lap[-1] = 2 * (T[-2] - T[-1]) / dx ** 2 + 2 * self.h * (Tair - T[-1]) / (K * dx)
            self.T = T + h * (K * lap + RHO * WR * HR * r) / (RHO * CP)
            self.a = np.minimum(1.0, a + h * r)


def air_step(Tair, step, dt):
    if step not in STEPS:
        return Tair
    target, ramp = STEPS[step]
    d = ramp * dt / 60.0
    return min(target, Tair + d) if Tair < target else max(target, Tair - d)


def predict(lam: Laminate, Tair, step, horizon_s=6 * 3600, dt=10.0, cure_ok=0.90):
    """Run the oven step `step` from the present state: peak part temperature, time until every layer
    reaches `cure_ok` (None if not within the horizon), and the present minimum degree of cure."""
    p = lam.copy()
    peak, t, t_ok = float(p.T.max()), 0.0, None
    while t < horizon_s:
        Tair = air_step(Tair, step, dt)
        p.step(Tair, dt)
        t += dt
        peak = max(peak, float(p.T.max()))
        if t_ok is None and p.a.min() >= cure_ok:
            t_ok = t
        if t_ok is not None and t >= t_ok + 1200 and p.T.max() <= Tair + 1.0:
            break
    return peak, t_ok, float(lam.a.min())
