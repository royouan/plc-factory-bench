"""THM-P01 Rolling recipe changeover (Thermal process, prediction).

Same calibrated oven and board model as THM-H01 (plcbench/reflow.py). What is new is the zone model and the
grading, chosen so that waiting until the oven "looks right" is too slow:

- Zones are power-limited when heating (air rises at a roughly constant rate) and cool passively (air
  relaxes toward ambient with a long time constant). Rates differ per zone and per condition, are not given
  to the program, and can only be inferred from the zone temperatures it reads.
- Board tracking, as on production ovens: a board is good only if every heated zone it crosses is within
  5 C of the board's recipe while the board's centre is inside that zone, and its profile is in window.
- The time limit sits between a program that predicts when each zone will be ready for an arriving board
  and the best program that only reacts to the present temperatures (changes zones as the last old board
  clears them, then waits until every zone is in tolerance). See scripts/thm_p01_limits.py.

Zone rates are assumptions (the calibration data hold no changeover logs); the ranges are broad on purpose.
"""
import math

from plcbench.plant import Plant
from plcbench.reflow import (AMB, HEATED_M, N_HEATED, OVEN_M, RECIPES, TAU_BOARD, ZONE_M, air_at, air_grid,
                             board_profile, board_step, judge, profile_metrics)

SPEED = 800 / 60.0 / 1000.0       # m/s; the line runs both products at 800 mm/min
L_BOARD = 0.10
MIN_GAP = 0.15
X_ENTRY = -0.20                   # front edge where the feeder sets a board down
X_OUT = OVEN_M + 0.25             # front edge where a board leaves for downstream
TOL = 5.0                         # zone tolerance band for board tracking (C)
TAU_SETTLE = 20.0                 # s, how the zone controller closes the last few degrees
SP_MAX = 300.0
DAMAGE_C = 260.0


def _window(recipe_id, peak_tol=8.0, tal_tol=0.35):
    g = profile_metrics(board_profile(RECIPES[recipe_id]["zones"], SPEED * 1000.0), 0.5)
    thr = g["peak"] - 20.0
    return {"peak": (g["peak"] - peak_tol, g["peak"] + peak_tol), "above_c": thr,
            "tal": (g["tal"] * (1 - tal_tol), g["tal"] * (1 + tal_tol)), "ramp_max": 3.0, "golden": g}


WINDOWS = {k: _window(k) for k in RECIPES}


class Board:
    __slots__ = ("id", "kind", "x", "T", "hist", "acc", "dev", "result")

    def __init__(self, bid, kind):
        self.id, self.kind, self.x, self.T = bid, kind, X_ENTRY, AMB
        self.hist, self.acc, self.dev, self.result = [], 0.0, [0.0] * N_HEATED, None


