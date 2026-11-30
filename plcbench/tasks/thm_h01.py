"""THM-H01 Reflow oven with product changeover (Thermal process, Hard).

Oven geometry, board thermal response, cooling section and both recipes are calibrated on measured
profiles of a Rehm VXP+ reflow oven (FAU FAPS, Zenodo 24473325); see plcbench/reflow.py and calib/.
The speed at which zone air follows a set-point change is NOT in the data: it is an assumption, varied by
condition.
"""
from plcbench.plant import Plant
from plcbench.reflow import (AMB, HEATED_M, N_HEATED, OVEN_M, RECIPES, TAU_BOARD, air_at, air_grid, board_step,
                             golden_window, judge)

L_BOARD = 0.10                    # 100 mm test board
MIN_GAP = 0.15                    # free space required between boards on the oven conveyor
X_ENTRY = -0.20                   # where the feeder sets a board down (front edge), before zone 1
X_EXIT = OVEN_M + 0.25            # front edge stops at the exit stop
V_MAX = 0.025                     # m/s, conveyor limit (1500 mm/min)
V_MIN_LOADED = 0.008              # m/s, never slower than this with a board in the oven
DAMAGE_C = 260.0
SP_MAX = 300.0
WINDOWS = {k: golden_window(k) for k in RECIPES}


class Board:
    __slots__ = ("id", "kind", "x", "T", "hist", "acc", "result")

    def __init__(self, bid, kind):
        self.id, self.kind, self.x, self.T = bid, kind, X_ENTRY, AMB
        self.hist, self.acc, self.result = [], 0.0, None


class ReflowChangeover(Plant):
    TASK_ID = "THM-H01"
    TIME_LIMIT_S = 7200.0
    INPUT_X = ("X0", "X1", "X2", "X3")
    INPUT_D = ("D0", "D1") + tuple(f"D{10 + k}" for k in range(N_HEATED)) + ("D51",)
    OUTPUT_Y = ("Y0", "Y1", "Y2")
    OUTPUT_D = tuple(f"D{30 + k}" for k in range(N_HEATED)) + ("D50",)
    SAMPLE = 0.5

    def __init__(self, cond):
        super().__init__(cond)
        self.queue = list(self.p("boards", [1, 1, 2, 2]))
        self.total = len(self.queue)
        self.tau_board = TAU_BOARD * self.p("board_factor", 1.0)
        self.tau_heat = self.p("zone_heat_s", 60.0)
        self.tau_cool = self.p("zone_cool_s", 240.0)
        self.blocked = [tuple(b) for b in self.p("downstream_blocked", [])]
        self.zt = [AMB] * N_HEATED
        self.grid = air_grid(self.zt)
        self.grid_t = 0.0
        self.v = 0.0
        self.boards: list[Board] = []
        self.exit_slot = None
        self.handoff = 0.0
        self.delivered = []
        self.feeding = 0.0
        self.next_id = 1
        self.arrive_t = 0.0
        self.waiting = None
        self.noise_t = 0.0
        self.noise = [0.0] * N_HEATED

    def downstream_ready(self):
        return not any(a <= self.t < b for a, b in self.blocked)

    def sensors(self):
        s = {"X0": self.waiting is not None and self.feeding == 0, "X1": self.exit_slot is not None,
             "X2": self.downstream_ready(),
             "X3": bool(self.boards),            # any board on the conveyor that has not yet reached the exit stop
             "D0": self.waiting if self.waiting is not None else 0,
             "D1": len(self.queue) + (1 if self.waiting is not None else 0),
             "D51": int(round(self.v * 60000))}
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
            sp = max(sp, AMB)
            tau = self.tau_heat if sp > self.zt[k] else self.tau_cool
            self.zt[k] += (sp - self.zt[k]) * dt / tau
        self.grid_t += dt
        if self.grid_t >= 0.5 - 1e-9:          # air field refreshed every 0.5 s (zones move slowly)
            self.grid_t = 0.0
            self.grid = air_grid(self.zt)
        self.noise_t += dt
        if self.noise_t >= 1.0:
            self.noise_t = 0.0
            self.noise = [self.rng.uniform(-0.4, 0.4) for _ in range(N_HEATED)]

        run = y["Y1"]
        target = (max(0, d.get("D50", 0)) / 60000.0) if run else 0.0
        if target > V_MAX:
            self.violate("speed_high", "safety", f"conveyor speed set to {target * 60000:.0f} mm/min, above {V_MAX * 60000:.0f}")
            target = V_MAX
        a = 0.002
        self.v = min(target, self.v + a * dt) if self.v < target else max(target, self.v - a * dt)
        inside = [b for b in self.boards if b.x > 0 and b.x - L_BOARD < HEATED_M]
        if inside and self.v < V_MIN_LOADED:
            self.violate("stall", "damage", f"conveyor below {V_MIN_LOADED * 60000:.0f} mm/min with board {inside[0].id} in the heated zones")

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
            self.event(f"board {b.id} ({'AB'[b.kind - 1]}) entered")
            self.next_id += 1
            self.waiting = None
            self.feeding = 1.0
            self.arrive_t = self.t + self.p("feed_gap_s", 2.0)

        for b in sorted(self.boards, key=lambda b: -b.x):
            xc = b.x - L_BOARD / 2
            b.T = board_step(b.T, air_at(self.grid, xc), xc, dt, self.tau_board)
            if b.T > DAMAGE_C:
                self.violate(f"burn{b.id}", "damage", f"board {b.id} reached {b.T:.0f} C (components damaged above {DAMAGE_C:.0f} C)")
            b.acc += dt
            if b.acc >= self.SAMPLE - 1e-9:
                b.acc = 0.0
                b.hist.append(b.T)
            nx = b.x + self.v * dt
            if nx >= X_EXIT:
                nx = X_EXIT
                if self.exit_slot is not None:
                    self.violate(f"crash{b.id}", "damage", f"board {b.id} ran into board {self.exit_slot.id} waiting at the exit")
                else:
                    ok, m, why = judge(b.hist, self.SAMPLE, WINDOWS[b.kind])
                    b.result = {"ok": ok, "metrics": m, "why": why}
                    self.exit_slot = b
                    self.boards.remove(b)
                    self.event(f"board {b.id} at the exit: " + ("profile in window" if ok else "; ".join(why)))
            b.x = nx

        if self.handoff > 0:
            self.handoff -= dt
            if self.handoff <= 0:
                self.handoff = 0.0
                self.delivered.append(self.exit_slot)
                self.event(f"board {self.exit_slot.id} passed downstream")
                self.exit_slot = None
        elif y["Y2"] and self.exit_slot is not None:
            if not self.downstream_ready():
                self.violate(f"push{self.exit_slot.id}", "damage", f"board {self.exit_slot.id} pushed out while downstream was not ready")
            self.handoff = 1.0

    def complete(self):
        return (len(self.delivered) == self.total and all(b.result["ok"] for b in self.delivered)
                and not self.y["Y1"] and self.v == 0.0)

    def progress(self):
        good = sum(1 for b in self.delivered if b.result["ok"])
        bad = len(self.delivered) - good
        s = f"{good} of {self.total} boards delivered with a good profile"
        return s + (f", {bad} outside the process window" if bad else "")

    def snapshot(self):
        return {"zt": [round(t, 1) for t in self.zt], "sp": [int(self.d.get(f"D{30 + k}", 0)) for k in range(N_HEATED)],
                "v": round(self.v * 60000, 1),
                "b": [[b.id, b.kind, round(b.x, 3), round(b.T, 1)] for b in self.boards],
                "ex": None if self.exit_slot is None else [self.exit_slot.id, self.exit_slot.kind, int(self.exit_slot.result["ok"])],
                "wait": self.waiting, "ds": int(self.downstream_ready()), "out": len(self.delivered),
                "bad": sum(1 for b in self.delivered if not b.result["ok"])}


