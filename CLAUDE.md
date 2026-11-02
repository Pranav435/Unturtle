# Unturtle (macOS)

Posture-drift nudges from the webcam, all on device. Vocabulary: `GLOSSARY.md`. Scope: `DECISIONS.md`. Why: `docs/adr/`. History and deviations: `BUILD_LOG.md`.

## Commands

- Build: `./scripts/build.sh [Debug|Release]`. It builds from a mirror in `$TMPDIR` because `xcodebuild` blocks in `NSFileCoordinator` inside `~/Documents`. Parallel builds: set `UNTURTLE_MIRROR`; in place: `UNTURTLE_BUILD_IN_PLACE=1`.
- Test: `cd Packages/UnturtleCore && swift test` (69 tests, 4 compare against the JS prototype's golden output).
- Gate: `build/Build/Products/Debug/Unturtle.app/Contents/MacOS/Unturtle -demo 1 -speed 30 -calSpeed 4 -autopilot 1` prints every `MARK` in order and exits 0. Run it hands-off; a keypress confirms the Break panel.
- Open the app with `open` (real camera); a terminal launch makes macOS attribute the camera to the terminal.

## Seam

`Packages/UnturtleCore` has no UI and no AVFoundation. Only a `Sendable` `Landmarks` value crosses from Capture to Core; pixel buffers stay on the capture queue. `Session` is the deep module: feed it `Features` (from `FeatureExtractor.features(landmarks)`) and time through `tick`, user choices through `perform`, and render the `SessionEffect`s it returns. `AppModel` adapts `Session` to the app (camera, timers, panels) and is the view API; views read `AppModel`, never Core internals.

## Privacy invariants

Each is a hard guardrail.

- Entitlements are exactly `app-sandbox` and `device.camera`.
- Network APIs (`URLSession`, `Network`, sockets) stay out of the tree.
- `HistoryStore` is the only writer of files; everything else uses `UserDefaults`.
- The preview slot fills only while the main window is visible, and the next frame overwrites it.
- Levels 1–3 are non-activating panels; only the Break panel may take key focus.
- UI copy comes from `Copy.swift`; no posture score, no health-outcome claims.
