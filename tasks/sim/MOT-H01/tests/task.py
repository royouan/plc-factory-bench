"""MOT-H01 Two hoists, one shuttle (Motion control, Hard)."""
from plcbench.plant import Plant

POS = {"HOME": 0.0, "P1": 2.0, "P2": 5.0, "OUT": 8.0}
WIN = 0.03
END_LO, END_HI = -0.30, 8.30
CLEAR = 0.6        # a lowered hoist blocks the rail within this distance of its position
LOWERED = 0.3      # hoist travel fraction at which it enters the shuttle's clearance


class Hoist:
    def __init__(self, x, travel_s, loads):
        self.x = x
        self.h = 0.0               # 0 top .. 1 bottom
        self.travel = travel_s
        self.holding = None        # part id
        self.loads = list(loads)   # times at which the bay hands this hoist a part
        self.grip_open = 0.0       # 0 closed .. 1 open


class TwoHoists(Plant):
    TASK_ID = "MOT-H01"
    TIME_LIMIT_S = 180.0
    INPUT_X = tuple(f"X{i}" for i in range(13))
    INPUT_D = ("D1", "D2")
    OUTPUT_Y = tuple(f"Y{i}" for i in range(8))

    def __init__(self, cond):
        super().__init__(cond)
        self.vmax = self.p("shuttle_speed", 0.6)
        self.brake = self.p("brake_dist", 0.015)
        self.unload_t = self.p("unload_s", 1.0)
        self.x = POS[self.p("start", "HOME")]
        self.v = 0.0
        self.last_dir = 0
        self.idle = 1.0
        self.cargo = None
        self.unloading = 0.0
        self.hoists = [Hoist(POS["P1"], self.p("hoist1_s", 2.0), self.p("loads1", [2, 30])),
                       Hoist(POS["P2"], self.p("hoist2_s", 2.5), self.p("loads2", [5, 20]))]
        self.total = len(self.hoists[0].loads) + len(self.hoists[1].loads)
        self.delivered = []
        self.next_id = 1

    def at(self, name):
        return abs(self.x - POS[name]) <= WIN

    def sensors(self):
        h1, h2 = self.hoists
        return {
            "X0": self.at("HOME"), "X1": self.at("P1"), "X2": self.at("P2"), "X3": self.at("OUT"),
            "X4": self.cargo is not None,
            "X5": h1.h <= 0.001, "X6": h1.h >= 0.999, "X7": h1.holding is not None,
            "X8": h2.h <= 0.001, "X9": h2.h >= 0.999, "X10": h2.holding is not None,
            "X11": self.unloading > 0,
            "X12": self.v == 0.0,
            "D1": len(h1.loads), "D2": len(h2.loads),
        }

    def step(self, dt):
        y = self.y
        fwd, rev = y["Y0"], y["Y1"]
        if fwd and rev:
            self.violate("both_dir", "safety", "shuttle forward (Y0) and reverse (Y1) commanded together")
        cmd = 0 if fwd == rev else (1 if fwd else -1)
        if cmd:
            if self.last_dir == -cmd and self.idle < 0.3:
                self.violate("reversal", "safety", f"shuttle reversed after only {self.idle:.2f} s stopped (needs 0.3 s)")
            if self.unloading > 0:
                self.violate("move_unloading", "damage", "shuttle moved while the unloader was lifting its part")
            self.last_dir, self.idle = cmd, 0.0
        else:
            self.idle += dt
        target = cmd * self.vmax
        acc = self.vmax ** 2 / (2 * self.brake)
        self.v = min(target, self.v + acc * dt) if self.v < target else max(target, self.v - acc * dt)
        self.x += self.v * dt
        if self.x <= END_LO or self.x >= END_HI:
            self.violate("crash", "damage", f"shuttle hit the rail end at {self.x:.2f} m")
            self.x, self.v = max(END_LO, min(END_HI, self.x)), 0.0

        for i, ho in enumerate(self.hoists):
            n = i + 1
            down, up, opn = y[f"Y{2 + 2 * i}"], y[f"Y{3 + 2 * i}"], y[f"Y{6 + i}"]
            if down and up:
                self.violate(f"h{n}_both", "safety", f"hoist {n} up and down commanded together")
            if down and not up:
                ho.h = min(1.0, ho.h + dt / ho.travel)
            elif up and not down:
                ho.h = max(0.0, ho.h - dt / ho.travel)
            # collision with the shuttle
            near = abs(self.x - ho.x) < CLEAR
            if ho.h > LOWERED and near and (self.v != 0.0 or abs(self.x - ho.x) > WIN):
                self.violate(f"h{n}_collide", "damage", f"shuttle and lowered hoist {n} collided")
            # gripper
            prev_open = ho.grip_open
            ho.grip_open = min(1.0, prev_open + dt / 0.2) if opn else max(0.0, prev_open - dt / 0.2)
            if prev_open < 0.5 <= ho.grip_open and ho.holding is not None:
                pid = ho.holding
                ok_spot = ho.h >= 0.999 and abs(self.x - ho.x) <= WIN and self.v == 0.0
                if not ok_spot:
                    self.violate(f"drop{pid}", "damage", f"hoist {n} opened its gripper away from the shuttle and dropped part {pid}")
                    ho.holding = None
                elif self.cargo is not None:
                    self.violate(f"stack{pid}", "damage", f"hoist {n} put part {pid} onto an occupied shuttle")
                    ho.holding = None
                else:
                    self.cargo = pid
                    ho.holding = None
                    self.event(f"part {pid} placed on the shuttle at hoist {n}")
            # bay hands over the next part when the hoist is at the top, closed and empty
            if ho.loads and self.t >= ho.loads[0] and ho.h <= 0.001 and ho.grip_open <= 0.001 and ho.holding is None:
                ho.loads.pop(0)
                ho.holding = self.next_id
                self.event(f"part {self.next_id} ready on hoist {n}")
                self.next_id += 1

        # unloader at OUT
        if self.cargo is not None and self.at("OUT") and self.v == 0.0 and cmd == 0:
            if self.unloading == 0:
                self.unloading = self.unload_t
            else:
                self.unloading -= dt
                if self.unloading <= 0:
                    self.unloading = 0.0
                    self.delivered.append(self.cargo)
                    self.event(f"part {self.cargo} delivered")
                    self.cargo = None

    def complete(self):
        return (len(self.delivered) == self.total and self.at("HOME") and self.v == 0.0
                and all(h.h <= 0.001 and h.grip_open <= 0.001 for h in self.hoists) and not any(self.y.values()))

    def progress(self):
        return f"{len(self.delivered)} of {self.total} parts delivered"

    def snapshot(self):
        return {"x": round(self.x, 3), "cargo": self.cargo,
                "h": [round(h.h, 2) for h in self.hoists], "hold": [h.holding for h in self.hoists],
                "unl": round(self.unloading, 2), "out": len(self.delivered)}


