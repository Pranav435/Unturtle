#!/bin/zsh
# Runs the autopilot (-demo 1 -speed 30 -calSpeed 4) and saves a full-screen screenshot
# at each given second after launch. Usage: scripts/demo-shots.sh <outdir> [seconds...]
# Default seconds cover: consent, calibration, monitoring, level 1, level 2, level 3 + Why,
# break, back, confirmed toast, meeting, Today. Runs are serialised with a lock so two
# app instances never overlap on screen.
set -uo pipefail
zmodload zsh/datetime
OUT="${1:?usage: demo-shots.sh <outdir> [seconds...]}"; shift
TIMES=(${@:-1.0 4.0 12.0 17.0 21.0 28.0 30.5 33.0 37.5 39.0 42.0 45.5 48.0})
APP="${APP:-${0:A:h:h}/build/Build/Products/Debug/Unturtle.app}"
LOCK="${TMPDIR:-/tmp}/unturtle-demo-run.lock"
mkdir -p "$OUT"
until mkdir "$LOCK" 2>/dev/null; do sleep 1; done
trap 'rmdir "$LOCK" 2>/dev/null' EXIT
"$APP/Contents/MacOS/Unturtle" -demo 1 -speed 30 -calSpeed 4 -autopilot 1 > "$OUT/autopilot.txt" 2>&1 &
PID=$!
START=$EPOCHREALTIME
for t in $TIMES; do
  while (( EPOCHREALTIME - START < t )); do sleep 0.1; done
  screencapture -x "$OUT/t$(printf '%05.1f' $t).png"
done
wait $PID
echo "autopilot exit $?" >> "$OUT/autopilot.txt"
grep -E "MARK|AUTOPILOT|INFERENCE" "$OUT/autopilot.txt"
