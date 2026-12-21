"""Start MinTimer when the portable MinTimer.exe launches.

MinTimer.exe is the signed pythonw.exe from the embeddable Python package,
renamed but otherwise untouched, so Smart App Control still trusts it.
It runs no script of its own: Python imports this module at startup.
"""

import os
from pathlib import Path
import sys

if Path(sys.executable).stem.lower() == "mintimer":
    # Tcl/Tk's script libraries sit in runtime\tcl, not where _tkinter looks by default.
    tcl = Path(__file__).resolve().parents[1] / "tcl"
    os.environ["TCL_LIBRARY"] = str(tcl / "tcl8.6")
    os.environ["TK_LIBRARY"] = str(tcl / "tk8.6")
    try:
        from mintimer_python.window import main

        main()
    finally:
        # With no script to run, Python would otherwise go on to read stdin.
        os._exit(0)
