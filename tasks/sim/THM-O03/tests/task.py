"""THM-O03 Batch oven with door losses and unknown part time constants (Thermal process, Hard).
Model: plcbench/batchoven.py. Same cell and part sequences as THM-O02, but every part time constant (oven and
rack) is scaled by a factor that differs per condition and is not given; the run's first part carries a
trailing thermocouple."""
from copy import deepcopy

from plcbench.batchoven import BatchOven, brief


class BatchOvenUnknownLag(BatchOven):
    TASK_ID = "THM-O03"
    TAU_DOOR = 60.0


BRIEF = brief("While the door is open the oven loses heat fast: the air falls toward room temperature with a time constant of about 60 s (roughly 3 C/s at 205 C) and the controller then heats it back at up to 0.6 C/s.",
              "Parts bake in a 4-slot batch oven, then cool on a rack. One robot loads, unloads and sends them on. Every opening of the door cools the oven and the parts inside it, and how fast the parts follow the oven air depends on the day's load and fan setting, which the program is not told.",
              "Batch oven with door losses and unknown part lag", "hard")
BRIEF["devices"] = [d for d in BRIEF["devices"]]
for i, (n, d) in enumerate(BRIEF["devices"]):
    if n == "Parts":
        BRIEF["devices"][i] = (n, "Three part types (D0 of the waiting part: 1, 2 or 3). A part enters at 25 C and its temperature follows the oven air as a first-order lag. The nominal time constants are 150 s (type 1), 250 s (type 2) and 400 s (type 3), but on a given run all of them, and the rack cooling too, are scaled by one common factor between 0.8 and 1.25 that is not given. The part temperature inside the oven is not measured, except as below.")
BRIEF["devices"].insert(2, ("First-article thermocouple", "The first part of every run carries a trailing thermocouple: while that part is in the oven, D11 shows its temperature (0.1 C, about 0.3 C noise); otherwise D11 reads 0."))
BRIEF["io"].insert(BRIEF["io"].index(("D10", "in", "INT", "Oven air temperature (0.1 C)")) + 1,
                   ("D11", "in", "INT", "First-article thermocouple (0.1 C; 0 when that part is not in the oven)"))
BRIEF["ranges"] = ["6 to 12 parts of the three types in any order.",
                   "Common time-constant factor 0.8 to 1.25 (not given).",
                   "Time limit 2 h, enough for any sensible schedule; the pass is decided by the process rules."]

_K = [1.2, 0.82, 1.0, 1.25, 0.88]
HIDDEN = [dict(c, tau_scale=k, first_article_tc=True) for c, k in zip(deepcopy([
    {"name": "C1 six mixed", "parts": [1, 2, 3, 1, 2, 3], "seed": 1},
    {"name": "C2 eight, heavy first", "parts": [3, 3, 2, 1, 1, 2, 3, 1], "seed": 2},
    {"name": "C3 ten light", "parts": [1, 1, 2, 1, 1, 2, 1, 1, 2, 1], "seed": 3},
    {"name": "C4 twelve mixed", "parts": [2, 3, 1, 1, 3, 2, 2, 1, 3, 1, 2, 3], "seed": 4},
    {"name": "C5 seven heavy", "parts": [3, 2, 3, 3, 2, 3, 3], "seed": 5}]), _K)]
DEV = [
    {"name": "D1 four mixed", "parts": [1, 3, 2, 1], "seed": 91, "tau_scale": 1.15, "first_article_tc": True},
    {"name": "D2 seven", "parts": [2, 2, 3, 1, 3, 1, 2], "seed": 92, "tau_scale": 0.85, "first_article_tc": True},
]
