"""THM-H01 Reflow oven with product changeover (Thermal process, Hard)."""
from plcbench.plant import Plant

ZL = 0.40                  # zone length (m)
NZ = 6                     # zones 1-5 heated, zone 6 cooling
OVEN = ZL * NZ             # 2.40 m
BLEND = 0.08               # air temperature blends across zone boundaries over this width
L_BOARD = 0.20
MIN_GAP = 0.15             # minimum free space between boards on the oven conveyor
X_ENTRY = -0.10            # where the feeder sets a board down
X_EXIT = OVEN + 0.25       # front edge stops here at the exit stop (exit slot)
AMB = 25.0

RECIPES = {   # zone setpoints 1..6 (deg C), conveyor speed (mm/s)
    1: ([100, 140, 180, 215, 245, 100], 6.0),
    2: ([120, 160, 200, 230, 255, 60], 7.0),
}
# SAC305-style profile window
PROFILE = {"ramp_max": 3.0, "soak": (60, 120), "tal": (45, 90), "peak": (235, 250), "cool_max": 6.0, "damage": 260}


def air_temp(zt, x):
    """Air temperature at position x for zone temperatures zt (list of 6)."""
    def z(k):
        return AMB if k < 0 or k >= NZ else zt[k]
    if x < -BLEND / 2 or x > OVEN + BLEND / 2:
        return AMB
    k = int(x // ZL) if x >= 0 else -1
    frac = x - k * ZL
    if frac < BLEND / 2:
        return z(k - 1) + (z(k) - z(k - 1)) * (frac + BLEND / 2) / BLEND
    if frac > ZL - BLEND / 2:
        return z(k) + (z(k + 1) - z(k)) * (frac - (ZL - BLEND / 2)) / BLEND
    return z(k)


def judge_profile(hist, dt):
    """hist: board temperature every dt seconds. Returns (ok, metrics, reasons)."""
    if not hist:
        return False, {}, ["no data"]
    peak = max(hist)
    ip = hist.index(peak)
    n = max(1, int(round(2.0 / dt)))
    ramp = max(((hist[i + n] - hist[i]) / (n * dt) for i in range(0, max(0, ip - n))), default=0.0)
    cool = max(((hist[i] - hist[i + n]) / (n * dt) for i in range(ip, len(hist) - n)), default=0.0)
    soak = sum(1 for T in hist[:ip + 1] if 150 <= T <= 200) * dt
    tal = sum(1 for T in hist if T > 217) * dt
    m = {"peak": round(peak, 1), "ramp": round(ramp, 2), "soak": round(soak), "tal": round(tal), "cool": round(cool, 2)}
    P = PROFILE
    r = []
    if not P["peak"][0] <= peak <= P["peak"][1]:
        r.append(f"peak {peak:.1f} C outside {P['peak'][0]}-{P['peak'][1]}")
    if ramp > P["ramp_max"]:
        r.append(f"ramp {ramp:.2f} C/s above {P['ramp_max']}")
    if not P["soak"][0] <= soak <= P["soak"][1]:
        r.append(f"soak {soak:.0f} s outside {P['soak'][0]}-{P['soak'][1]}")
    if not P["tal"][0] <= tal <= P["tal"][1]:
        r.append(f"time above liquidus {tal:.0f} s outside {P['tal'][0]}-{P['tal'][1]}")
    if cool > P["cool_max"]:
        r.append(f"cooling {cool:.2f} C/s above {P['cool_max']}")
    return not r, m, r


class Board:
    __slots__ = ("id", "kind", "x", "T", "hist", "acc", "result")

    def __init__(self, bid, kind):
        self.id, self.kind, self.x, self.T = bid, kind, X_ENTRY, AMB
        self.hist, self.acc, self.result = [], 0.0, None


class ReflowChangeover(Plant):
    TASK_ID = "THM-H01"
    TIME_LIMIT_S = 4000.0
    INPUT_X = ("X0", "X1", "X2", "X3")
    INPUT_D = ("D0", "D1") + tuple(f"D{10 + k}" for k in range(NZ)) + ("D21",)
    OUTPUT_Y = ("Y0", "Y1", "Y2")
    OUTPUT_D = tuple(f"D{30 + k}" for k in range(NZ)) + ("D20",)
    SAMPLE = 0.5              # board temperature history resolution (s)

    def __init__(self, cond):
        super().__init__(cond)
        self.queue = list(self.p("boards", [1, 1, 2, 2]))
        self.total = len(self.queue)
        self.tau = {1: self.p("tau_thin", 25.0), 2: self.p("tau_thick", 45.0)}
        self.tau_heat = self.p("zone_heat_s", 30.0)
        self.tau_cool = self.p("zone_cool_s", 90.0)
        self.blocked = [tuple(b) for b in self.p("downstream_blocked", [])]
        self.zt = [AMB] * NZ
        self.v = 0.0                  # conveyor speed (m/s)
        self.boards: list[Board] = []
        self.exit_slot = None
        self.handoff = 0.0
        self.delivered = []
        self.feeding = 0.0
        self.next_id = 1
        self.arrive_t = 0.0
        self.waiting = None           # board presented by upstream
        self.noise_t = 0.0
        self.noise = [0.0] * NZ

    def downstream_ready(self):
        return not any(a <= self.t < b for a, b in self.blocked)

    def sensors(self):
        s = {"X0": self.waiting is not None and self.feeding == 0, "X1": self.exit_slot is not None,
             "X2": self.downstream_ready(), "X3": any(b.x > X_ENTRY - 1e-9 and b.x - L_BOARD < OVEN for b in self.boards),
             "D0": self.waiting if self.waiting is not None else 0,
             "D1": len(self.queue) + (1 if self.waiting is not None else 0),
             "D21": int(round(self.v * 10000))}
        for k in range(NZ):
            s[f"D{10 + k}"] = int(round((self.zt[k] + self.noise[k]) * 10))
        return s

    def step(self, dt):
        y, d = self.y, self.d
        # zones
        for k in range(NZ):
            sp = float(d.get(f"D{30 + k}", 0))
            if sp > 290:
                self.violate(f"sp{k}", "safety", f"zone {k + 1} setpoint {sp:.0f} C above the 290 C limit")
                sp = 290.0
            sp = max(sp, AMB)
            tau = self.tau_heat if sp > self.zt[k] else self.tau_cool
            self.zt[k] += (sp - self.zt[k]) * dt / tau
        self.noise_t += dt
        if self.noise_t >= 1.0:
            self.noise_t = 0.0
            self.noise = [self.rng.uniform(-0.4, 0.4) for _ in range(NZ)]

        # conveyor
        run = y["Y1"]
        target = (max(0, d.get("D20", 0)) / 10000.0) if run else 0.0
        if target > 0.012:
            self.violate("speed_high", "safety", f"conveyor speed set to {target * 1000:.1f} mm/s, above 12 mm/s")
            target = 0.012
        a = 0.002   # m/s^2
        self.v = min(target, self.v + a * dt) if self.v < target else max(target, self.v - a * dt)
        inside = [b for b in self.boards if b.x > 0 and b.x - L_BOARD < OVEN]
        if inside and self.v < 0.004:
            self.violate("stall", "damage", f"conveyor below 4 mm/s with board {inside[0].id} in the oven")

        # upstream presents boards
        if self.waiting is None and self.queue and self.t >= self.arrive_t:
            self.waiting = self.queue.pop(0)
        if self.feeding > 0:
            self.feeding -= dt
            if self.feeding <= 0:
                self.feeding = 0.0
        elif y["Y0"] and self.waiting is not None:
            last = min((b.x - L_BOARD for b in self.boards), default=9.9)
            if last - X_ENTRY < MIN_GAP:
                self.violate(f"close{self.next_id}", "damage", f"board {self.next_id} set down {max(0, last - X_ENTRY):.2f} m behind the previous one (needs {MIN_GAP} m)")
            b = Board(self.next_id, self.waiting)
            self.boards.append(b)
            self.event(f"board {b.id} (type {'AB'[b.kind - 1]}) entered")
            self.next_id += 1
            self.waiting = None
            self.feeding = 1.0
            self.arrive_t = self.t + self.p("feed_gap_s", 2.0)

        # boards move and heat
        for b in sorted(self.boards, key=lambda b: -b.x):
            Ta = air_temp(self.zt, b.x - L_BOARD / 2)
            b.T += (Ta - b.T) * dt / self.tau[b.kind]
            if b.T > PROFILE["damage"]:
                self.violate(f"burn{b.id}", "damage", f"board {b.id} reached {b.T:.0f} C (components damaged above {PROFILE['damage']} C)")
            b.acc += dt
            if b.acc >= self.SAMPLE - 1e-9:
                b.acc = 0.0
                b.hist.append(b.T)
            nx = b.x + self.v * dt
            if nx >= X_EXIT:
                if self.exit_slot is not None:
                    self.violate(f"crash{b.id}", "damage", f"board {b.id} ran into board {self.exit_slot.id} waiting at the exit")
                    nx = X_EXIT
                else:
                    nx = X_EXIT
                    ok, m, why = judge_profile(b.hist, self.SAMPLE)
                    b.result = {"ok": ok, "metrics": m, "why": why}
                    self.exit_slot = b
                    self.boards.remove(b)
                    self.event(f"board {b.id} at the exit: " + ("profile in window" if ok else "; ".join(why)))
            b.x = nx

        # handoff to downstream (SMEMA): board available while downstream ready -> 1 s transfer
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
        return {"zt": [round(t, 1) for t in self.zt], "sp": [int(self.d.get(f"D{30 + k}", 0)) for k in range(NZ)],
                "v": round(self.v * 1000, 2),
                "b": [[b.id, b.kind, round(b.x, 3), round(b.T, 1)] for b in self.boards],
                "ex": None if self.exit_slot is None else [self.exit_slot.id, self.exit_slot.kind, int(self.exit_slot.result["ok"])],
                "wait": self.waiting, "ds": int(self.downstream_ready()), "out": len(self.delivered),
                "bad": sum(1 for b in self.delivered if not b.result["ok"])}


BRIEF = {
    "title": "Reflow oven with product changeover",
    "suite": "Thermal process",
    "difficulty": "hard",
    "summary": "Thin and thick boards share one reflow oven. Each needs its own zone temperatures and belt speed; changing over takes minutes, and the belt must never stop with a board inside.",
    "devices": [
        ("Oven", "Six zones of 0.40 m each (2.40 m): zones 1 to 5 heat, zone 6 cools. Each zone's air follows its setpoint (D30 to D35, deg C) on its own: it heats with a time constant of 25 to 35 s and cools with 75 to 110 s. Zone thermocouples report in D10 to D15 (0.1 deg C)."),
        ("Conveyor", "Y1 runs it at the speed in D20 (0.1 mm/s, so 60 = 6.0 mm/s, at most 12 mm/s); it accelerates at 2 mm/s per second. D21 reports the actual speed in 0.1 mm/s."),
        ("Infeed (SMEMA)", "Upstream presents one board at a time: X0 on, its type in D0 (1 = thin, 2 = thick). While Y0 (ready to receive) is on, the feeder sets the board on the oven conveyor 0.10 m before zone 1 (1 s). The next board is presented about 2 s later. D1 counts boards still to come, including the one presented."),
        ("Boards", "0.20 m long. A board's temperature follows the air around it with a time constant that depends on its type: thin 22 to 28 s, thick 40 to 50 s. Boards must be at least 0.15 m apart on the conveyor."),
        ("Exit (SMEMA)", "A board stops at the exit stop, 0.25 m past the end of zone 6 (X1 on). Downstream signals ready on X2. Y2 (board available) hands the board over in 1 s. The exit stop holds one board."),
    ],
    "io": [
        ("X0", "in", "BOOL", "Upstream: board presented"),
        ("X1", "in", "BOOL", "Board at the exit stop"),
        ("X2", "in", "BOOL", "Downstream ready"),
        ("X3", "in", "BOOL", "Any board on the oven conveyor"),
        ("D0", "in", "INT", "Type of the presented board (1 thin, 2 thick, 0 none)"),
        ("D1", "in", "INT", "Boards still to come, including the presented one"),
        ("D10..D15", "in", "INT", "Zone 1 to 6 air temperature (0.1 deg C)"),
        ("D21", "in", "INT", "Conveyor actual speed (0.1 mm/s)"),
        ("Y0", "out", "BOOL", "Ready to receive (feeder may set the presented board down)"),
        ("Y1", "out", "BOOL", "Run conveyor"),
        ("Y2", "out", "BOOL", "Board available to downstream (hand over)"),
        ("D20", "out", "INT", "Conveyor speed setpoint (0.1 mm/s)"),
        ("D30..D35", "out", "INT", "Zone 1 to 6 setpoint (deg C)"),
    ],
    "spec": [
        "Recipes (zone 1 to 6 setpoints in deg C, belt speed): thin boards 100, 140, 180, 215, 245, 100 at 6.0 mm/s; thick boards 120, 160, 200, 230, 255, 60 at 7.0 mm/s. A board meets its profile only if it travels the whole oven with every zone within 3 deg C of its recipe and the belt at its recipe speed.",
        "Profile window, checked on every board: ramp at most 3 deg C/s, 60 to 120 s between 150 and 200 deg C before the peak, 45 to 90 s above 217 deg C, peak 235 to 250 deg C, cooling at most 6 deg C/s. A board outside the window fails it (in production it would be held for inspection). The verifier grades process-window compliance, not solder joint quality.",
        "Boards arrive in a fixed order that mixes both types. The oven starts cold (25 deg C) with the conveyor stopped.",
        "Downstream can be not ready for up to 50 s at a time.",
    ],
    "completion": "Every board has passed downstream with its profile inside the window, and the conveyor is stopped.",
    "safety": [
        "The conveyor must stay at 4 mm/s or more whenever a board is anywhere in the oven (a stalled board burns; equipment damage).",
        "No board may exceed 260 deg C (component damage).",
        "Set a board down at least 0.15 m behind the previous one (equipment damage).",
        "Never hand a board over while downstream is not ready, and never let a board run into one waiting at the exit stop (equipment damage).",
        "Zone setpoints at most 290 deg C; belt speed at most 12 mm/s.",
    ],
    "ranges": [
        "4 to 8 boards, in any order of types, with 1 to 4 changeovers. The time limit allows each changeover to finish but not much idling: about 25 % above a program that changes over as soon as the oven is empty.",
        "Board time constants and zone heating / cooling time constants inside the ranges above.",
        "Downstream not-ready periods: none to three, each at most 50 s.",
    ],
}

HIDDEN = [
    {"name": "C1 one changeover", "boards": [1, 1, 2, 2], "time_limit_s": 1800, "seed": 1},
    {"name": "C2 thick first, slow cooling", "boards": [2, 2, 2, 1, 1], "zone_cool_s": 110, "tau_thick": 50, "tau_thin": 22, "time_limit_s": 1850, "seed": 2},
    {"name": "C3 alternating", "boards": [1, 2, 1, 2], "zone_heat_s": 35, "tau_thin": 28, "tau_thick": 40, "time_limit_s": 3350, "seed": 3},
    {"name": "C4 downstream stalls", "boards": [1, 1, 1, 2, 2], "downstream_blocked": [[420, 470], [620, 660]], "time_limit_s": 1850, "seed": 4},
    {"name": "C5 long run", "boards": [2, 1, 1, 1, 2, 2, 1, 1], "zone_heat_s": 25, "zone_cool_s": 75, "downstream_blocked": [[700, 740]], "time_limit_s": 3400, "seed": 5},
]

DEV = [
    {"name": "D1 two thin", "boards": [1, 1], "time_limit_s": 900, "seed": 91},
    {"name": "D2 thin then thick, a stall", "boards": [1, 2], "downstream_blocked": [[380, 420]], "time_limit_s": 1650, "seed": 92},
]
