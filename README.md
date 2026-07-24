# claude-code-move-reminder

A tiny [Claude Code](https://claude.com/claude-code) add-in that reminds you to get up and move
during long coding sessions — right in the TUI, plus a real macOS banner when you've been sitting
too long.

Two parts, both plain scripts you can read and tweak:

- **A statusline** — an ambient "sitting timer" that escalates in colour the longer you stay put.
- **A Stop hook** — pops a native macOS notification once you cross a threshold, and again every
  so often until you get up.

The nice bit: **moving is the reset.** If you step away, the statusline stops refreshing; next time
it runs it sees the gap and starts the timer over. No "I exercised" button to click.

![The statusline escalating through green/yellow/orange/red, and the move-reminder banner](preview.svg)

## What it looks like

The statusline, escalating by how long you've been sitting:

| Sitting time | Statusline |
|---|---|
| < 30 min | 🟢 `Opus 4.8  my-project  sitting 12m` (dim) |
| 30–45 min | 🟡 `sitting 38m · roll your shoulders` |
| 45–60 min | 🟠 `sitting 52m · stand up & stretch` |
| 60+ min | 🔴 **`sitting 75m · GO MOVE — 10 squats`** (bold red) |

And the banner (fires from the Stop hook once you pass the threshold):

> **Claude Code · time to move**
> 🏃 You've been sitting 55m — take a 2-minute walk.

## Install

Requires `python3` (for the statusline) and a desktop notifier for the banner: `osascript`
(built into macOS), `notify-send` (Linux), or `terminal-notifier`. The hook auto-detects
whichever is present.

1. **Copy the scripts** into your Claude Code config dir:

   ```bash
   cp statusline-exercise.py exercise-notify.sh ~/.claude/
   chmod +x ~/.claude/exercise-notify.sh
   ```

2. **Merge these keys** into `~/.claude/settings.json` (see `settings.example.json`):

   ```json
   {
     "statusLine": {
       "type": "command",
       "command": "python3 ~/.claude/statusline-exercise.py"
     },
     "hooks": {
       "Stop": [
         { "hooks": [ { "type": "command", "command": "bash ~/.claude/exercise-notify.sh" } ] }
       ]
     }
   }
   ```

3. **Restart Claude Code.** Hooks and the statusline load at session start.

If the banner never shows, it's macOS permissions: **System Settings → Notifications →** your
terminal app (Terminal / iTerm / VS Code) → **Allow Notifications**.

## Tuning

No code edits needed — the hook reads env vars:

```bash
EXERCISE_NOTIFY_AFTER=25   # minutes sitting before the first nudge (default 50)
EXERCISE_REMIND_EVERY=10   # minutes between repeat nudges       (default 20)
```

For a Pomodoro rhythm, set them to `25` / `5`. The statusline's colour thresholds (30/45/60) are
three numbers near the top of `statusline-exercise.py`.

## How it works

Both scripts share one state file, `~/.claude/.exercise_state`, holding `start last` timestamps:

- The **statusline** updates `last` on every render and, if the gap since the previous render
  exceeds 15 min (you stepped away), resets `start` to now.
- The **hook** reads `start` to know how long you've been sitting, and throttles repeat banners via
  `~/.claude/.exercise_notified`.

Because the statusline only refreshes while Claude Code is active, the timer naturally tracks
*continuous* sitting, and idling away from the keyboard resets it.

## Notes & limits

- **Banner** works on macOS (`osascript`), Linux (`notify-send`), or via `terminal-notifier`;
  the hook auto-detects. The statusline itself works anywhere Claude Code runs.
- The hook fires on Claude Code's **Stop** event (when a response finishes), so it nudges during
  active sessions — it's not a background daemon.

## License

MIT — see [LICENSE](LICENSE).