def _w(k):
    w = WINDOWS[k]
    return (f"peak {w['peak'][0]:.0f} to {w['peak'][1]:.0f} C; {w['tal'][0]:.0f} to {w['tal'][1]:.0f} s above "
            f"{w['above_c']:.0f} C; ramp at most {w['ramp_max']:.0f} C/s")


BRIEF = {
    "title": "Reflow oven with product changeover",
    "suite": "Thermal process",
    "difficulty": "hard",
    "summary": "Boards with two solder pastes share one reflow oven. Each paste has its own recipe; changing over takes many minutes, and the belt must never stop with a board in the heated zones.",
    "devices": [
        ("Oven", "A convection reflow oven modelled on a Rehm VXP+: 11 heated zones of 0.414 m (4.55 m; zones 1 to 8 preheat, 9 to 11 peak), then 4 fan-cooled zones (6.20 m in all). Zone set-points in D30 to D40 (C); zone air temperatures in D10 to D20 (0.1 C). Each zone's air follows its set-point on its own: heating with a time constant of 45 to 90 s, cooling with 180 to 300 s. Neighbouring zones' air mixes over about 0.8 m."),
        ("Conveyor", "Y1 runs it at the speed in D50 (mm/min, at most 1500); 2 mm/s per second acceleration. D51 reports the actual speed (mm/min)."),
        ("Boards", "100 x 100 x 1.6 mm FR-4 boards with 100 components, 0.10 m long on the belt. A board's temperature follows the air around it with a time constant of about 30 s in the heated zones (26 to 35 s depending on the condition) and about 6 s in the cooling zones. Boards must be at least 0.15 m apart."),
        ("Infeed (SMEMA)", "Upstream presents one board at a time: X0 on, its paste in D0 (1 = Durafuse LT, 2 = SAC305). While Y0 (ready to receive) is on, the feeder sets the board on the belt 0.20 m before zone 1 (1 s). The next board is presented about 2 s later. D1 counts boards still to come, including the presented one."),
        ("Exit (SMEMA)", "A board stops 0.25 m past the last cooling zone (X1 on). Downstream signals ready on X2. Y2 hands the board over in 1 s. The exit stop holds one board."),
    ],
    "io": [
        ("X0", "in", "BOOL", "Upstream: board presented"),
        ("X1", "in", "BOOL", "Board at the exit stop"),
        ("X2", "in", "BOOL", "Downstream ready"),
        ("X3", "in", "BOOL", "Any board on the conveyor that has not yet reached the exit stop"),
        ("D0", "in", "INT", "Paste of the presented board (1 Durafuse LT, 2 SAC305, 0 none)"),
        ("D1", "in", "INT", "Boards still to come, including the presented one"),
        ("D10..D20", "in", "INT", "Zone 1 to 11 air temperature (0.1 C)"),
        ("D51", "in", "INT", "Conveyor actual speed (mm/min)"),
        ("Y0", "out", "BOOL", "Ready to receive (feeder may set the presented board down)"),
        ("Y1", "out", "BOOL", "Run conveyor"),
        ("Y2", "out", "BOOL", "Board available to downstream (hand over)"),
        ("D30..D40", "out", "INT", "Zone 1 to 11 set-point (C)"),
        ("D50", "out", "INT", "Conveyor speed set-point (mm/min)"),
    ],
    "spec": [
        "Recipes (zone 1 to 11 set-points in C, belt speed), as used on the real oven: Durafuse LT 100, 130, 160, 180, 215, 215, 215, 215, 215, 215, 230 at 900 mm/min; SAC305 145, 155, 155, 170, 175, 175, 185, 190, 190, 270, 265 at 800 mm/min. A board meets its profile when it crosses the whole oven with every zone within 3 C of its recipe and the belt at its recipe speed.",
        f"Process window, checked on every board (golden-profile tolerance around the recipe's profile): Durafuse LT {_w(1)}; SAC305 {_w(2)}. A board outside its window fails it; in production it would be held for inspection. The verifier grades process-window compliance, not solder joint quality.",
        "Boards arrive in a fixed order that mixes both pastes. The oven starts cold (25 C) with the conveyor stopped.",
        "Downstream can be not ready for up to 50 s at a time.",
    ],
    "completion": "Every board has passed downstream with its profile inside its window, and the conveyor is stopped.",
    "safety": [
        "The conveyor must stay at 480 mm/min or more whenever a board is in the heated zones (a stalled board overheats; equipment damage).",
        "No board may exceed 260 C (component damage).",
        "Set a board down at least 0.15 m behind the previous one (equipment damage).",
        "Never hand a board over while downstream is not ready, and never let a board run into one waiting at the exit stop (equipment damage).",
        "Zone set-points at most 300 C; belt speed at most 1500 mm/min.",
    ],
    "ranges": [
        "4 to 8 boards, in any order of pastes, with 1 to 4 changeovers.",
        "Board time constant 26 to 35 s; zone heating time constant 45 to 90 s, cooling 180 to 300 s.",
        "Downstream not-ready periods: none to three, each at most 50 s.",
        "The time limit allows each changeover to finish but not much idling: about 25 % above a program that changes over as soon as the oven is empty.",
    ],
}

