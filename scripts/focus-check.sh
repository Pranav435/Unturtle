#!/bin/zsh
# Acceptance C: prompts at levels 1–3 must never take focus from the frontmost app.
# Brings TextEdit to the front once monitoring starts, then records the frontmost app at
# level 1, level 2, level 3 and with Why open. Prints PASS if TextEdit stayed in front.
set -uo pipefail
zmodload zsh/datetime
APP="${APP:-${0:A:h:h}/build/Build/Products/Debug/Unturtle.app}"
OUT="${1:-${TMPDIR:-/tmp}/unturtle-focus}"
LOCK="${TMPDIR:-/tmp}/unturtle-demo-run.lock"
mkdir -p "$OUT"
until mkdir "$LOCK" 2>/dev/null; do sleep 1; done
trap 'rmdir "$LOCK" 2>/dev/null' EXIT
print "Unturtle focus check: typing here should never be interrupted." > "$OUT/typing.txt"
"$APP/Contents/MacOS/Unturtle" -demo 1 -speed 30 -calSpeed 4 -autopilot 1 > "$OUT/autopilot.txt" 2>&1 &
PID=$!
START=$EPOCHREALTIME
front() { lsappinfo info "$(lsappinfo front)" | head -1 | sed -E 's/^"([^"]*)".*/\1/' }
at() { while (( EPOCHREALTIME - START < $1 )); do sleep 0.1; done }
at 8.5; open -a TextEdit "$OUT/typing.txt"; at 10; FAILS=0
for t in 16.5 20.5 28.0 29.5; do
  at $t; F=$(front); echo "t=$t frontmost=$F"
  [[ "$F" == "TextEdit" ]] || FAILS=$((FAILS+1))
  screencapture -x "$OUT/focus-t$t.png"
done
wait $PID; echo "autopilot exit $?"
osascript -e 'tell application "TextEdit" to quit saving no' >/dev/null 2>&1
(( FAILS == 0 )) && echo "FOCUS PASS" || echo "FOCUS FAIL ($FAILS)"
