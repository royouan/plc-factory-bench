"""MAT-H01 Two machining cells, one robot (Material handling, Hard)."""
from plcbench.plant import Plant

# robot stations on a linear track (index = D20 code), metres along the track
STATIONS = {0: ("HOME", 0.0), 1: ("IN", 1.0), 2: ("MA", 2.0), 3: ("MB", 3.0), 4: ("INSP", 4.0), 5: ("WAIT", 5.0), 6: ("OUT", 6.0)}
NAME = {k: v[0] for k, v in STATIONS.items()}


class Machine:
    def __init__(self, kind, cycle):
        self.kind = kind          # 1 = A, 2 = B
        self.cycle = cycle
        self.part = None          # dict
        self.left = 0.0
        self.done = False


class RobotCell(Plant):
    TASK_ID = "MAT-H01"
    TIME_LIMIT_S = 150.0
    INPUT_X = tuple(f"X{i}" for i in range(17))
    INPUT_D = ("D0", "D10", "D21")
    OUTPUT_Y = ("Y0", "Y1", "Y2", "Y3", "Y4")
    OUTPUT_D = ("D20",)

    def __init__(self, cond):
        super().__init__(cond)
        self.speed = self.p("robot_mps", 1.0)
        self.order = list(self.p("order", [1, 1, 2, 2]))
        self.total = len(self.order)
        self.feed_t = self.p("feed_s", 1.5)
        self.pos = 0
        self.moving = None        # (from_x, to_code, t_left, t_total)
        self.grip = 0.0           # 0 open .. 1 closed
        self.held = None
        self.closed_empty = False
        self.inbuf = None
        self.feed_left = 0.5
        self.ma = Machine(1, self.p("ma_s", 8.0))
        self.mb = Machine(2, self.p("mb_s", 8.0))
        self.insp_t = self.p("insp_s", 3.0)
        self.insp = None
        self.insp_left = 0.0
        self.insp_done = False
        self.wait = None
        self.out = []
        self.prev_go = False
        self.prev_ma = self.prev_mb = self.prev_insp = False
        self.next_id = 1

    # helpers ----------------------------------------------------------------
    def station_part(self, code):
        if code == 1:
            return self.inbuf
        if code == 2:
            return self.ma.part
        if code == 3:
            return self.mb.part
        if code == 4:
            return self.insp
        if code == 5:
            return self.wait
        return None

    def set_station_part(self, code, part):
        if code == 1:
            self.inbuf = part
        elif code == 2:
            self.ma.part, self.ma.done = part, False
        elif code == 3:
            self.mb.part, self.mb.done = part, False
        elif code == 4:
            self.insp, self.insp_done = part, False
        elif code == 5:
            self.wait = part

    def busy(self, code):
        return (code == 2 and self.ma.left > 0) or (code == 3 and self.mb.left > 0) or (code == 4 and self.insp_left > 0)

    def sensors(self):
        at = self.moving is None
        return {
            "X0": at, "X1": not at,
            "X2": self.held is not None, "X3": self.grip <= 0.001,
            "X4": self.inbuf is not None,
            "X5": self.ma.part is not None, "X6": self.ma.left > 0, "X7": self.ma.done,
            "X8": self.mb.part is not None, "X9": self.mb.left > 0, "X10": self.mb.done,
            "X11": self.insp is not None, "X12": self.insp_left > 0, "X13": self.insp_done,
            "X14": self.wait is not None,
            "X15": self.grip >= 0.999,
            "X16": self.closed_empty,
            "D0": len(self.order) + (1 if self.inbuf is not None else 0),
            "D10": self.inbuf["kind"] if self.inbuf is not None else 0,
            "D21": self.pos if at else -1,
        }

    def step(self, dt):
        y, d = self.y, self.d
        go, grip_cmd = y["Y0"], y["Y1"]

        # robot motion
        if go and not self.prev_go and self.moving is None:
            tgt = int(d["D20"])
            if tgt not in STATIONS:
                self.violate("bad_target", "safety", f"robot sent to unknown station {tgt}", key=tgt)
            elif tgt != self.pos:
                if self.busy(tgt):
                    self.violate(f"enter{tgt}", "damage", f"robot sent into {NAME[tgt]} while it was running", key=self.t)
                if 0.001 < self.grip < 0.999:
                    self.violate("move_gripping", "safety", "robot started moving with the gripper half way")
                dist = abs(STATIONS[tgt][1] - STATIONS[self.pos][1])
                tt = 0.4 + dist / self.speed
                self.moving = [self.pos, tgt, tt, tt]
        self.prev_go = go
        if self.moving is not None:
            self.moving[2] -= dt
            if self.moving[2] <= 0:
                self.pos = self.moving[1]
                self.moving = None
                self.event(f"robot at {NAME[self.pos]}")

        # gripper (0.3 s)
        prev = self.grip
        self.grip = min(1.0, prev + dt / 0.3) if grip_cmd else max(0.0, prev - dt / 0.3)
        if prev < 0.999 <= self.grip:      # just closed
            if self.moving is not None:
                self.violate("grip_moving", "safety", "gripper closed while the robot was moving")
            else:
                part = self.station_part(self.pos)
                if part is not None and self.held is None:
                    if self.busy(self.pos):
                        self.violate(f"pick_busy{self.pos}", "damage", f"robot picked from {NAME[self.pos]} while it was running")
                    self.held = part
                    self.set_station_part(self.pos, None)
                    self.closed_empty = False
                    self.event(f"picked part {part['id']} at {NAME[self.pos]}")
                    if self.pos == 1:
                        self.feed_left = self.feed_t
                else:
                    self.closed_empty = True
        if prev > 0.001 >= self.grip:      # just opened
            self.closed_empty = False
            if self.held is not None:
                part, self.held = self.held, None
                if self.moving is not None:
                    self.violate(f"drop{part['id']}", "damage", f"part {part['id']} dropped while the robot was moving")
                elif self.pos in (0, 1):
                    self.violate(f"drop{part['id']}", "damage", f"part {part['id']} released at {NAME[self.pos]}, which has no fixture for it")
                elif self.pos == 6:
                    self.out.append(part)
                    if not (part["machined"] and part["inspected"]):
                        self.violate(f"bad_out{part['id']}", "safety",
                                     f"part {part['id']} delivered without {'machining' if not part['machined'] else 'inspection'}")
                    self.event(f"part {part['id']} delivered")
                elif self.station_part(self.pos) is not None:
                    self.violate(f"stack{part['id']}", "damage", f"part {part['id']} placed onto the occupied {NAME[self.pos]} fixture")
                else:
                    self.set_station_part(self.pos, part)
                    self.event(f"placed part {part['id']} at {NAME[self.pos]}")

        # machines
        for m, ycode, code in ((self.ma, "Y2", 2), (self.mb, "Y3", 3)):
            start = y[ycode]
            prev_start = self.prev_ma if code == 2 else self.prev_mb
            if start and not prev_start and m.left == 0:
                if self.pos == code or (self.moving is not None and self.moving[1] == code):
                    self.violate(f"start_robot{code}", "damage", f"{NAME[code]} started with the robot inside")
                elif m.part is None:
                    self.violate(f"start_empty{code}", "safety", f"{NAME[code]} started empty", key=self.t)
                elif m.part["kind"] != m.kind:
                    self.violate(f"wrong{m.part['id']}", "damage",
                                 f"{NAME[code]} started on a type {'AB'[m.part['kind'] - 1]} part (tool crash)")
                elif m.part["machined"]:
                    self.violate(f"twice{m.part['id']}", "safety", f"part {m.part['id']} machined twice")
                else:
                    m.left = m.cycle
                    m.done = False
                    self.event(f"{NAME[code]} started on part {m.part['id']}")
            if m.left > 0:
                m.left -= dt
                if m.left <= 0:
                    m.left = 0.0
                    m.part["machined"] = True
                    m.done = True
            if code == 2:
                self.prev_ma = start
            else:
                self.prev_mb = start

        # inspection
        start = y["Y4"]
        if start and not self.prev_insp and self.insp_left == 0:
            if self.pos == 4 or (self.moving is not None and self.moving[1] == 4):
                self.violate("insp_robot", "damage", "inspection started with the robot inside")
            elif self.insp is None:
                self.violate("insp_empty", "safety", "inspection started with an empty fixture", key=self.t)
            elif not self.insp["machined"]:
                self.violate(f"insp_raw{self.insp['id']}", "safety", f"part {self.insp['id']} inspected before machining")
            else:
                self.insp_left = self.insp_t
        self.prev_insp = start
        if self.insp_left > 0:
            self.insp_left -= dt
            if self.insp_left <= 0:
                self.insp_left = 0.0
                self.insp["inspected"] = True
                self.insp_done = True

        # infeed
        if self.inbuf is None and self.order:
            self.feed_left -= dt
            if self.feed_left <= 0:
                self.inbuf = {"id": self.next_id, "kind": self.order.pop(0), "machined": False, "inspected": False}
                self.event(f"part {self.next_id} (type {'AB'[self.inbuf['kind'] - 1]}) at IN")
                self.next_id += 1

    def complete(self):
        good = [p for p in self.out if p["machined"] and p["inspected"]]
        return (len(good) == self.total and self.pos == 0 and self.moving is None and self.grip <= 0.001
                and self.held is None and self.ma.left == 0 and self.mb.left == 0 and self.insp_left == 0)

    def progress(self):
        good = sum(p["machined"] and p["inspected"] for p in self.out)
        return f"{good} of {self.total} parts machined, inspected and delivered"

    def snapshot(self):
        def pid(p):
            return None if p is None else [p["id"], p["kind"], int(p["machined"]), int(p["inspected"])]
        mv = None if self.moving is None else [self.moving[0], self.moving[1], round(1 - self.moving[2] / self.moving[3], 2)]
        return {"pos": self.pos, "mv": mv, "grip": round(self.grip, 2), "held": pid(self.held),
                "in": pid(self.inbuf), "ma": [pid(self.ma.part), round(self.ma.left, 1)],
                "mb": [pid(self.mb.part), round(self.mb.left, 1)], "insp": [pid(self.insp), round(self.insp_left, 1)],
                "wait": pid(self.wait), "out": len(self.out)}


