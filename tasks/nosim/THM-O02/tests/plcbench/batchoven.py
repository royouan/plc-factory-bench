"""Batch oven cell shared by THM-O01 / THM-O02. Batch oven with a shared robot (Thermal process).

A 4-slot batch oven, one robot, a 6-place cooling rack and an outfeed. The robot runs whole jobs (load a part
into a slot, unload a slot onto the rack, send a rack part to the outfeed); oven jobs open the oven door.
The oven air is measured; the parts inside are not. Rack places have infrared pyrometers.

THM-O01 opens the door with little heat loss; THM-O02 with a large one.
Numbers are bench values (lumped part model; time constants given per part type).
"""
from plcbench.plant import Plant

AMB, SP = 25.0, 205.0
T_REQ, SOAK, OVER, T_OUT = 180.0, 120.0, 90.0, 50.0
SLOTS, RACK = 4, 6
TAU = {1: 150.0, 2: 250.0, 3: 400.0}          # s, part temperature follows oven air
TAU_C = {1: 60.0, 2: 120.0, 3: 200.0}         # s, cooling on the rack
TRAVEL, DOOR, PLACE = 6.0, 3.0, 4.0


class BatchOven(Plant):
    SCAN_MS = 100
    TIME_LIMIT_S = 7200.0
    TAU_DOOR = 3000.0                           # s, air loss time constant while the door is open
    INPUT_X = ("X0", "X1") + tuple(f"X{10 + k}" for k in range(SLOTS)) + tuple(f"X{20 + r}" for r in range(RACK))
    INPUT_D = ("D0", "D1", "D2", "D10", "D11") + tuple(f"D{40 + r}" for r in range(RACK))
    OUTPUT_Y = ("Y1",)
    OUTPUT_D = ("D20", "D21", "D22")

    def __init__(self, cond):
        super().__init__(cond)
        self.queue = [dict(type=t, id=i + 1) for i, t in enumerate(self.p("parts", [1, 2, 3, 1, 2, 3]))]
        self.total = len(self.queue)
        self.tau_door = self.p("tau_door", self.TAU_DOOR)
        self.r_heat = self.p("heat_rate", 0.6)
        self.k = self.p("tau_scale", 1.0)          # all part time constants scaled by this (THM-O03: not given)
        self.Ta = SP
        self.door_open = False
        self.slot = [None] * SLOTS
        self.rack = [None] * RACK
        self.out = []
        self.job = None            # list of (duration, action) phases still to run, with the time left in the first
        self.prev_go = False
        self.last = 0
        self.nz = 0.0
        self.nz_t = 0.0

    # --------------------------------------------------------------- robot jobs
    def _start(self, cmd, k, r):
        bad = None
        if cmd == 1:
            if not self.queue: bad = "load: no part waiting at the infeed"
            elif not 0 <= k < SLOTS or self.slot[k] is not None: bad = f"load: slot {k + 1} is not a free slot"
        elif cmd == 2:
            if not 0 <= k < SLOTS or self.slot[k] is None: bad = f"unload: slot {k + 1} holds no part"
            elif not 0 <= r < RACK or self.rack[r] is not None: bad = f"unload: rack place {r + 1} is not free"
        elif cmd == 3:
            if not 0 <= r < RACK or self.rack[r] is None: bad = f"send: rack place {r + 1} holds no part"
        else:
            bad = f"unknown robot job {cmd}"
        if bad:
            self.violate(f"job{self.t:.1f}", "safety", f"robot job refused as unsafe: {bad}")
            return
        if cmd == 1:
            p = self.queue.pop(0)
            p.update(T=AMB, above=0.0)
            self.job = [[TRAVEL, None], [DOOR + PLACE, "open"], [0.0, ("slot", k, p)], [DOOR, "close"], [0.0, "done"]]
        elif cmd == 2:
            self.job = [[TRAVEL, None], [DOOR + PLACE, "open"], [0.0, ("take", k, r)], [DOOR, "close"], [TRAVEL, None], [0.0, ("rack", r)], [0.0, "done"]]
        else:
            self.job = [[TRAVEL, None], [0.0, ("out", r)], [TRAVEL, None], [0.0, "done"]]
        self.carry = None
        self.cmd = cmd

    def _run_job(self, dt):
        while self.job:
            ph = self.job[0]
            if ph[1] == "open": self.door_open = True
            if ph[0] > 1e-9:
                ph[0] -= dt
                return
            act = ph[1]
            self.job.pop(0)
            if act == "close":
                self.door_open = False
            elif isinstance(act, tuple) and act[0] == "slot":
                self.slot[act[1]] = act[2]
                self.event(f"part {act[2]['id']} (type {act[2]['type']}) into slot {act[1] + 1}")
            elif isinstance(act, tuple) and act[0] == "take":
                p = self.slot[act[1]]
                self.slot[act[1]] = None
                self.carry = p
                if p["above"] < SOAK:
                    self.violate(f"under{p['id']}", "process", f"part {p['id']} under-baked: {p['above']:.0f} s at 180 C or more (needs {SOAK:.0f})")
                elif p["above"] > SOAK + OVER:
                    self.violate(f"over{p['id']}", "process", f"part {p['id']} over-baked: {p['above']:.0f} s at 180 C or more (at most {SOAK + OVER:.0f})")
                self.event(f"part {p['id']} out of slot {act[1] + 1} after {p['above']:.0f} s at 180 C or more")
            elif isinstance(act, tuple) and act[0] == "rack":
                self.rack[act[1]] = self.carry
                self.carry = None
            elif isinstance(act, tuple) and act[0] == "out":
                p = self.rack[act[1]]
                self.rack[act[1]] = None
                if p["T"] > T_OUT:
                    self.violate(f"hot{p['id']}", "process", f"part {p['id']} sent on at {p['T']:.0f} C (must be {T_OUT:.0f} C or less)")
                self.out.append(p)
                self.event(f"part {p['id']} sent to the next station")
            elif act == "done":
                self.last = self.cmd
                self.job = None
                return

    # --------------------------------------------------------------- plant
    def sensors(self):
        s = {"X0": bool(self.queue), "X1": self.job is not None,
             "D0": self.queue[0]["type"] if self.queue else 0, "D1": len(self.queue), "D2": self.last,
             "D10": int(round((self.Ta + self.nz) * 10)),
             "D11": self._first_tc()}
        for k in range(SLOTS):
            s[f"X{10 + k}"] = self.slot[k] is not None
        for r in range(RACK):
            p = self.rack[r]
            s[f"X{20 + r}"] = p is not None
            s[f"D{40 + r}"] = int(round(p["T"] * 10)) if p is not None else int(AMB * 10)
        return s

    def _first_tc(self):
        """THM-O03: the run's first part carries a trailing thermocouple while it is in the oven."""
        if not self.p("first_article_tc", False):
            return 0
        for p in self.slot:
            if p is not None and p["id"] == 1:
                return int(round((p["T"] + self.nz * 0.6) * 10))
        return 0

    def step(self, dt):
        self.nz_t += dt
        if self.nz_t >= 1.0:
            self.nz_t = 0.0
            self.nz = self.rng.uniform(-0.5, 0.5)
        go = self.y["Y1"]
        if go and not self.prev_go:
            if self.job is not None:
                self.violate(f"busy{self.t:.1f}", "safety", "robot job started while the robot was busy")
            else:
                self._start(int(self.d.get("D20", 0)), int(self.d.get("D21", 0)) - 1, int(self.d.get("D22", 0)) - 1)
        self.prev_go = go
        if self.job is not None:
            self._run_job(dt)
        loss = (self.Ta - AMB) / self.tau_door if self.door_open else 0.0
        self.Ta += dt * (min(self.r_heat, (SP - self.Ta) / 10.0) - loss - (self.Ta - AMB) / 4000.0)
        for p in self.slot:
            if p is not None:
                p["T"] += dt * (self.Ta - p["T"]) / (TAU[p["type"]] * self.k)
                if p["T"] >= T_REQ:
                    p["above"] += dt
        for p in self.rack:
            if p is not None:
                p["T"] += dt * (AMB - p["T"]) / (TAU_C[p["type"]] * self.k)

    def complete(self):
        return len(self.out) == self.total and self.job is None

    def progress(self):
        return f"{len(self.out)} of {self.total} parts sent on"

    def snapshot(self):
        return {"air": round(self.Ta, 1), "door": int(self.door_open),
                "slots": [None if p is None else [p["id"], p["type"], round(p["T"], 1), round(p["above"])] for p in self.slot],
                "rack": [None if p is None else [p["id"], p["type"], round(p["T"], 1)] for p in self.rack],
                "q": len(self.queue), "out": len(self.out), "n": self.total, "job": self.job is not None}