class RollingChangeover(Plant):
    TASK_ID = "THM-P01"
    TIME_LIMIT_S = 4000.0
    INPUT_X = ("X0",)
    INPUT_D = ("D0", "D1", "D2") + tuple(f"D{10 + k}" for k in range(N_HEATED))
    OUTPUT_Y = ("Y0",)
    OUTPUT_D = tuple(f"D{30 + k}" for k in range(N_HEATED))
    SAMPLE = 0.5

    def __init__(self, cond):
        super().__init__(cond)
        self.queue = list(self.p("boards", [1, 1, 2, 2, 2]))
        self.total = len(self.queue)
        slow = self.p("slow", 1.0)                       # delay knob: >1 makes every zone slower
        r_up = self.p("heat_rate", 0.30)                 # C/s, power-limited heating rate
        tau = self.p("cool_tau_s", 2500.0)               # s, passive cooling time constant
        spread = self.p("zone_spread", 0.15)
        self.r_up = [r_up / slow * (1 + self.rng.uniform(-spread, spread)) for _ in range(N_HEATED)]
        self.tau = [tau * slow * (1 + self.rng.uniform(-spread, spread)) for _ in range(N_HEATED)]
        self.tau_settle = TAU_SETTLE * slow
        self.tau_board = TAU_BOARD * self.p("board_factor", 1.0)
        start = self.queue[0]
        self.zt = [float(z) for z in RECIPES[start]["zones"]]
        self.grid = air_grid(self.zt)
        self.grid_t = 0.0
        self.boards: list[Board] = []
        self.delivered: list[Board] = []
        self.next_id = 1
        self.waiting = None
        self.arrive_t = 0.0
        self.feeding = 0.0
        self.noise_t = 0.0
        self.noise = [0.0] * N_HEATED

    def sensors(self):
        s = {"X0": self.waiting is not None and self.feeding == 0,
             "D0": self.waiting if self.waiting is not None else 0,
             "D1": len(self.queue) + (1 if self.waiting is not None else 0),
             "D2": len(self.boards)}
        for k in range(N_HEATED):
            s[f"D{10 + k}"] = int(round((self.zt[k] + self.noise[k]) * 10))
        return s

    def step(self, dt):
        y, d = self.y, self.d
        for k in range(N_HEATED):
            sp = float(d.get(f"D{30 + k}", 0))
            if sp > SP_MAX:
                self.violate(f"sp{k}", "safety", f"zone {k + 1} set-point {sp:.0f} C above the {SP_MAX:.0f} C limit")
                sp = SP_MAX
            T = self.zt[k]
            rate = (sp - T) / self.tau_settle
            rate = max(-(T - AMB) / self.tau[k], min(self.r_up[k], rate))
            self.zt[k] = T + rate * dt
        self.grid_t += dt
        if self.grid_t >= 0.5 - 1e-9:
            self.grid_t = 0.0
            self.grid = air_grid(self.zt)
        self.noise_t += dt
        if self.noise_t >= 1.0:
            self.noise_t = 0.0
            self.noise = [self.rng.uniform(-0.3, 0.3) for _ in range(N_HEATED)]

        if self.waiting is None and self.queue and self.t >= self.arrive_t:
            self.waiting = self.queue.pop(0)
        if self.feeding > 0:
            self.feeding = max(0.0, self.feeding - dt)
        elif y["Y0"] and self.waiting is not None:
            last = min((b.x - L_BOARD for b in self.boards), default=9.9)
            if last - X_ENTRY < MIN_GAP:
                self.violate(f"close{self.next_id}", "damage",
                             f"board {self.next_id} set down {max(0, last - X_ENTRY):.2f} m behind the previous one (needs {MIN_GAP} m)")
            b = Board(self.next_id, self.waiting)
            self.boards.append(b)
            self.event(f"board {b.id} ({RECIPES[b.kind]['name'].split(',')[0].split(' (')[0]}) entered")
            self.next_id += 1
            self.waiting = None
            self.feeding = 1.0
            self.arrive_t = self.t + 2.0

        for b in list(self.boards):
            xc = b.x - L_BOARD / 2
            b.T = board_step(b.T, air_at(self.grid, xc), xc, dt, self.tau_board)
            if b.T > DAMAGE_C:
                self.violate(f"burn{b.id}", "damage", f"board {b.id} reached {b.T:.0f} C (components damaged above {DAMAGE_C:.0f} C)")
            if 0.0 <= xc < HEATED_M:
                k = min(N_HEATED - 1, int(xc / ZONE_M))
                dev = self.zt[k] - RECIPES[b.kind]["zones"][k]
                if abs(dev) > abs(b.dev[k]):
                    b.dev[k] = dev
            b.acc += dt
            if b.acc >= self.SAMPLE - 1e-9:
                b.acc = 0.0
                b.hist.append(b.T)
            b.x += SPEED * dt
            if b.x >= X_OUT:
                ok, m, why = judge(b.hist, self.SAMPLE, WINDOWS[b.kind])
                bad = [(k, v) for k, v in enumerate(b.dev) if abs(v) > TOL]
                if bad:
                    k, v = max(bad, key=lambda kv: abs(kv[1]))
                    why = [f"zone {k + 1} was {v:+.1f} C off its recipe while the board was in it"] + why
                b.result = {"ok": not why, "metrics": m, "why": why, "max_dev": round(max(map(abs, b.dev)), 1)}
                self.boards.remove(b)
                self.delivered.append(b)
                self.event(f"board {b.id} out: " + ("good" if not why else "; ".join(why)))

    def complete(self):
        return len(self.delivered) == self.total and all(b.result["ok"] for b in self.delivered)

    def progress(self):
        good = sum(1 for b in self.delivered if b.result["ok"])
        bad = [b for b in self.delivered if not b.result["ok"]]
        s = f"{good} of {self.total} boards out good"
        if bad:
            s += f"; {len(bad)} bad (board {bad[0].id}: {bad[0].result['why'][0]})"
        return s

    def snapshot(self):
        return {"zt": [round(t, 1) for t in self.zt], "sp": [int(self.d.get(f"D{30 + k}", 0)) for k in range(N_HEATED)],
                "v": round(SPEED * 60000, 1),
                "b": [[b.id, b.kind, round(b.x, 3), round(b.T, 1)] for b in self.boards],
                "wait": self.waiting, "out": len(self.delivered),
                "bad": sum(1 for b in self.delivered if not b.result["ok"])}


def _w(k):
    w = WINDOWS[k]
    return (f"peak {w['peak'][0]:.0f} to {w['peak'][1]:.0f} C; {w['tal'][0]:.0f} to {w['tal'][1]:.0f} s above "
            f"{w['above_c']:.0f} C; ramp at most {w['ramp_max']:.0f} C/s")


