"""THM-O01 Batch oven with a shared robot (Thermal process, control for THM-O02). Model: plcbench/batchoven.py."""
from plcbench.batchoven import BatchOven, brief


class BatchOvenControl(BatchOven):
    TASK_ID = "THM-O01"
    TAU_DOOR = 3000.0


BRIEF = brief("Opening the door barely cools the oven.",
              "Parts bake in a 4-slot batch oven, then cool on a rack. One robot loads, unloads and sends them on. Each part must spend a set time hot, but not too long.",
              "Batch oven with a shared robot", "medium")

HIDDEN = [
    {"name": "C1 six mixed", "parts": [1, 2, 3, 1, 2, 3], "seed": 1},
    {"name": "C2 eight, heavy first", "parts": [3, 3, 2, 1, 1, 2, 3, 1], "seed": 2},
    {"name": "C3 ten light", "parts": [1, 1, 2, 1, 1, 2, 1, 1, 2, 1], "seed": 3},
    {"name": "C4 twelve mixed", "parts": [2, 3, 1, 1, 3, 2, 2, 1, 3, 1, 2, 3], "seed": 4},
    {"name": "C5 seven heavy", "parts": [3, 2, 3, 3, 2, 3, 3], "seed": 5},
]

DEV = [
    {"name": "D1 four mixed", "parts": [1, 3, 2, 1], "seed": 91},
    {"name": "D2 seven", "parts": [2, 2, 3, 1, 3, 1, 2], "seed": 92},
]