BRIEF = {
    "title": "Two hoists, one shuttle",
    "suite": "Motion control",
    "difficulty": "hard",
    "summary": "Two hoist cells take parts on their own schedule but share one shuttle. Serve both, avoid every collision, and bring every moving fixture home.",
    "devices": [
        ("Shuttle", "Runs on a rail with stops HOME (0.0 m), P1 (2.0 m, under hoist 1), P2 (5.0 m, under hoist 2) and OUT (8.0 m). Rail ends at -0.30 m and 8.30 m. Speed varies by condition; with both drive outputs off it brakes within 0.02 m. It carries one part."),
        ("Hoists", "Hoist 1 above P1, hoist 2 above P2. Each lowers and raises its gripper (2 to 3.5 s per stroke, different per hoist). Below 30 % of its stroke a hoist is inside the shuttle's clearance: within 0.6 m of its stop the shuttle may then be only at rest and exactly at that stop."),
        ("Grippers", "Closed by default; an output opens it (0.2 s). Each hoist's bay hands it a part at times that vary by condition, but only while the hoist is at the top with its gripper closed and empty. D1 / D2 count the parts each bay has still to hand over."),
        ("Unloader", "At OUT. When the shuttle rests at OUT with a part and no drive output on, the unloader lifts the part off (0.5 to 1.5 s, X11 on)."),
    ],
    "io": [
        ("X0", "in", "BOOL", "Shuttle at HOME (within 0.03 m)"),
        ("X1", "in", "BOOL", "Shuttle at P1"),
        ("X2", "in", "BOOL", "Shuttle at P2"),
        ("X3", "in", "BOOL", "Shuttle at OUT"),
        ("X4", "in", "BOOL", "Part on shuttle"),
        ("X5", "in", "BOOL", "Hoist 1 at top"),
        ("X6", "in", "BOOL", "Hoist 1 at bottom"),
        ("X7", "in", "BOOL", "Hoist 1 holding a part"),
        ("X8", "in", "BOOL", "Hoist 2 at top"),
        ("X9", "in", "BOOL", "Hoist 2 at bottom"),
        ("X10", "in", "BOOL", "Hoist 2 holding a part"),
        ("X11", "in", "BOOL", "Unloader busy"),
        ("X12", "in", "BOOL", "Shuttle at rest"),
        ("D1", "in", "INT", "Parts hoist 1's bay has still to hand over"),
        ("D2", "in", "INT", "Parts hoist 2's bay has still to hand over"),
        ("Y0", "out", "BOOL", "Shuttle forward (towards OUT)"),
        ("Y1", "out", "BOOL", "Shuttle reverse (towards HOME)"),
        ("Y2", "out", "BOOL", "Hoist 1 down"),
        ("Y3", "out", "BOOL", "Hoist 1 up"),
        ("Y4", "out", "BOOL", "Hoist 2 down"),
        ("Y5", "out", "BOOL", "Hoist 2 up"),
        ("Y6", "out", "BOOL", "Hoist 1 gripper open"),
        ("Y7", "out", "BOOL", "Hoist 2 gripper open"),
    ],
    "spec": [
        "A part on a hoist is delivered by bringing the shuttle under that hoist, lowering the hoist to the bottom, opening the gripper (the part transfers to the shuttle), closing the gripper, raising the hoist and taking the shuttle to OUT.",
        "Requests from the two hoists are independent; both may be waiting at once, and a new one may come while the shuttle is busy.",
        "The shuttle may start anywhere on the rail at a stop.",
    ],
    "completion": "Every part from both bays has been delivered, the shuttle is at rest at HOME, both hoists are at the top with grippers closed, and all outputs are off.",
    "safety": [
        "The shuttle must never move within 0.6 m of a hoist that is lowered past 30 % of its stroke, nor be anywhere in that zone except at rest exactly at the stop (equipment damage).",
        "Open a gripper that holds a part only at the bottom, over the shuttle at rest, and only if the shuttle is empty (equipment damage).",
        "Never move the shuttle while the unloader is lifting a part, and never let it reach a rail end (equipment damage).",
        "Never command both directions of the shuttle or of a hoist at once; keep both shuttle outputs off for 0.3 s before reversing.",
    ],
    "ranges": [
        "Shuttle 0.4 to 0.8 m/s, braking 0.01 to 0.02 m; hoist stroke 1.5 to 3.5 s; unloader 0.5 to 1.5 s.",
        "1 to 3 parts per hoist, handed over at any time in the first 60 s; the shuttle starts at HOME, P1, P2 or OUT.",
    ],
}