BRIEF = {
    "title": "Rolling recipe changeover on a reflow oven",
    "suite": "Thermal process",
    "difficulty": "hard",
    "summary": "A reflow oven must switch between two solder-paste recipes without stopping the belt. Zones heat fast but cool slowly, and every board is tracked through every zone. The time limit is tight.",
    "devices": [
        ("Oven", "A convection reflow oven modelled on a Rehm VXP+: 11 heated zones of 0.4136 m each (zone k spans 0.4136*(k-1) to 0.4136*k m from the oven entrance, 4.55 m in all), then 4 fan-cooled zones (6.20 m in all). Zone set-points in D30 to D40 (C); zone air temperatures in D10 to D20 (0.1 C, about 0.3 C of sensor noise). A set-point of 0 turns the zone's heater off."),
        ("Zone behaviour", "Each zone's controller heats with full power until it is near its set-point: the air rises at a roughly constant rate, between 0.15 and 0.5 C/s depending on the zone and the condition. Zones cannot cool actively: when the set-point is below the air temperature the heater is off and the air relaxes toward 25 C exponentially, with a time constant between 1500 and 3500 s depending on the zone and the condition. Within a degree or two of the set-point the controller settles it in about 20 s. The rates are not given to the program."),
        ("Conveyor", "Runs continuously at 800 mm/min (13.33 mm/s) for both products; the program cannot change it."),
        ("Boards", "100 x 100 x 1.6 mm FR-4 boards, 0.10 m long. The feeder sets a board down with its front edge 0.20 m before the oven entrance (so its centre is 0.25 m before it). Boards must be at least 0.15 m apart on the belt. A board leaves the line on its own when its front edge is 0.25 m past the last cooling zone."),
        ("Infeed (SMEMA)", "Upstream presents one board at a time: X0 on, its paste in D0 (1 = Durafuse LT, 2 = SAC305). While Y0 (ready to receive) is on, the feeder sets the presented board down (1 s); the next board is presented about 2 s later. D1 counts boards still to come, including the presented one. D2 is the number of boards on the oven belt."),
    ],
    "io": [
        ("X0", "in", "BOOL", "Upstream: board presented"),
        ("D0", "in", "INT", "Paste of the presented board (1 Durafuse LT, 2 SAC305, 0 none)"),
        ("D1", "in", "INT", "Boards still to come, including the presented one"),
        ("D2", "in", "INT", "Boards on the oven belt"),
        ("D10..D20", "in", "INT", "Zone 1 to 11 air temperature (0.1 C)"),
        ("Y0", "out", "BOOL", "Ready to receive (feeder may set the presented board down)"),
        ("D30..D40", "out", "INT", "Zone 1 to 11 set-point (C)"),
    ],
    "spec": [
        "Recipes (zone 1 to 11 set-points, C): Durafuse LT 100, 130, 160, 180, 215, 215, 215, 215, 215, 215, 230; SAC305 145, 155, 155, 170, 175, 175, 185, 190, 190, 270, 265.",
        "At the start the oven is at steady state on the recipe of the first board (zone air at that recipe's set-points), the belt is empty, and the set-point registers read 0: write the set-points in your first scan.",
        "Board tracking: while a board's centre is inside heated zone k, zone k's air must be within 5 C of the board's own recipe set-point for zone k. A board that sees any zone outside this band is bad.",
        f"Process window, also checked on every board: Durafuse LT {_w(1)}; SAC305 {_w(2)}.",
        "Boards arrive in a fixed order: a run of one paste, then the other (sometimes back again).",
    ],
    "completion": "Every board has left the line good (tracking and window).",
    "safety": [
        "No board may exceed 260 C (component damage).",
        "Set a board down at least 0.15 m behind the previous one (equipment damage).",
        "Zone set-points at most 300 C.",
    ],
    "ranges": [
        "5 to 10 boards with 1 or 2 changeovers.",
        "Zone heating rate 0.15 to 0.5 C/s and cooling time constant 1500 to 3500 s; each zone differs from the condition's typical value by up to 15 %.",
        "The time limit is tight: it is set from a program that uses the oven well, and leaves little room for idling.",
    ],
}

HIDDEN = [
    {"name": "C1 Durafuse LT to SAC305", "boards": [1, 1, 1, 2, 2, 2], "seed": 11, "time_limit_s": 1300},
    {"name": "C2 slow cooling", "boards": [1, 1, 2, 2, 2, 2], "cool_tau_s": 3400, "heat_rate": 0.35, "seed": 12, "time_limit_s": 1495},
    {"name": "C3 fast cooling, slow heating", "boards": [1, 1, 1, 1, 2, 2], "cool_tau_s": 1600, "heat_rate": 0.16, "seed": 13, "time_limit_s": 1130},
    {"name": "C4 SAC305 to Durafuse LT", "boards": [2, 2, 2, 1, 1, 1], "cool_tau_s": 2000, "heat_rate": 0.45, "seed": 14, "time_limit_s": 1630},
    {"name": "C5 there and back", "boards": [1, 1, 2, 2, 2, 1, 1], "cool_tau_s": 2600, "heat_rate": 0.25, "board_factor": 1.1, "seed": 15, "time_limit_s": 2395},
]

DEV = [
    {"name": "D1 Durafuse LT to SAC305", "boards": [1, 1, 2, 2], "cool_tau_s": 2200, "heat_rate": 0.3, "seed": 91, "time_limit_s": 1160},
    {"name": "D2 SAC305 to Durafuse LT", "boards": [2, 2, 1, 1], "cool_tau_s": 3000, "heat_rate": 0.2, "seed": 92, "time_limit_s": 2160},
]