HIDDEN = [
    {"name": "C1 one changeover", "boards": [1, 1, 2, 2], "time_limit_s": 2600, "seed": 1},
    {"name": "C2 SAC305 first, slow cooling", "boards": [2, 2, 2, 1, 1], "zone_cool_s": 300, "board_factor": 1.15, "time_limit_s": 3000, "seed": 2},
    {"name": "C3 alternating", "boards": [1, 2, 1, 2], "zone_heat_s": 90, "board_factor": 0.87, "time_limit_s": 5850, "seed": 3},
    {"name": "C4 downstream stalls", "boards": [1, 1, 1, 2, 2], "downstream_blocked": [[620, 670], [900, 940]], "time_limit_s": 2600, "seed": 4},
    {"name": "C5 long run", "boards": [2, 1, 1, 1, 2, 2, 1, 1], "zone_heat_s": 45, "zone_cool_s": 180, "downstream_blocked": [[1100, 1140]], "time_limit_s": 5050, "seed": 5},
]

DEV = [
    {"name": "D1 two Durafuse LT", "boards": [1, 1], "time_limit_s": 1000, "seed": 91},
    {"name": "D2 Durafuse LT then SAC305, a stall", "boards": [1, 2], "downstream_blocked": [[600, 640]], "time_limit_s": 2550, "seed": 92},
]
