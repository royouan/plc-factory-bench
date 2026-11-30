"""THM-Q01 Solution heat treatment and quench cell (Thermal process, Hard).

Scenario S10 of the scenario review (plc-scenarios v0.9): a furnace heats and soaks a basket of aluminium
parts, a transfer arm carries it through the opened door into a water quench tank, and the basket leaves at an
exit station. Temperature control is the furnace's and the tank chiller's own job; the PLC sets the
set-point, decides the sequence, checks the interlocks and schedules the shared arm and tank.

The rules follow the usual structure of aluminium solution treatment specifications (soak counted only while
the furnace is within a band of the recipe temperature, a maximum quench delay from door opening to full
immersion, a maximum quench water temperature, no overheating above the band). The numbers are bench values
in the range such specifications use, shortened soak times (thin sections), not a quotation of a standard.
Furnace and tank rates are assumptions, varied by condition.
"""
from plcbench.plant import Plant

AMB = 25.0
BAND = 6.0                 # soak counts while the furnace is within +-6 C of the recipe
OVER = 10.0                # above recipe + 10 C with a basket inside: overheating (eutectic melting risk)
SP_MAX = 600.0
TANK_MAX = 40.0            # quench water at most 40 C at immersion
TANK_FLOOR = 27.0          # chiller cannot go below this
LEVEL_OK = 95.0


