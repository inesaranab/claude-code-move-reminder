#!/usr/bin/env bash
# Claude Code Stop hook — pops a desktop banner when you've been sitting too long.
#
# Reads the same sitting timer the statusline maintains (~/.claude/.exercise_state),
# so "how long you've been sitting" is consistent between the two. Fires a real
# notification once you pass NOTIFY_AFTER, then re-nudges every REMIND_EVERY until
# you get up (stepping away resets the timer via the statusline, which stops these).
#
# Cross-platform: uses osascript (macOS), notify-send (Linux), or terminal-notifier.
#
# Tune without editing the script:
#   EXERCISE_NOTIFY_AFTER=25 EXERCISE_REMIND_EVERY=10   (Pomodoro-ish)

STATE="$HOME/.claude/.exercise_state"
NOTIFIED="$HOME/.claude/.exercise_notified"
NOTIFY_AFTER=${EXERCISE_NOTIFY_AFTER:-50}   # minutes sitting before the first nudge
REMIND_EVERY=${EXERCISE_REMIND_EVERY:-20}   # minutes between repeat nudges

now=$(date +%s)

# How long have we been sitting? (start timestamp is the statusline's first field.)
start=$now
if [ -f "$STATE" ]; then
  read -r s _ <"$STATE" 2>/dev/null
  case "$s" in '' | *[!0-9]*) s=$now ;; esac
  start=$s
fi
mins=$(((now - start) / 60))
[ "$mins" -lt "$NOTIFY_AFTER" ] && exit 0

# Throttle: don't nag more than once per REMIND_EVERY minutes.
last=0
if [ -f "$NOTIFIED" ]; then
  read -r last <"$NOTIFIED" 2>/dev/null
  case "$last" in '' | *[!0-9]*) last=0 ;; esac
fi
[ $(((now - last) / 60)) -lt "$REMIND_EVERY" ] && exit 0
echo "$now" >"$NOTIFIED"

tips=("stand up and stretch" "take a 2-minute walk" "do 10 squats" \
  "roll your shoulders & look far away")
tip=${tips[$(((now / 60) % ${#tips[@]}))]}

title="Claude Code · time to move"
msg="🏃 You've been sitting ${mins}m — ${tip}."

# Fire on whatever notifier this OS has.
if command -v osascript >/dev/null 2>&1; then
  osascript -e "display notification \"$msg\" with title \"$title\" sound name \"Ping\"" \
    >/dev/null 2>&1
elif command -v notify-send >/dev/null 2>&1; then
  notify-send "$title" "$msg" >/dev/null 2>&1
elif command -v terminal-notifier >/dev/null 2>&1; then
  terminal-notifier -title "$title" -message "$msg" >/dev/null 2>&1
fi
exit 0
