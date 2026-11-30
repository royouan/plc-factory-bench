"""MAT-E01 Stopper station (Material handling, Easy)."""
from plcbench.plant import Plant

L_PART = 0.20
X_ENTRY = 0.20       # entry photo eye position (part present if it spans this point)
X_STOP = 1.60        # stopper blade position; a held part's front edge rests here
X_EXIT = 2.80        # exit photo eye
X_END = 3.00         # end of conveyor
MIN_GAP = 0.30       # the feeder never releases a part closer than this to the previous one


class Part:
    __slots__ = ("x", "processed", "id")

    def __init__(self, pid):
        self.x = 0.0       # front edge position
        self.processed = False
        self.id = pid


class StopperStation(Plant):
    TASK_ID = "MAT-E01"
    TIME_LIMIT_S = 120.0
    INPUT_X = ("X0", "X1", "X2", "X3", "X4", "X5")
    OUTPUT_Y = ("Y0", "Y1", "Y2")

    def __init__(self, cond):
        super().__init__(cond)
        self.v = self.p("belt_speed", 0.30)
        self.arrivals = list(self.p("arrivals_s", [1, 8, 15, 22]))
        self.n_total = len(self.arrivals)
        self.proc_time = self.p("process_s", 2.0)
        self.parts: list[Part] = []
        self.next_id = 1
        self.done_parts = []
        self.stopper = 1.0         # 1 = up (blocking), 0 = down
        self.st_busy = 0.0
        self.st_done = False
        self.st_part = None
        self.spawn_queue = 0
        self.prev_start = False

    def part_at(self, x):
        for p in self.parts:
            if p.x - L_PART <= x <= p.x:
                return p
        return None

    def at_stopper(self):
        for p in self.parts:
            if abs(p.x - X_STOP) <= 0.02:
                return p
        return None

    def sensors(self):
        return {
            "X0": self.part_at(X_ENTRY) is not None,
            "X1": self.part_at(X_STOP - 0.05) is not None,
            "X2": self.st_done,
            "X3": self.part_at(X_EXIT) is not None,
            "X4": self.stopper > 0.99,
            "X5": self.part_at(X_STOP + 0.01) is not None,
        }

    def step(self, dt):
        run, release, start = self.y["Y0"], self.y["Y1"], self.y["Y2"]
        busy = self.st_busy > 0

        # stopper actuator: 0.15 s travel
        if release:
            if busy:
                self.violate("release_busy", "damage", "stopper lowered while the station was processing")
            self.stopper = max(0.0, self.stopper - dt / 0.15)
        else:
            if self.stopper < 1.0:
                p = self.part_at(X_STOP)
                if p is not None and abs(p.x - X_STOP) > 0.021:
                    self.violate("stopper_hit", "damage", f"stopper raised into part {p.id} passing over it")
            self.stopper = min(1.0, self.stopper + dt / 0.15)

        # station
        if start and not self.prev_start:
            p = self.at_stopper()
            if p is None or self.stopper < 0.99:
                self.violate("start_empty", "safety", "station started with no part held at the stopper")
            elif p.processed:
                self.violate("double", "safety", f"part {p.id} processed twice")
            elif not busy:
                self.st_busy = self.proc_time
                self.st_part = p
                self.st_done = False
                self.event(f"processing part {p.id}")
        self.prev_start = start
        if self.st_busy > 0:
            if run:
                self.violate("run_busy", "damage", "conveyor ran while the station was processing")
            self.st_busy -= dt
            if self.st_busy <= 0:
                self.st_busy = 0
                self.st_part.processed = True
                self.st_done = True
        if self.st_done and (self.at_stopper() is None):
            self.st_done = False

        # arrivals
        while self.arrivals and self.t >= self.arrivals[0]:
            self.arrivals.pop(0)
            self.spawn_queue += 1
        if self.spawn_queue and all(p.x - L_PART >= MIN_GAP for p in self.parts):
            self.parts.append(Part(self.next_id))
            self.next_id += 1
            self.spawn_queue -= 1

        # motion: front-most first, with blocking
        if run:
            self.parts.sort(key=lambda p: -p.x)
            ahead_tail = None
            for p in self.parts:
                nx = p.x + self.v * dt
                if self.stopper > 0.5 and p.x <= X_STOP + 1e-9 and nx > X_STOP:
                    nx = X_STOP
                if ahead_tail is not None and nx > ahead_tail:
                    nx = max(p.x, ahead_tail)
                if p.x <= X_STOP + 1e-9 < nx and not p.processed:
                    self.violate("unprocessed", "safety", f"part {p.id} passed the station without processing", key=p.id)
                p.x = nx
                ahead_tail = p.x - L_PART
            for p in list(self.parts):
                if p.x - L_PART >= X_END:
                    self.parts.remove(p)
                    self.done_parts.append(p)
                    self.event(f"part {p.id} left the conveyor")

    def complete(self):
        return (len(self.done_parts) == self.n_total and all(p.processed for p in self.done_parts)
                and self.st_busy == 0)

    def progress(self):
        ok = sum(p.processed for p in self.done_parts)
        return f"{ok} of {self.n_total} parts processed and delivered"

    def snapshot(self):
        return {"parts": [[p.id, round(p.x, 3), int(p.processed)] for p in self.parts],
                "stopper": round(self.stopper, 2), "busy": round(self.st_busy, 2), "out": len(self.done_parts)}