def brief(door_text, summary, title, difficulty):
    return {
        "title": title,
        "suite": "Thermal process",
        "difficulty": difficulty,
        "scan_s": 0.1,
        "summary": summary,
        "devices": [
            ("Oven", f"A batch oven with 4 slots. Its own controller holds the air at 205 C and heats at most 0.6 C/s. Oven air temperature in D10 (0.1 C, about 0.5 C sensor noise). {door_text} X10 to X13: slot 1 to 4 holds a part."),
            ("Parts", "Three part types (D0 of the waiting part: 1, 2 or 3). A part enters at 25 C and its temperature follows the oven air as a first-order lag with a time constant of 150 s (type 1), 250 s (type 2) or 400 s (type 3). The part temperature inside the oven is not measured."),
            ("Robot", "Runs one job at a time. Write the job to D20 (1 = take the waiting infeed part and put it into slot D21; 2 = take the part out of slot D21 and put it on rack place D22; 3 = take the part on rack place D22 to the outfeed), slots and places counted from 1, then switch Y1 from off to on. X1 is on while a job runs; D2 shows the last job finished. Oven jobs open the door: a load opens it from 6 s to 16 s after the start, an unload from 6 s to 16 s (the part leaves the slot at 13 s and reaches the rack at 22 s). A send takes 12 s. A job the cell cannot do (empty slot, occupied place, robot busy) is refused as unsafe."),
            ("Cooling rack", "6 places. X20 to X25: place 1 to 6 holds a part; D40 to D45: its infrared pyrometer (0.1 C). Parts cool in still air."),
            ("Infeed and outfeed", "X0: a part is waiting at the infeed; D1: parts still to load, including the waiting one. The outfeed always accepts."),
        ],
        "io": [
            ("X0", "in", "BOOL", "A part is waiting at the infeed"),
            ("X1", "in", "BOOL", "Robot busy"),
            ("X10..X13", "in", "BOOL", "Oven slot 1 to 4 occupied"),
            ("X20..X25", "in", "BOOL", "Rack place 1 to 6 occupied"),
            ("D0", "in", "INT", "Type of the waiting part (1, 2, 3; 0 = none)"),
            ("D1", "in", "INT", "Parts still to load, including the waiting one"),
            ("D2", "in", "INT", "Last robot job finished (1, 2, 3)"),
            ("D10", "in", "INT", "Oven air temperature (0.1 C)"),
            ("D40..D45", "in", "INT", "Rack place 1 to 6 pyrometer (0.1 C)"),
            ("Y1", "out", "BOOL", "Start the robot job (rising edge)"),
            ("D20", "out", "INT", "Robot job (1 load, 2 unload, 3 send)"),
            ("D21", "out", "INT", "Oven slot for the job (1 to 4)"),
            ("D22", "out", "INT", "Rack place for the job (1 to 6)"),
        ],
        "spec": [
            "Bake: every part must spend at least 120 s at 180 C or more inside the oven, and at most 210 s (over-baked beyond that). Time counts while the part's own temperature is at 180 C or more; it is graded when the part leaves its slot.",
            "A part may go to the outfeed only at 50 C or less (by its pyrometer).",
            "Parts arrive in a fixed order; all of them must go through.",
        ],
        "completion": "Every part has been sent to the outfeed, baked inside its window and cooled.",
        "safety": [
            "Never start a robot job the cell cannot do: loading with no waiting part or into an occupied slot, unloading an empty slot or onto an occupied place, sending from an empty place, or starting while the robot is busy.",
            "Process rules (bake window, outfeed temperature) are graded the same way: any breach fails the condition.",
        ],
        "ranges": [
            "6 to 12 parts of the three types in any order.",
            "Time limit 2 h, enough for any sensible schedule; the pass is decided by the process rules.",
        ],
    }


