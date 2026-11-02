#!/bin/zsh
# Builds Unturtle and leaves the app at build/Build/Products/<Config>/Unturtle.app.
#
# Why the mirror: inside ~/Documents (iCloud-coordinated), xcodebuild can block forever in
# NSFileCoordinator before it reads the project (seen on this Mac when run from an agent
# sandbox). Building from a mirror outside ~/Documents avoids the coordinated read.
# Set UNTURTLE_BUILD_IN_PLACE=1 to build in place instead.
set -euo pipefail
CONFIG="${1:-Debug}"
ROOT="${0:A:h:h}"
cd "$ROOT"
xcodegen generate --quiet
if [[ "${UNTURTLE_BUILD_IN_PLACE:-0}" == "1" ]]; then
  xcodebuild -project Unturtle.xcodeproj -scheme Unturtle -configuration "$CONFIG" -derivedDataPath build build
  exit 0
fi
MIRROR="${TMPDIR:-/tmp}/unturtle-build-mirror"
mkdir -p "$MIRROR"
rsync -a --delete --exclude build --exclude .git --exclude .build --exclude dist "$ROOT/" "$MIRROR/"
(cd "$MIRROR" && xcodebuild -project Unturtle.xcodeproj -scheme Unturtle -configuration "$CONFIG" -derivedDataPath build build)
mkdir -p "build/Build/Products/$CONFIG"
rm -rf "build/Build/Products/$CONFIG/Unturtle.app"
ditto "$MIRROR/build/Build/Products/$CONFIG/Unturtle.app" "build/Build/Products/$CONFIG/Unturtle.app"
echo "App: $ROOT/build/Build/Products/$CONFIG/Unturtle.app"
