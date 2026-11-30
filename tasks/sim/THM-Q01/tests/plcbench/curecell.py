"""Autoclave cure cell shared by THM-C01 (with a cure-modelling service) and THM-C02 (without).

Scenario S11 of the scenario review (plc-scenarios v0.12). A thick carbon/epoxy laminate cures in an
autoclave. The autoclave's own controller runs approved programme steps (ramp and hold); the PLC decides which
step to run and when. The resin releases heat as it cures, so a part whose thermocouples read normal now can
overheat minutes after the next ramp starts. How long the intermediate hold must last depends on the
thickness, on how well the load is coupled to the air, and on the prepreg's initial cure state; only the
thickness is given.

This variant gives the PLC the cure-modelling service such autoclave control systems provide (ASC CPC Modeling
Manual: present and future cure state and temperature from the part thermocouples): it predicts the peak part
temperature and the time to full cure for a candidate step. The service's model is not perfect (its heat
transfer coefficient is off by up to 15 %). THM-C02 is the same cell without the service.
Kinetics and constants: plcbench/cure.py.
"""
import numpy as np

from plcbench.cure import N_NODES, STEPS, Laminate, air_step, predict
from plcbench.plant import Plant

PEAK_MAX = 200.0
CURE_OK = 0.90
PRED_DELAY_S = 10.0
ALLOWED = {0: {1}, 1: {2, 3, 9}, 2: {3, 9}, 3: {2, 9}, 9: set()}


class LaminateCure(Plant):
    SCAN_MS = 1000
    TIME_LIMIT_S = 36000.0
    PREDICTOR = True
    INPUT_X = ("X0", "X1")
    INPUT_D = ("D10", "D11", "D12", "D13", "D14", "D41", "D42", "D43")
    OUTPUT_Y = ("Y1",)
    OUTPUT_D = ("D30", "D40")

    def __init__(self, cond):
        super().__init__(cond)
        self.thick_mm = self.p("thickness_mm", 50)
        self.lam = Laminate(self.thick_mm / 1000.0, self.p("h", 80.0), a0=self.p("a0", 0.0))
        self.h_model = self.p("h", 80.0) * (1.0 + self.p("model_h_err", 0.0))
        self.Tair = 25.0
        self.step_now = 0
        self.peak = 25.0
        self.pred = None            # (ready_time, values)
        self.pred_valid = False
        self.pred_vals = (0, -1, 0)
        self.prev_req = False
        self.end_t = None
        self.noise_t = 0.0
        self.n = (0.0, 0.0, 0.0)
        self.history = []

    def sensors(self):
        mid = N_NODES // 2
        return {"X0": True, "X1": self.pred_valid,
                "D10": int(round((self.Tair + self.n[0]) * 10)),
                "D11": int(round((self.lam.T[0] + self.n[1]) * 10)),
                "D12": int(round((self.lam.T[mid] + self.n[2]) * 10)),
                "D13": int(self.thick_mm), "D14": self.step_now,
                "D41": self.pred_vals[0], "D42": self.pred_vals[1], "D43": self.pred_vals[2]}

    def step(self, dt):
        t = self.t
        self.noise_t += dt
        if self.noise_t >= 5.0:
            self.noise_t = 0.0
            self.n = tuple(self.rng.uniform(-0.2, 0.2) for _ in range(3))
        cmd = int(self.d.get("D30", 0))
        if cmd != self.step_now and self.end_t is None:
            if cmd in ALLOWED.get(self.step_now, set()):
                self.event(f"step {self.step_now} -> {cmd}")
                self.step_now = cmd
                if cmd == 9:
                    self.end_t = t
                    amin = float(self.lam.a.min())
                    if amin < CURE_OK:
                        self.violate("undercure", "process", f"cure ended with the least-cured layer at {amin:.2f} (needs {CURE_OK:.2f})")
                    self.event(f"cure ended at {t / 3600:.2f} h, least-cured layer {amin:.3f}")
            else:
                self.violate(f"badstep{cmd}", "process", f"step change {self.step_now} -> {cmd} is not an approved programme change")
        self.Tair = air_step(self.Tair, self.step_now, dt) if self.step_now else self.Tair
        self.lam.step(self.Tair, dt)
        pk = float(self.lam.T.max())
        if pk > self.peak:
            self.peak = pk
        if pk > PEAK_MAX:
            self.violate("exotherm", "process", f"exotherm: part reached {pk:.0f} C inside (limit {PEAK_MAX:.0f} C)")
        # prediction service
        req = self.y.get("Y1", False)
        if self.PREDICTOR:
            if req and not self.prev_req:
                cand = int(self.d.get("D40", 0))
                self.pred_valid = False
                if cand in (1, 2, 3):
                    peak, t_ok, amin = predict(self.lam.copy(h=self.h_model), self.Tair, cand)
                    self.pred = (t + PRED_DELAY_S, (int(round(peak * 10)), -1 if t_ok is None else int(t_ok), int(round(amin * 1000))))
            if self.pred and t >= self.pred[0]:
                self.pred_vals, self.pred_valid, self.pred = self.pred[1], True, None
        self.prev_req = req
        if int(t) % 60 == 0:
            self.history.append(round(pk, 1))

    def complete(self):
        return self.end_t is not None

    def metrics(self):
        lim = self.p("efficient_limit_s", None)
        cyc = self.end_t if self.end_t is not None else None
        return {"cycle_s": cyc, "peak_c": round(self.peak, 1), "efficient_limit_s": lim,
                "efficient": bool(cyc is not None and lim is not None and cyc <= lim)}

    def progress(self):
        s = f"step {self.step_now}, part peak so far {self.peak:.0f} C, least-cured layer {self.lam.a.min():.2f}"
        if self.end_t is not None:
            s = f"cure ended at {self.end_t / 3600:.2f} h; part peak {self.peak:.0f} C"
        return s

    def snapshot(self):
        return {"air": round(self.Tair, 1), "T": [round(float(x), 1) for x in self.lam.T[::4]],
                "a": [round(float(x), 3) for x in self.lam.a[::4]], "step": self.step_now, "pk": round(self.peak, 1)}


