#!/usr/bin/env python3
"""Claude Code statusline: a 'sitting timer' that nudges you to move.

Renders one line in the TUI showing how long you've been continuously sitting,
escalating in color the longer it's been. It auto-resets when you step away:
if the statusline hasn't refreshed for IDLE_RESET, you clearly got up, so the
timer starts fresh. No 'I exercised' button needed — moving IS the reset.

Wired via ~/.claude/settings.json:
    "statusLine": {"type": "command", "command": "python3 ~/.claude/statusline-exercise.py"}
"""

import json
import os
import sys
import time

STATE = os.path.expanduser("~/.claude/.exercise_state")
IDLE_RESET = 15 * 60  # away this long => you moved => reset the sitting timer

# Read the JSON Claude Code sends on stdin (session/model/dir). Never fail on it.
try:
    data = json.load(sys.stdin)
except Exception:
    data = {}

now = int(time.time())
start = last = now
try:
    with open(STATE) as f:
        s, l = f.read().split()
        start, last = int(s), int(l)
    if now - last > IDLE_RESET:  # stepped away -> fresh start
        start = now
except Exception:
    pass  # first run / corrupt state -> start = now

try:
    with open(STATE, "w") as f:
        f.write(f"{start} {now}")
except Exception:
    pass

mins = (now - start) // 60

tips = [
    "roll your shoulders",
    "stand & reach up",
    "10 squats",
    "walk to the kitchen",
    "look 20ft away for 20s",
    "neck rolls",
    "refill your water",
]
tip = tips[(now // 60) % len(tips)]

# Escalate by how long you've been sitting.
if mins < 30:
    icon, color, msg = "🟢", "2", ""                       # dim, all good
elif mins < 45:
    icon, color, msg = "🟡", "33", f" · {tip}"             # yellow, gentle
elif mins < 60:
    icon, color, msg = "🟠", "33", " · stand up & stretch"  # orange
else:
    icon, color, msg = "🔴", "1;31", f" · GO MOVE — {tip}"  # bold red, urgent

# Keep the useful default-statusline info (model + project dir) so we lose nothing.
model = (data.get("model") or {}).get("display_name", "")
cwd = (data.get("workspace") or {}).get("current_dir") or data.get("cwd", "")
base = os.path.basename(cwd.rstrip("/")) if cwd else ""
ctx = "  ".join(x for x in (model, base) if x)
prefix = f"\033[2m{ctx}\033[0m  " if ctx else ""

sys.stdout.write(f"{prefix}\033[{color}m{icon} sitting {mins}m{msg}\033[0m")
