# Unturtle (macOS)

Posture nudges from the webcam (head drop, leaning in, sinking, side lean), a guided full-screen Break room, and a Sitting clock, all on device. Vocabulary: `GLOSSARY.md`. Scope: `DECISIONS.md` (each phase overrides earlier ones). Design: `docs/phase3-design.md`. Why: `docs/adr/`. History and deviations: `BUILD_LOG.md`.

## Commands

- Build: `./scripts/build.sh [Debug|Release]`. It builds from a mirror in `$TMPDIR` because `xcodebuild` blocks in `NSFileCoordinator` inside `~/Documents`. Parallel builds: set `UNTURTLE_MIRROR`; in place: `UNTURTLE_BUILD_IN_PLACE=1`.
- Test: `cd Packages/UnturtleCore && swift test` (about 200 tests, 2–4 min; the replay suite runs every synthetic scene). Agents in parallel: pass `--scratch-path "$TMPDIR/<name>"`.
- Replay: `cd Packages/UnturtleCore && swift run -c release unturtle-replay --clip ../../../4_Prototype/assets/demo-camera.mp4` prints, per scene, slouches caught, seconds to detect and false prompts, then the stock clip through Vision; exits 0 on pass. Run it after touching any threshold. `--moves Fixtures/moves` also runs the Break room's move checks on Vision output from stock stretching clips (44 labelled spans, `docs/research/stock-clips-vision.md`); run it after touching `MoveCheck`.
- Gate: `build/Build/Products/Debug/Unturtle.app/Contents/MacOS/Unturtle -demo 1 -speed 30 -calSpeed 4 -autopilot 1` prints every `MARK` in order (invite → Break room → Keep going → summary → Done) and exits 0. Run it hands-off: the Break room takes key focus, so a stray Space or Return acts in it. In Demo mode without `-autopilot` the Break room runs in real time (`SessionConfig.breakSpeed`).
- Break room screenshots: run the gate at `-speed 6` and `screencapture -l` the window named "Break room" between about 28 s and 47 s (see `scripts/window-shots.sh` for the window lister).
- Open the app with `open` (real camera); a terminal launch makes macOS attribute the camera to the terminal.

## Seam

`Packages/UnturtleCore` has no UI and no AVFoundation. Only `Sendable` values cross from Capture to Core: `PoseFrame` (every person's `Landmarks`, every `FaceBox`) and `BackgroundCheck` (a number). Pixel buffers stay on the capture queue. `Session` is the deep module: feed it the frames and checks `CapturePipeline.drain()` returns plus time through `tick`, user choices through `perform`, and render the `SessionEffect`s it returns. Inside, the order is `SubjectTracker` → `PoseSmoother` → `GeometryReader` → `PostureDetector` (`PostureMeter` per frame) → `InterventionPolicy`; while monitoring, `SittingClock` and `DayLog` advance every tick; in a Break, `GuidedBreak` judges each frame with `MoveCheck` against the `Routine`'s `Move`s, which `RoutinePlanner` picked from a `RoutineContext` (reason, `BreakPrefs`, today's drift and breaks, the sit). Every Ladder time comes from `PromptTiming` (Settings → Prompts); Demo mode keeps Balanced. The Ghost guide is data (`GhostClip`); the App only draws it. `AppModel` adapts `Session` to the app (camera, timers, panels) and is the view API; views read `AppModel`, never Core internals. `UnturtleReplay` and `unturtle-replay` are dev tools in the same package; the app doesn't link them (the CLI's `PoseEstimator.swift` is a symlink to the app's).

## Privacy invariants

Each is a hard guardrail.

- Entitlements are exactly `app-sandbox` and `device.camera`.
- Network APIs (`URLSession`, `Network`, sockets) stay out of the tree.
- `HistoryStore` is the only writer of files (one `DayRecord`, today only); everything else uses `UserDefaults`. Demo mode never reads or writes it.
- The camera image appears only in the Break room, during a break the user started, from `CapturePipeline`'s single mirror slot: overwritten by every frame, emptied when the room closes and on stop, never written or kept. There is no other preview.
- The microphone is never opened: `CallMonitor` only reads whether some app is using an input device.
- The background check's 160×120 grey thumbnail stays in `CapturePipeline`'s memory, is never written or shown, and is dropped on stop (ADR 0006).
- No face recognition or identity data: the user is tracked by Seat spot (ADR 0005).
- Levels 1–3 are non-activating panels; only the Break room may take key focus.
- UI copy comes from `Copy.swift`; no posture score, no health-outcome claims.