class QuenchCell(Plant):
    TASK_ID = "THM-Q01"
    TIME_LIMIT_S = 4000.0
    INPUT_X = tuple(f"X{i}" for i in range(12))
    INPUT_D = ("D0", "D1", "D2", "D3", "D4", "D5", "D10", "D12")
    OUTPUT_Y = ("Y1", "Y3", "Y4", "Y5", "Y6", "Y7", "Y8", "Y10")
    OUTPUT_D = ("D30",)

    def __init__(self, cond):
        super().__init__(cond)
        r = self.rng
        self.recipe = float(self.p("recipe_c", 530))
        self.jobs = [dict(j) for j in self.p("jobs", [{"soak": 240, "delay": 15, "hold": 90, "quench": 60}] * 3)]
        for i, j in enumerate(self.jobs):
            j["id"] = i + 1
        self.queue = list(self.jobs)
        self.total = len(self.jobs)
        # furnace
        self.Tf = self.recipe
        self.r_heat = self.p("heat_rate", 1.0)
        self.tau_f = 3000.0
        self.tau_door = self.p("door_loss_tau", 300.0)
        self.drop = self.p("charge_drop", 90.0)          # C the furnace air drops when a cold basket goes in
        self.door = 0.0                                   # 0 closed .. 1 fully open
        self.t_door = self.p("door_s", 4.0)
        self.basket = None                                # job in the furnace
        self.loading = 0.0
        # arm: position 0 furnace, 1 tank, 2 exit
        self.pos = 1.0
        self.t_move = self.p("move_s", 6.0)
        self.held = None
        self.pick = 0.0
        self.place = 0.0
        self.low = 0.0                                    # 0 raised .. 1 fully immersed
        self.t_lower = self.p("lower_s", 3.0)
        self.t_pick = 3.0
        self.prev_grip = False
        # tank
        self.Tt = TANK_FLOOR
        self.level = 100.0
        self.circ = 0.0                                   # spin-up timer
        self.chill = self.p("chill_rate", 0.05)           # C/s
        self.heat_q = 0.0                                 # pending heat input from a hot basket (C)
        # exit
        self.exit = None
        self.exit_t = 0.0
        self.clear_s = self.p("exit_clear_s", 30.0)
        self.delivered = []
        self.noise_t = 0.0
        self.nf = self.nt = 0.0

    # ------------------------------------------------------------------ helpers
    def at(self, k):
        return abs(self.pos - k) < 1e-9

    def tank_ready(self):
        return self.level >= LEVEL_OK and self.circ >= 4.0 and self.Tt <= TANK_MAX

    def sensors(self):
        j = self.queue[0] if self.queue else None
        s = {"X0": j is not None and self.loading == 0, "X1": self.door <= 0.0, "X2": self.door >= 1.0,
             "X3": self.basket is not None, "X4": self.at(0) , "X5": self.at(1), "X6": self.at(2),
             "X7": self.held is not None and self.low == 0.0 and self.pick == 0.0 and self.place == 0.0,
             "X8": self.low >= 1.0, "X9": self.exit is not None, "X10": self.level >= LEVEL_OK, "X11": self.circ >= 4.0,
             "D0": int(self.recipe) if j else 0, "D1": j["soak"] if j else 0, "D2": j["delay"] if j else 0,
             "D3": j["hold"] if j else 0, "D4": j["quench"] if j else 0, "D5": len(self.queue),
             "D10": int(round((self.Tf + self.nf) * 10)), "D12": int(round((self.Tt + self.nt) * 10))}
        return s

    # ------------------------------------------------------------------ step
    def step(self, dt):
        y, t = self.y, self.t
        self.noise_t += dt
        if self.noise_t >= 1.0:
            self.noise_t = 0.0
            self.nf, self.nt = self.rng.uniform(-0.3, 0.3), self.rng.uniform(-0.1, 0.1)

        # furnace temperature
        sp = float(self.d.get("D30", 0))
        if sp > SP_MAX:
            self.violate("sp", "safety", f"furnace set-point {sp:.0f} C above {SP_MAX:.0f} C")
            sp = SP_MAX
        loss = (self.Tf - AMB) / self.tau_door * self.door
        rate = (sp - self.Tf) / 15.0
        rate = max(-(self.Tf - AMB) / self.tau_f - loss, min(self.r_heat - loss, rate))
        self.Tf += rate * dt
        b = self.basket
        if b is not None and self.loading == 0:
            if self.Tf > self.recipe + OVER:
                self.violate(f"over{b['id']}", "process", f"basket {b['id']} overheated: furnace {self.Tf:.0f} C, above {self.recipe + OVER:.0f} C")
            if self.door <= 0.0 and abs(self.Tf - self.recipe) <= BAND and b["soaked_t"] is None:
                b["soak_acc"] += dt
                if b["soak_acc"] >= b["soak"]:
                    b["soaked_t"] = t
                    self.event(f"basket {b['id']} soak complete")
            if b["soaked_t"] is not None and b["open_t"] is None and t - b["soaked_t"] > b["hold"]:
                self.violate(f"hold{b['id']}", "process", f"basket {b['id']} held at temperature more than {b['hold']} s after its soak was complete")

        # door
        target = 1.0 if y["Y1"] else 0.0
        was_closed = self.door <= 0.0
        if self.door < target:
            self.door = min(1.0, self.door + dt / self.t_door)
        elif self.door > target:
            if self.pick > 0:
                self.violate("door_arm", "damage", "door closed onto the transfer arm")
            self.door = max(0.0, self.door - dt / self.t_door)
        if was_closed and self.door > 0.0 and b is not None and b["soaked_t"] is not None and b["open_t"] is None:
            b["open_t"] = t
            self.event(f"door opening for basket {b['id']}")

        # loader
        if self.loading > 0:
            self.loading -= dt
            if self.loading <= 0:
                self.loading = 0.0
                self.Tf -= self.drop
                self.event(f"basket {self.basket['id']} loaded")
        elif y["Y3"] and self.queue and self.basket is None:
            if self.door < 1.0:
                self.violate("load_door", "damage", "loader drove a basket into a door that was not fully open")
            elif not self.at(0) or self.held is not None:
                j = self.queue.pop(0)
                j.update(soak_acc=0.0, soaked_t=None, open_t=None, imm_t=None, q_acc=0.0, bad=False)
                self.basket = j
                self.loading = 5.0
            else:
                self.violate("load_arm", "damage", "loader drove a basket into the arm standing in the doorway")

        # arm travel
        tgt = None
        if sum((y["Y4"], y["Y5"], y["Y6"])) == 1:
            tgt = 0.0 if y["Y4"] else (1.0 if y["Y5"] else 2.0)
        if tgt is not None and not self.at(tgt):
            if self.low > 0 or self.pick > 0 or self.place > 0:
                self.violate("move_busy", "damage", "arm travelled while lowering, picking or placing a basket")
            else:
                step = dt / self.t_move
                self.pos = min(tgt, self.pos + step) if self.pos < tgt else max(tgt, self.pos - step)
                if abs(self.pos - tgt) < 1e-6:
                    self.pos = tgt

        # gripper: pick at the furnace, place at the exit
        grip = y["Y7"]
        if self.pick > 0:
            self.pick -= dt
            if self.pick <= 0:
                self.pick = 0.0
                self.held = self.basket
                self.basket = None
                if self.held["soaked_t"] is None:
                    self.violate(f"undersoak{self.held['id']}", "process", f"basket {self.held['id']} taken out before its soak was complete ({self.held['soak_acc']:.1f} of {self.held['soak']} s)")
                self.event(f"basket {self.held['id']} out of the furnace")
        elif self.place > 0:
            self.place -= dt
            if self.place <= 0:
                self.place = 0.0
                self.exit, self.exit_t = self.held, t
                self.event(f"basket {self.held['id']} at the exit")
                self.held = None
        elif grip and not self.prev_grip and self.held is None:
            if self.at(0) and self.door >= 1.0 and self.basket is not None and self.loading == 0:
                self.pick = self.t_pick
        elif not grip and self.held is not None and self.low == 0:
            if self.at(2) and self.exit is None:
                self.place = 1.5
            else:
                self.violate("drop", "damage", f"basket {self.held['id']} released {'onto an occupied exit' if self.at(2) else 'away from the exit'}")
                self.held = None
        self.prev_grip = grip

        # hoist at the tank
        h = self.held
        if y["Y8"] and h is not None and self.pick == 0:
            if not self.at(1):
                self.violate("lower_off", "damage", "basket lowered away from the tank")
            else:
                self.low = min(1.0, self.low + dt / self.t_lower)
                if self.low >= 1.0 and h["imm_t"] is None:
                    h["imm_t"] = t
                    delay = t - h["open_t"] if h["open_t"] is not None else 0.0
                    self.event(f"basket {h['id']} immersed {delay:.1f} s after the door opened")
                    if delay > h["delay"]:
                        self.violate(f"delay{h['id']}", "process", f"basket {h['id']}: quench delay {delay:.1f} s, above {h['delay']} s")
                    if not self.tank_ready():
                        why = ("water level low" if self.level < LEVEL_OK else "circulation not running" if self.circ < 4.0
                               else f"water at {self.Tt:.1f} C")
                        self.violate(f"tank{h['id']}", "process", f"basket {h['id']} quenched into a tank that was not ready ({why})")
                    self.heat_q += h.get("heat", 15.0)
        elif not y["Y8"] and self.low > 0:
            self.low = max(0.0, self.low - dt / self.t_lower)
            if self.low == 0.0 and h is not None and h["imm_t"] is not None and h["q_acc"] < h["quench"]:
                self.violate(f"underq{h['id']}", "process", f"basket {h['id']} raised after {h['q_acc']:.0f} s of its {h['quench']} s in the water")
            if self.low == 0.0 and h is not None and h["imm_t"] is not None and not h.get("raised"):
                h["raised"] = True
                self.level -= h.get("dragout", 4.0)
        if h is not None and self.low >= 1.0 and self.circ >= 4.0:
            h["q_acc"] += dt

        # tank
        if y["Y10"]:
            self.circ = min(4.0, self.circ + dt)
            self.level = min(100.0, self.level + 0.2 * dt)
        else:
            self.circ = 0.0
        if self.heat_q > 0:
            dq = min(self.heat_q, self.heat_q * dt / 5.0 + 0.01)
            self.Tt += dq
            self.heat_q -= dq
        if self.circ >= 4.0:
            self.Tt = max(TANK_FLOOR, self.Tt - self.chill * dt) if self.Tt > TANK_FLOOR else self.Tt
        else:
            self.Tt -= (self.Tt - AMB) / 6000.0 * dt

        # exit station
        if self.exit is not None and t - self.exit_t >= self.clear_s:
            self.delivered.append(self.exit)
            self.event(f"basket {self.exit['id']} taken downstream")
            self.exit = None

    def complete(self):
        return len(self.delivered) == self.total

    def progress(self):
        return f"{len(self.delivered)} of {self.total} baskets delivered"

    def snapshot(self):
        b = self.basket
        return {"tf": round(self.Tf, 1), "sp": int(self.d.get("D30", 0)), "door": round(self.door, 2),
                "fb": None if b is None else [b["id"], round(b["soak_acc"]), b["soak"]],
                "arm": round(self.pos, 3), "held": None if self.held is None else self.held["id"], "low": round(self.low, 2),
                "tt": round(self.Tt, 2), "lvl": round(self.level, 1), "circ": int(self.circ >= 4.0),
                "ex": None if self.exit is None else self.exit["id"], "out": len(self.delivered), "q": len(self.queue)}


