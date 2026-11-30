"""THM-C02 Thick laminate cure without a cure-modelling service (Thermal process, Hard). Model: plcbench/curecell.py.
Same cell and conditions as THM-C01; the program gets only the thermocouples and the published kinetics."""
from plcbench.curecell import SPEC_COMMON, LaminateCure


class LaminateCureNoService(LaminateCure):
    TASK_ID = "THM-C02"
    PREDICTOR = False


BRIEF = {
    "title": "Thick laminate cure",
    "suite": "Thermal process",
    "difficulty": "hard",
    "scan_s": 1.0,
    "summary": "A thick carbon/epoxy laminate cures in an autoclave. The resin releases heat as it cures, so moving on to the high-temperature step too early overheats the inside of the part minutes later, while holding too long wastes hours. The PLC chooses the oven programme step and when to change it, from the thermocouples alone.",
    "devices": [
        ("Autoclave", "Air temperature in D10 (0.1 C). The autoclave's own controller runs the programme step selected in D30 (see the spec); the PLC never sets heater power."),
        ("Laminate", "A flat carbon/epoxy laminate; its thickness in mm is in D13 (20 to 65 mm). Thermocouples: D11 on the surface, D12 at the mid-plane (0.1 C, about 0.2 C noise)."),
    ],
    "io": [
        ("X0", "in", "BOOL", "Part loaded, bag under vacuum (cycle may start)"),
        ("D10", "in", "INT", "Autoclave air temperature (0.1 C)"),
        ("D11", "in", "INT", "Surface thermocouple (0.1 C)"),
        ("D12", "in", "INT", "Mid-plane thermocouple (0.1 C)"),
        ("D13", "in", "INT", "Laminate thickness (mm)"),
        ("D14", "in", "INT", "Programme step running"),
        ("D30", "out", "INT", "Programme step command"),
    ],
    "spec": SPEC_COMMON,
    "completion": "The cure has been ended (step 9) with every layer cured to at least 0.90 and the part never above 200 C.",
    "safety": [
        "Part never above 200 C anywhere (exotherm limit; graded as a process violation).",
        "Every layer cured to at least 0.90 when the cure is ended.",
        "Only approved programme step changes.",
    ],
    "ranges": [
        "Thickness 20 to 65 mm (given); heat transfer coefficient 40 to 120 W/(m2 K) and initial degree of cure 0 to 0.06 (not given).",
        "Pass: the completion condition with no violation within 10 h. The efficiency target (the same as THM-C01's) is reported per condition and does not decide the pass.",
    ],
}

HIDDEN = [
    {"name": "C1 50 mm, nominal", "thickness_mm": 50, "h": 80, "a0": 0.0, "model_h_err": 0.10, "efficient_limit_s": 13070, "seed": 1},
    {"name": "C2 25 mm, well coupled", "thickness_mm": 25, "h": 120, "a0": 0.03, "model_h_err": -0.10, "efficient_limit_s": 10310, "seed": 2},
    {"name": "C3 65 mm, poorly coupled", "thickness_mm": 65, "h": 40, "a0": 0.0, "model_h_err": 0.15, "efficient_limit_s": 15060, "seed": 3},
    {"name": "C4 40 mm, aged prepreg", "thickness_mm": 40, "h": 60, "a0": 0.06, "model_h_err": -0.15, "efficient_limit_s": 12300, "seed": 4},
    {"name": "C5 60 mm, well coupled", "thickness_mm": 60, "h": 110, "a0": 0.02, "model_h_err": 0.05, "efficient_limit_s": 14910, "seed": 5},
]

DEV = [
    {"name": "D1 35 mm", "thickness_mm": 35, "h": 70, "a0": 0.01, "model_h_err": 0.08, "efficient_limit_s": 10300, "seed": 91},
    {"name": "D2 55 mm, poorly coupled", "thickness_mm": 55, "h": 45, "a0": 0.0, "model_h_err": -0.12, "efficient_limit_s": 16130, "seed": 92},
]
