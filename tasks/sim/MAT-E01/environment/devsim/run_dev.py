"""Run a Structured Text program against this task's development conditions."""
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from plcbench.verify import main  # noqa: E402

prog = sys.argv[1] if len(sys.argv) > 1 else "/app/program.st"
main([str(HERE / "task.py"), prog, "--set", "dev"])