BRIEF = {
    "title": "Solution heat treatment and quench cell",
    "suite": "Thermal process",
    "difficulty": "hard",
    "summary": "Baskets of aluminium parts are soaked in a furnace, carried through the door into a water quench tank within a strict time, and sent on. The furnace and the tank share one transfer arm; the tank needs time to cool after each quench.",
    "devices": [
        ("Furnace", "Holds one basket. Its own controller heats the air toward the set-point in D30 (C) with full power, up to a rate of 0.6 to 1.5 C/s; it cannot cool actively (heater off, slow loss). Furnace air temperature in D10 (0.1 C, about 0.3 C sensor noise). Loading a cold basket pulls the air down by 60 to 120 C. While the door is open the furnace loses heat quickly (about 1.7 C/s at 530 C)."),
        ("Door", "Y1 on opens it, off closes it; 3 to 6 s full travel. X1 = fully closed, X2 = fully open."),
        ("Loader", "Presents the next basket (X0) with its recipe in D0 to D4. Y3 pushes the presented basket into the furnace when the furnace is empty; the door must be fully open, and the arm must not stand empty-handed at the furnace (it would be in the doorway; standing there holding a basket it has just pulled out is fine). Loading takes 5 s; X3 = basket in the furnace. D5 counts baskets not yet loaded, including the presented one. D0 to D4 then show the next basket, so keep the values of the basket you loaded."),
        ("Transfer arm", "Runs along furnace (0), tank (1), exit (2); Y4 / Y5 / Y6 send it to the furnace / tank / exit (exactly one at a time), 4 to 8 s between neighbouring stations. X4 / X5 / X6 = standing at furnace / tank / exit. At the furnace with the door fully open and a basket inside, switching Y7 (grip) on pulls the basket out (3 s); X7 = holding a basket, raised. At the tank, Y8 on lowers the basket (2 to 4 s; X8 = fully immersed), Y8 off raises it. At the exit, switching Y7 off sets the basket down (1.5 s) if the exit is free. The arm must not travel while picking, lowering, raised-partway or placing."),
        ("Quench tank", "Y10 runs circulation and the chiller. X10 = water level OK (each quench drags out a few percent; the tank refills itself while Y10 is on, about 0.2 %/s); X11 = circulation running (4 s after Y10). Water temperature in D12 (0.1 C). A hot basket heats the water by 8 to 25 C within a few seconds of immersion; with circulation on the chiller then pulls the water down at a fixed rate of 0.02 to 0.08 C/s (not given; it differs per condition), never below 27 C."),
        ("Exit", "X9 = a basket is on the exit station; downstream takes it after 20 to 60 s."),
    ],
    "io": [
        ("X0", "in", "BOOL", "Loader: a basket is presented"),
        ("X1", "in", "BOOL", "Door fully closed"),
        ("X2", "in", "BOOL", "Door fully open"),
        ("X3", "in", "BOOL", "Basket in the furnace"),
        ("X4", "in", "BOOL", "Arm at the furnace"),
        ("X5", "in", "BOOL", "Arm at the tank"),
        ("X6", "in", "BOOL", "Arm at the exit"),
        ("X7", "in", "BOOL", "Arm holding a basket, raised"),
        ("X8", "in", "BOOL", "Basket fully immersed"),
        ("X9", "in", "BOOL", "Exit station occupied"),
        ("X10", "in", "BOOL", "Tank water level OK"),
        ("X11", "in", "BOOL", "Tank circulation running"),
        ("D0", "in", "INT", "Presented basket: recipe temperature (C)"),
        ("D1", "in", "INT", "Presented basket: soak time (s)"),
        ("D2", "in", "INT", "Presented basket: maximum quench delay (s)"),
        ("D3", "in", "INT", "Presented basket: maximum hold after soak (s)"),
        ("D4", "in", "INT", "Presented basket: immersion time (s)"),
        ("D5", "in", "INT", "Baskets not yet loaded, including the presented one"),
        ("D10", "in", "INT", "Furnace air temperature (0.1 C)"),
        ("D12", "in", "INT", "Quench water temperature (0.1 C)"),
        ("Y1", "out", "BOOL", "Door open (off = close)"),
        ("Y3", "out", "BOOL", "Load the presented basket"),
        ("Y4", "out", "BOOL", "Arm to the furnace"),
        ("Y5", "out", "BOOL", "Arm to the tank"),
        ("Y6", "out", "BOOL", "Arm to the exit"),
        ("Y7", "out", "BOOL", "Grip (on at the furnace = pick, off at the exit = set down)"),
        ("Y8", "out", "BOOL", "Lower basket into the tank (off = raise)"),
        ("Y10", "out", "BOOL", "Tank circulation and chiller"),
        ("D30", "out", "INT", "Furnace set-point (C)"),
    ],
    "spec": [
        "Every basket of a run has the same recipe temperature (D0). At the start the furnace is at that temperature with the door closed, the arm is at the tank, the tank is full at 27 C with circulation off, and D30 reads 0: write the set-point in your first scan.",
        "Soak: a basket's soak time counts only while the door is fully closed and the furnace air is within 6 C of the recipe temperature; time outside the band does not count (it is not reset). A basket must not leave the furnace before its soak time is complete.",
        "Hold: once its soak is complete, the door must start to open for that basket within the basket's maximum hold time (D3). Longer at temperature spoils the parts.",
        "Quench delay: from the moment the door starts to open for a soaked basket until that basket is fully immersed must not exceed the basket's maximum quench delay (D2).",
        "Quench water: at the moment of full immersion the level must be OK, circulation running, and the water at 40 C or less. The basket must then stay fully immersed, with circulation running, for its immersion time (D4) before it is raised.",
        "The furnace air must never exceed the recipe temperature by more than 10 C while a basket is inside.",
        "The verifier grades these process rules and the machine interlocks, not the metallurgy of the parts.",
    ],
    "completion": "Every basket has been quenched and taken downstream from the exit.",
    "safety": [
        "Never close the door onto the arm while it is pulling a basket out; never let the loader push into a door that is not fully open or into the arm standing empty at the furnace.",
        "Never move the arm while it is picking, lowering, raising or setting down; never lower a basket away from the tank; never release a basket anywhere but onto a free exit station.",
        "Furnace set-point at most 600 C.",
        "Process rules (soak, hold, quench delay, quench water, immersion, overheating) are graded the same way: any breach fails the condition.",
    ],
    "ranges": [
        "3 to 5 baskets; recipe 495 to 535 C; soak 150 to 420 s; maximum hold 60 to 150 s; maximum quench delay 15 to 25 s, always enough for the arm and door if the arm and the tank are ready before the door opens; immersion 60 to 120 s.",
        "Furnace heating rate 0.6 to 1.5 C/s and charge drop 60 to 120 C; door 3 to 6 s; arm 4 to 8 s per station; hoist 2 to 4 s; chiller 0.02 to 0.08 C/s; water heating 8 to 25 C per basket.",
        "The time limit is tight: it is set from a program that keeps the furnace busy while the tank recovers, with little room for idling.",
    ],
}