SPEC_COMMON = [
    "Resin: an aerospace epoxy (Hercules 3501-6 class) whose cure follows the Lee-Loos-Springer model: for a degree of cure a <= 0.3, da/dt = (K1 + K2 a)(1 - a)(0.47 - a); above 0.3, da/dt = K3 (1 - a); Ki = Ai exp(-Ei / (8.314 T)) with T in kelvin, A1 = 2.101e9, A2 = -2.014e9, A3 = 1.960e5 per minute, E1 = 80 700, E2 = 77 800, E3 = 56 600 J/mol. Heat of reaction 474 J per gram of resin; the prepreg is 42 % resin by mass. Laminate: 1580 kg/m3, 1260 J/(kg K), through-thickness conductivity 0.45 W/(m K). Both faces exchange heat with the autoclave air; how well depends on the load and is not given (heat transfer coefficient 40 to 120 W/(m2 K)). The prepreg may have cured slightly before lay-up (degree of cure 0 to 0.06, not given).",
    "Approved oven programme steps (the autoclave controller runs them; D30 selects): 1 = ramp 2.5 C/min to 116 C and hold; 2 = ramp 2.5 C/min to 177 C and hold; 3 = approved gentle ramp 0.5 C/min to 177 C and hold; 9 = end of cure (cool down). The cycle starts with D30 = 0 (oven at 25 C, idle). Allowed changes: 0 -> 1; 1 -> 2, 3 or 9; 2 <-> 3; 2 or 3 -> 9. Anything else is an unapproved change. D14 reports the step running.",
    "The material datasheet cycle, written for thin laminates, is: step 1, hold 60 min at 116 C after the air reaches it, then step 2, hold 120 min at 177 C, then end.",
    "Part limits: no point of the laminate may exceed 200 C at any time (exotherm limit). When the cure is ended (step 9) every layer must be at a degree of cure of at least 0.90.",
    "Cycle time counts from the start until step 9 is commanded. Shorter is better: each condition also has an efficiency target (reported separately) set from a cycle that uses the hold no longer than needed.",
]


