"""Task registry: public tasks in plcbench/tasks, private tasks in private/tasks when that folder exists."""
from __future__ import annotations

import importlib.util
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PUBLIC_DIR = Path(__file__).resolve().parent / "tasks"
PRIVATE_DIR = ROOT / "private" / "tasks"


def _load(path: Path):
    name = f"plcbench_task_{path.stem}"
    if name in sys.modules:
        return sys.modules[name]
    spec = importlib.util.spec_from_file_location(name, path)
    mod = importlib.util.module_from_spec(spec)
    sys.modules[name] = mod
    spec.loader.exec_module(mod)
    return mod


def plant_class(mod):
    for v in vars(mod).values():
        if isinstance(v, type) and getattr(v, "TASK_ID", "") and v.__module__ == mod.__name__:
            return v
    raise LookupError(f"no plant class in {mod.__name__}")


def all_tasks(include_private=True) -> dict:
    out = {}
    dirs = [(PUBLIC_DIR, "public")] + ([(PRIVATE_DIR, "private")] if include_private and PRIVATE_DIR.exists() else [])
    for d, vis in dirs:
        for f in sorted(d.glob("*.py")):
            if f.name.startswith("_"):
                continue
            mod = _load(f)
            cls = plant_class(mod)
            out[cls.TASK_ID] = {"id": cls.TASK_ID, "module": mod, "plant": cls, "path": f, "visibility": vis,
                                "brief": mod.BRIEF, "hidden": mod.HIDDEN, "dev": mod.DEV}
    return out


def load_task_file(path: str):
    mod = _load(Path(path))
    return mod, plant_class(mod)
