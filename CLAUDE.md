# Unturtle (macOS)

Posture nudges from the webcam (head drop, leaning in, sinking, side lean), all on device. Vocabulary: `GLOSSARY.md`. Scope: `DECISIONS.md`. Why: `docs/adr/`. History and deviations: `BUILD_LOG.md`.

## Commands

- Build: `./scripts/build.sh [Debug|Release]`. It builds from a mirror in `$TMPDIR` because `xcodebuild` blocks in `NSFileCoordinator` inside `~/Documents`. Parallel builds: set `UNTURTLE_MIRROR`; in place: `UNTURTLE_BUILD_IN_PLACE=1`.
- Test: `cd Packages/UnturtleCore && swift test` (107 tests, about 100 s; the replay suite runs every synthetic scene).
- Replay: `cd Packages/UnturtleCore && swift run -c release unturtle-replay --clip ../../../4_Prototype/assets/demo-camera.mp4` prints, per scene, slouches caught, seconds to detect and false prompts, then the stock clip through Vision; exits 0 on pass. Run it after touching any threshold.
- Gate: `build/Build/Products/Debug/Unturtle.app/Contents/MacOS/Unturtle -demo 1 -speed 30 -calSpeed 4 -autopilot 1` prints every `MARK` in order and exits 0. Run it hands-off; a keypress confirms the Break panel.
- Open the app with `open` (real camera); a terminal launch makes macOS attribute the camera to the terminal.

## Seam

`Packages/UnturtleCore` has no UI and no AVFoundation. Only `Sendable` values cross from Capture to Core: `PoseFrame` (every person's `Landmarks`, every `FaceBox`) and `BackgroundCheck` (a number). Pixel buffers stay on the capture queue. `Session` is the deep module: feed it the frames and checks `CapturePipeline.drain()` returns plus time through `tick`, user choices through `perform`, and render the `SessionEffect`s it returns. Inside, the order is `SubjectTracker` → `PoseSmoother` → `GeometryReader` → `PostureDetector` (`PostureMeter` per frame) → `InterventionPolicy`. `AppModel` adapts `Session` to the app (camera, timers, panels) and is the view API; views read `AppModel`, never Core internals. `UnturtleReplay` and `unturtle-replay` are dev tools in the same package; the app doesn't link them (the CLI's `PoseEstimator.swift` is a symlink to the app's).

## Privacy invariants

Each is a hard guardrail.

- Entitlements are exactly `app-sandbox` and `device.camera`.
- Network APIs (`URLSession`, `Network`, sockets) stay out of the tree.
- `HistoryStore` is the only writer of files; everything else uses `UserDefaults`.
- The preview slot fills only while the main window is visible, and the next frame overwrites it.
- The background check's 160×120 grey thumbnail stays in `CapturePipeline`'s memory, is never written or shown, and is dropped on stop (ADR 0006).
- No face recognition or identity data: the user is tracked by Seat spot (ADR 0005).
- Levels 1–3 are non-activating panels; only the Break panel may take key focus.
- UI copy comes from `Copy.swift`; no posture score, no health-outcome claims.