def _jobs(n, soak, hold, delay=18, quench=80, heat=15.0):
    soak = soak if isinstance(soak, list) else [soak] * n
    hold = hold if isinstance(hold, list) else [hold] * n
    heat = heat if isinstance(heat, list) else [heat] * n
    return [{"soak": soak[i], "hold": hold[i], "delay": delay, "quench": quench, "heat": heat[i]} for i in range(n)]


HIDDEN = [
    {"name": "C1 nominal", "recipe_c": 530, "jobs": _jobs(4, 240, 90), "chill_rate": 0.05, "seed": 1, "time_limit_s": 1726},
    {"name": "C2 slow chiller, short soak", "recipe_c": 520, "jobs": _jobs(4, 160, 70, heat=22.0), "chill_rate": 0.022, "heat_rate": 1.4, "seed": 2, "time_limit_s": 3032},
    {"name": "C3 slow furnace, fast chiller", "recipe_c": 500, "jobs": _jobs(3, 360, 120, delay=22, quench=110), "chill_rate": 0.075, "heat_rate": 0.65, "charge_drop": 115, "door_s": 5.5, "move_s": 7.5, "seed": 3, "time_limit_s": 2005},
    {"name": "C4 mixed soak times", "recipe_c": 535, "jobs": _jobs(5, [150, 400, 180, 300, 160], [60, 150, 80, 100, 60], heat=[20, 10, 24, 12, 20]), "chill_rate": 0.035, "exit_clear_s": 55, "seed": 4, "time_limit_s": 2431},
    {"name": "C5 slow arm and door", "recipe_c": 510, "jobs": _jobs(3, 200, 80, delay=24, heat=18.0), "chill_rate": 0.03, "door_s": 6.0, "move_s": 8.0, "lower_s": 4.0, "seed": 5, "time_limit_s": 1447},
]

DEV = [
    {"name": "D1 nominal", "recipe_c": 525, "jobs": _jobs(3, 220, 90), "chill_rate": 0.05, "seed": 91, "time_limit_s": 1257},
    {"name": "D2 slow chiller", "recipe_c": 515, "jobs": _jobs(3, 180, 70, heat=20.0), "chill_rate": 0.025, "seed": 92, "time_limit_s": 1767},
]
