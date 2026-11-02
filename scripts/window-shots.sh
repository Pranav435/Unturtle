#!/bin/zsh
# Like demo-shots.sh, but captures each Unturtle window separately (screencapture -l), which
# works even when the display is covered (screensaver, other full-screen apps).
# Usage: scripts/window-shots.sh <outdir> [seconds...]
# EXTRA_ARGS adds launch arguments, e.g. EXTRA_ARGS="-NSRequiresAquaSystemAppearance YES -edgeGlow 1".
set -uo pipefail
zmodload zsh/datetime
OUT="${1:?usage: window-shots.sh <outdir> [seconds...]}"; shift
TIMES=(${@:-1.0 4.0 12.0 17.0 21.0 28.0 30.5 33.0 37.5 39.0 42.0 45.5 48.0})
APP="${APP:-${0:A:h:h}/build/Build/Products/Debug/Unturtle.app}"
LOCK="${TMPDIR:-/tmp}/unturtle-demo-run.lock"
LISTER="${TMPDIR:-/tmp}/unturtle-appwindows"
[[ -x "$LISTER" ]] || swiftc -O "${0:A:h}/tools/appwindows.swift" -o "$LISTER"
mkdir -p "$OUT"
until mkdir "$LOCK" 2>/dev/null; do sleep 1; done
trap 'rmdir "$LOCK" 2>/dev/null' EXIT
"$APP/Contents/MacOS/Unturtle" -demo 1 -speed 30 -calSpeed 4 -autopilot 1 ${=EXTRA_ARGS:-} > "$OUT/autopilot.txt" 2>&1 &
PID=$!
START=$EPOCHREALTIME
for t in $TIMES; do
  while (( EPOCHREALTIME - START < t )); do sleep 0.1; done
  T=$(printf '%05.1f' $t)
  "$LISTER" | while read -r id size name; do
    screencapture -x -o -l "$id" "$OUT/t$T-w$id-$size.png" 2>/dev/null && echo "t=$T window $id $size ${name:-}" >> "$OUT/index.txt"
  done
done
wait $PID
echo "autopilot exit $?" >> "$OUT/autopilot.txt"
grep -E "MARK|AUTOPILOT|INFERENCE" "$OUT/autopilot.txt"