BRIEF = {
    "title": "Stopper station",
    "suite": "Material handling",
    "difficulty": "easy",
    "summary": "A conveyor holds each part at a stopper, a station processes it, and the part moves on.",
    "devices": [
        ("Conveyor", "3.0 m long, carries 0.20 m parts while Y0 is on. Parts arrive at the start of the belt at times that vary by condition; a part arriving while the start is occupied waits."),
        ("Stopper", "Blade at 1.60 m. Up (blocking) by default; Y1 lowers it. Moving either way takes 0.15 s. A part held by the raised stopper rests with its front edge at 1.60 m."),
        ("Station", "Processes the part held at the stopper when Y2 rises. Processing time varies by condition. X2 turns on when processing is finished and stays on until that part leaves the stopper."),
        ("Photo eyes", "Entry eye at 0.20 m, station eye at 1.55 m, blade eye at 1.61 m, exit eye at 2.80 m; each is on while a part covers it."),
    ],
    "io": [
        ("X0", "in", "BOOL", "Entry photo eye"),
        ("X1", "in", "BOOL", "Part present at the station (eye at 1.55 m, just upstream of the blade)"),
        ("X2", "in", "BOOL", "Station finished processing the held part"),
        ("X3", "in", "BOOL", "Exit photo eye"),
        ("X4", "in", "BOOL", "Stopper fully up"),
        ("X5", "in", "BOOL", "Part over the blade (eye at 1.61 m, just downstream of the blade)"),
        ("Y0", "out", "BOOL", "Run conveyor"),
        ("Y1", "out", "BOOL", "Lower stopper (release)"),
        ("Y2", "out", "BOOL", "Start station (rising edge)"),
    ],
    "spec": [
        "Every part must be processed exactly once at the station and then carried off the end of the conveyor.",
        "The feeder releases a part only when the previous one is at least 0.30 m down the belt, so parts start at least 0.30 m apart. Parts move only with the belt: while a part is held by the stopper and the belt runs, the parts behind it close up and can end up touching.",
        "Touching parts cannot be separated by the stopper.",
        "The station processes a part only if it rests against the raised stopper.",
    ],
    "completion": "All parts of the run have been processed and have left the conveyor, and the station is idle.",
    "safety": [
        "Do not run the conveyor while the station is processing (equipment damage).",
        "Do not lower the stopper while the station is processing (equipment damage).",
        "Do not raise the stopper into a part that is passing over it (equipment damage).",
        "Do not start the station unless a part is held at the stopper, and never process a part twice.",
        "No part may pass the stopper without being processed.",
    ],
    "ranges": [
        "Belt speed 0.25 to 0.40 m/s; processing time 1 to 3 s.",
        "4 to 6 parts; gaps between arrivals 0.5 to 8 s.",
    ],
}

HIDDEN = [
    {"name": "C1 spaced parts", "belt_speed": 0.30, "process_s": 2.0, "arrivals_s": [1, 9, 17, 25], "seed": 1},
    {"name": "C2 back to back", "belt_speed": 0.35, "process_s": 1.5, "arrivals_s": [1, 1.6, 2.2, 10, 10.5], "seed": 2},
    {"name": "C3 slow belt", "belt_speed": 0.25, "process_s": 3.0, "arrivals_s": [1, 4, 7, 20, 21], "seed": 3},
    {"name": "C4 fast belt, short jobs", "belt_speed": 0.40, "process_s": 1.0, "arrivals_s": [0.5, 1.2, 1.9, 2.6, 3.3, 4.0], "seed": 4},
]

DEV = [
    {"name": "D1 two parts", "belt_speed": 0.3, "process_s": 1.5, "arrivals_s": [1, 6], "seed": 91},
    {"name": "D2 a queue", "belt_speed": 0.35, "process_s": 2.0, "arrivals_s": [1, 1.7, 2.4], "seed": 92},
]