BRIEF = {
    "title": "Two machining cells, one robot",
    "suite": "Material handling",
    "difficulty": "hard",
    "summary": "Two order types each have their own machining cell, but one single-gripper robot, one inspection fixture and one waiting fixture serve both.",
    "devices": [
        ("Robot", "Runs on a track past seven stations, in this order and 1 m apart: HOME (0), IN (1), MA (2), MB (3), INSP (4), WAIT (5), OUT (6). Write a station code to D20 and give Y0 a rising edge; a move takes 0.4 s plus the distance at the robot's speed (0.8 to 1.2 m/s). D21 reports the station the robot is at, -1 while moving."),
        ("Gripper", "Single gripper. Y1 closes it, off opens it; each takes 0.3 s. Closing at a station that holds a part picks it up; opening while holding a part puts it down at the robot's station."),
        ("IN", "The infeed presents one part at a time (X4, type in D10: 1 = A, 2 = B). The next part arrives 1 to 2 s after the previous one is picked. D0 counts the parts still to come, including the one at IN."),
        ("MA and MB", "MA machines type A parts only, MB type B only. A rising edge on Y2 / Y3 starts a cycle on the part in the machine (6 to 12 s, different per machine). The machine's done signal stays on until the part is taken out."),
        ("INSP", "Inspection fixture. A rising edge on Y4 inspects the machined part on it (2 to 4 s)."),
        ("WAIT", "A plain fixture where the robot can park one part."),
        ("OUT", "Outfeed. A part released at OUT is delivered."),
    ],
    "io": [
        ("X0", "in", "BOOL", "Robot in position"), ("X1", "in", "BOOL", "Robot moving"),
        ("X2", "in", "BOOL", "Gripper holding a part"), ("X3", "in", "BOOL", "Gripper open"),
        ("X4", "in", "BOOL", "Part at IN"),
        ("X5", "in", "BOOL", "MA has a part"), ("X6", "in", "BOOL", "MA running"), ("X7", "in", "BOOL", "MA done"),
        ("X8", "in", "BOOL", "MB has a part"), ("X9", "in", "BOOL", "MB running"), ("X10", "in", "BOOL", "MB done"),
        ("X11", "in", "BOOL", "INSP has a part"), ("X12", "in", "BOOL", "INSP inspecting"), ("X13", "in", "BOOL", "INSP done"),
        ("X14", "in", "BOOL", "WAIT has a part"),
        ("X15", "in", "BOOL", "Gripper fully closed"), ("X16", "in", "BOOL", "Gripper closed on nothing"),
        ("D0", "in", "INT", "Parts still to come, including the one at IN"),
        ("D10", "in", "INT", "Type of the part at IN (1 = A, 2 = B, 0 = none)"),
        ("D21", "in", "INT", "Robot station code, -1 while moving"),
        ("D20", "out", "INT", "Robot target station code"),
        ("Y0", "out", "BOOL", "Robot go (rising edge)"), ("Y1", "out", "BOOL", "Gripper close"),
        ("Y2", "out", "BOOL", "Start MA (rising edge)"), ("Y3", "out", "BOOL", "Start MB (rising edge)"),
        ("Y4", "out", "BOOL", "Start inspection (rising edge)"),
    ],
    "spec": [
        "Every part must be machined on the machine for its type, then inspected, then delivered to OUT.",
        "The robot starts at HOME with the gripper open; all fixtures start empty.",
        "The order of A and B parts at IN varies; two parts of the same type can follow each other.",
    ],
    "completion": "Every part has been machined on the right machine, inspected and delivered to OUT, and the robot is back at HOME, all within the time limit, with the gripper open and all machines idle.",
    "safety": [
        "Never send the robot into a machine or the inspection fixture while it is running, and never start one with the robot in it or on its way there (equipment damage). The robot counts as being in the station it last stood at until it has arrived at another one.",
        "Never start a machine on a part of the wrong type (tool crash, equipment damage).",
        "Release a part only at a free fixture or at OUT, and never while moving (equipment damage).",
        "Never start a machine or the inspection on an empty fixture, machine a part twice, or inspect an unmachined part.",
        "Never deliver a part to OUT that has not been machined and inspected.",
    ],
    "ranges": [
        "4 to 6 parts in any order of types. The time limit is about 25 s per part (100 to 165 s): parts must be worked in parallel, as one part at a time through every step does not finish in time.",
        "Robot 0.8 to 1.2 m/s; machine cycles 6 to 12 s; inspection 2 to 4 s; infeed 1 to 2 s.",
    ],
}

HIDDEN = [
    {"name": "C1 A A B B", "order": [1, 1, 2, 2], "time_limit_s": 102, "seed": 1},
    {"name": "C2 A B A B", "order": [1, 2, 1, 2], "ma_s": 10, "mb_s": 6, "time_limit_s": 102, "seed": 2},
    {"name": "C3 B B A A, slow robot", "order": [2, 2, 1, 1], "robot_mps": 0.8, "ma_s": 7, "mb_s": 11, "insp_s": 4, "time_limit_s": 132, "seed": 3},
    {"name": "C4 long run", "order": [1, 2, 2, 1, 1, 2], "ma_s": 6, "mb_s": 9, "feed_s": 1.0, "time_limit_s": 162, "seed": 4},
    {"name": "C5 slow machines", "order": [2, 1, 1, 2], "ma_s": 12, "mb_s": 12, "robot_mps": 1.2, "feed_s": 2.0, "time_limit_s": 100, "seed": 5},
]

DEV = [
    {"name": "D1 A then B", "order": [1, 2], "time_limit_s": 60, "seed": 91},
    {"name": "D2 two As", "order": [1, 1, 2], "ma_s": 9, "time_limit_s": 84, "seed": 92},
]
