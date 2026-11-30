"""THM-O02 Batch oven with a shared robot, door losses (Thermal process, Hard). Model: plcbench/batchoven.py; conditions are the same as THM-O01."""
from plcbench.batchoven import BatchOven, brief


class BatchOvenDoor(BatchOven):
    TASK_ID = "THM-O02"
    TAU_DOOR = 60.0


BRIEF = brief("While the door is open the oven loses heat fast: the air falls toward room temperature with a time constant of about 60 s (roughly 3 C/s at 205 C) and the controller then heats it back at up to 0.6 C/s.",
              "Parts bake in a 4-slot batch oven, then cool on a rack. One robot loads, unloads and sends them on. Every opening of the door cools the oven and every part inside it, so the parts bake at different speeds depending on how the door was used.",
              "Batch oven with a shared robot and door losses", "hard")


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