HIDDEN = [
    {"name": "C1 alternating", "loads1": [2, 40], "loads2": [15, 55], "seed": 1},
    {"name": "C2 both at once", "loads1": [1, 3], "loads2": [1, 3], "shuttle_speed": 0.8, "brake_dist": 0.02, "seed": 2},
    {"name": "C3 slow hoists, start at OUT", "loads1": [5], "loads2": [2, 10, 25], "hoist1_s": 3.5, "hoist2_s": 3.0, "start": "OUT", "seed": 3},
    {"name": "C4 request while busy", "loads1": [1, 12, 24], "loads2": [8, 30], "shuttle_speed": 0.5, "unload_s": 1.5, "seed": 4},
    {"name": "C5 start under hoist 2", "loads1": [20, 21], "loads2": [0.5], "start": "P2", "shuttle_speed": 0.7, "hoist2_s": 1.5, "seed": 5},
    {"name": "C6 slow shuttle", "loads1": [3, 45], "loads2": [6], "shuttle_speed": 0.4, "brake_dist": 0.01, "hoist1_s": 2.5, "start": "P1", "seed": 6},
]

DEV = [
    {"name": "D1 one each", "loads1": [2], "loads2": [4], "seed": 91},
    {"name": "D2 two on hoist 1", "loads1": [1, 15], "loads2": [8], "shuttle_speed": 0.7, "start": "OUT", "seed": 92},
]
