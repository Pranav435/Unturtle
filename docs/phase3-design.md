# Phase 3 design: guided breaks and a useful app

Scope: `DECISIONS.md` 34–54 and the Phase 3 sub-decisions. Evidence: `docs/research/break-psychology.md`, `docs/research/utility-features.md`. This file fixes the module boundaries and interfaces so four tracks can build in parallel. Where it and the code disagree after the build, the code wins and this file gets corrected.

## What changes, in one paragraph

Unturtle stops being a demo with a debug window and becomes a day-long utility. It still notices four slouches against your own Baseline and nudges in the corner. What's new is the end of the Ladder and everything around it. The Break suggestion becomes a **Break invite** that asks for one 20-second move. Accepting opens a full-screen **Break room**. Your mirrored camera image sits there with the room behind you softened, and a **Ghost guide** anchored to your shoulders performs each move. Your joints turn green as you match it, and the camera counts a hold only while you're in the pose. Music is generated on the Mac and follows the moves. The room ends on a summary that you confirm. A **Sitting clock** sends the same invite after a long sit, sharing one budget with the slouch path. Calls hold prompts automatically, the menu bar shows your current sit, and the main window becomes a Today dashboard. Settings become native tabs, with work hours, a pause menu and a camera picker.

## The seam is unchanged

`UnturtleCore` stays pure: no AppKit, SwiftUI, AVFoundation or Vision. `Session` stays the deep module, with `tick` taking frames and time, `perform` taking user choices, and `SessionEffect`s coming out. `AppModel` stays the only view API. Pixel buffers still never cross into Core. The mirror is drawn entirely in the App from the capture queue.

```
Camera ─▶ CapturePipeline ─┬─▶ PoseFrame (10 Hz) ─▶ Session ─▶ SessionEffect ─▶ AppModel ─▶ views
                           └─▶ mirror slot (30 fps, only while the Break room is open) ─▶ MirrorView
CallMonitor (CoreAudio) ─▶ AppModel ─▶ Session.perform(.setOnCall)
WorkHours / pause timer ─▶ AppModel ─▶ Session.perform(.togglePause)
```

## Core: new and changed modules

### Moves, checks and the Ghost (track A1)

`Move.swift`:

```swift
public enum MoveID: String, Sendable, CaseIterable, Codable {
    case neckTiltLeft, neckTiltRight, headTurnLeft, headTurnRight
    case shoulderShrugs, shoulderRolls, handsBehindHead
    case crossBodyLeft, crossBodyRight, reachOverhead
    case sideBendLeft, sideBendRight, standUp, standAndReach
}

public struct Move: Sendable, Equatable {
    public enum Kind: Sendable, Equatable { case hold(seconds: Double), reps(Int) }
    public let id: MoveID
    public let name: String          // "Neck tilt, left"
    public let instruction: String   // one line, CCOHS/NHS wording, ends "Gently."
    public let kind: Kind
    public let standing: Bool
    public let ghost: GhostClip
    public static func library(_ id: MoveID) -> Move
}
```

"Left" and "right" are always the user's own sides. The App mirrors the image, so the user's left appears on the left of the screen.

`MoveCheck.swift` judges one smoothed frame against the move, relative to the user's Baseline and scale (face height, falling back to shoulder width × `faceRatio`):

```swift
public struct MoveFit: Sendable, Equatable {
    public var matched: Bool
    public var progress: Double                    // 0…1 toward the target, for the hold ring's colour
    public var onTarget: Set<Landmarks.Joint>      // joints drawn green
}
public enum MoveCheck {
    public static func fit(_ id: MoveID, g: Geometry?, lm: Landmarks?, base: Baseline, stood: Bool, away: Bool) -> MoveFit
}
```

| Move | Kind | Signal (relative to Baseline) |
|---|---|---|
| Neck tilt L/R | hold 10 s | face roll ≥ 15° toward that side; fallback: that ear ≥ 0.25 face heights lower than the other |
| Head turn L/R | hold 10 s | face yaw ≥ 30° toward that side |
| Shoulder shrugs | 5 reps | shoulder midpoint rises ≥ 0.25 face heights, then returns under 0.1; one rep per up-then-down |
| Shoulder rolls | 5 reps | the same up-then-down cycle (rolls lift the shoulders) |
| Hands behind head | hold 15 s | both wrists above the shoulders and within 0.6 face heights of ear height; elbows outside the shoulders |
| Cross-body reach L/R | hold 15 s | that wrist past the opposite shoulder's x, between ear and elbow height |
| Reach overhead | hold 10 s | both wrists ≥ 0.5 face heights above the nose |
| Side bend L/R | hold 10 s | shoulder tilt ≥ 10° from baseline toward that side |
| Stand up | hold 10 s | `stood` (shoulders rose > 0.08 frame heights) or `away` after `stood`; counts while either holds |
| Stand and reach | hold 10 s | as Stand up (wrists usually leave the frame) |

The Vision roll and yaw sign conventions are checked against the replay tool's synthetic person and a real camera. The thresholds are starting values, tuned with `unturtle-replay`.

`Ghost.swift`. Pure data and interpolation; the App draws it:

```swift
public struct GhostPose: Sendable, Equatable {
    /// Joint positions in shoulder-width units, origin at the shoulder midpoint, +y down.
    public var joints: [Landmarks.Joint: SIMD2<Double>]
    public var headRoll: Double      // degrees
    public var headYaw: Double       // degrees, drawn as a horizontal squash of the head
}
public struct GhostKey: Sendable, Equatable { public var t: Double; public var pose: GhostPose }
public struct GhostClip: Sendable, Equatable {
    public var keys: [GhostKey]                       // seconds; loops over `duration`
    public var duration: Double
    public func pose(at t: Double) -> GhostPose       // eased interpolation
    public static let neutral: GhostPose
}
```

Each clip goes neutral → target (0.8 s ease-out) → hold → neutral, or for reps cycles up-and-down at the rep tempo (one rep per 2 beats at 120 BPM = 1 s).

`Routine.swift`:

```swift
public enum InviteReason: Sendable, Equatable { case posture(Posture), endurance, longSit(minutes: Int), manual }
public struct Routine: Sendable, Equatable { public let reason: InviteReason; public let moves: [Move] }
public enum Routines { public static func make(for reason: InviteReason) -> Routine }
```

Seated moves come first and the standing move comes last, because a laptop camera loses your head once you stand. The exception is a long sit, where the tiny ask is to stand.

| Reason | Moves |
|---|---|
| Head drop | neck tilt L, neck tilt R, head turn L, head turn R, stand and reach |
| Leaning in | hands behind head, cross-body L, cross-body R, shoulder rolls, stand and reach |
| Sinking | reach overhead, shoulder shrugs, side bend L, side bend R, stand up |
| Side lean | side bend L, side bend R, neck tilt L, neck tilt R, stand and reach |
| Long sit, Endurance, manual | stand up, reach overhead, side bend L, side bend R, shoulder rolls |

`GuidedBreak.swift` replaces `BreakTracker`:

```swift
public struct GuidedBreak: Sendable, Equatable {
    public enum Phase: Sendable, Equatable {
        case watch(Int)      // 3 s: the Ghost shows the move; nothing counts yet
        case move(Int)       // counting holds or reps
        case keepGoing       // after the first move only: "Keep going?"
        case summary
    }
    public enum Outcome: String, Sendable, Equatable, Codable { case matched, timedOut, skipped, notReached }
    public static let watchSeconds = 3.0
    public static let noMatchTimeout = 20.0
    public static let keepGoingTimeout = 60.0

    public let routine: Routine
    public private(set) var phase: Phase
    public private(set) var held: Double          // matched seconds in this hold
    public private(set) var reps: Int
    public private(set) var unmatchedFor: Double  // resets on any match
    public private(set) var fit: MoveFit?
    public private(set) var outcomes: [Outcome]   // one per move, .notReached until reached
    public private(set) var onFeet: Double        // seconds `stood` or `away`
    public private(set) var elapsed: Double
    public var current: Move? { get }
    public var matchedCount: Int { get }

    public init(routine: Routine)
    public mutating func tick(g: Geometry?, lm: Landmarks?, base: Baseline, stood: Bool, away: Bool, dtSim: Double) -> [BreakEvent]
    public mutating func skipMove() -> [BreakEvent]
    public mutating func keepGoing() -> [BreakEvent]   // .keepGoing → .watch(1)
    public mutating func enough() -> [BreakEvent]      // → .summary
    public mutating func leave() -> [BreakEvent]       // Esc / End break → .summary
}
public enum BreakEvent: Sendable, Equatable {
    case watch(Int), go(Int), matched(Int), lost(Int)
    case rep(Int, done: Int, of: Int), held(Int)        // a hold or the last rep completed
    case movedOn(Int)                                   // 20 s with no match
    case skipped(Int), keepGoingAsked, summary
}
```

The rules:

- A hold's `held` grows only while `fit.matched`. A match then a loss emits `.matched` and `.lost` once each, with no flapping: a loss needs 0.4 s unmatched.
- When `unmatchedFor` reaches 20 s, the move ends `.timedOut` and `.movedOn` is emitted. The camera never traps you.
- After move 0 ends for any reason, the phase is `.keepGoing`. If 60 s pass with no answer, it goes to `.summary`.
- Leaving or "That's enough" marks the moves not yet reached as `.notReached`.

### Sitting clock, day log, budget and holds (track A2)

`SittingClock.swift`:

```swift
public enum Presence: Sendable, Equatable { case seated, offSeat, unknown }
public struct SittingClock: Sendable, Equatable {
    public static let resetAfter = 120.0
    public var limit: Double                     // seconds; Settings, 20–90 min, default 50
    public private(set) var current: Double      // the current sit, excluding off-seat time
    public private(set) var today: Double
    public private(set) var longest: Double
    public private(set) var offSeatFor: Double
    public var due: Bool { current >= limit }
    public init(limit: Double = 50 * 60, today: Double = 0, longest: Double = 0)
    public mutating func advance(dtSim: Double, presence: Presence)   // offSeat ≥ resetAfter → current = 0
    public mutating func breakTaken()                                 // a confirmed Break resets `current`
    public mutating func newDay()
}
```

Presence comes from the detector. `seated` means state `ok`, `drift` or `unsure` without `stood`. `offSeat` means `away` or `stood`. `unknown` means someone else, paused, or the camera off: no time is counted.

`DayLog.swift`:

```swift
public struct DaySegment: Codable, Sendable, Equatable {
    public enum Kind: String, Codable, Sendable { case sitting, away, breakTime, call, off }
    public var kind: Kind
    public var start: Double   // seconds since local midnight
    public var end: Double
}
public struct DayLog: Codable, Sendable, Equatable {
    public private(set) var segments: [DaySegment]
    public mutating func record(_ kind: DaySegment.Kind, from: Double, to: Double)  // coalesces same-kind neighbours, 60 s resolution
}
```

`SimClock` gains `secondsOfDay(_ sim:) -> Double` and `dayKey(_ sim:) -> String` ("2026-11-02"). In demo mode these read 10:40 plus sim on a fixed demo day.

`WorkHours.swift`: `struct WorkHours: Codable, Sendable, Equatable { var enabled = false; var weekdays: Set<Int> = [2,3,4,5,6]; var start = 9*60; var end = 18*60; func isWorking(_ date: Date, calendar: Calendar) -> Bool }`. It handles an end time before the start (an overnight span).

`SetupHint.swift`: `enum SetupHint: String { case screenLow, sittingClose }; static func from(_ b: Baseline) -> SetupHint?`. Use `screenLow` when the comfortable face pitch is ≤ −15°, or the nose sits in the bottom 40% of the frame. Use `sittingClose` when the comfortable face height is ≥ 0.42 of the frame height. Starting values; screenLow wins if both apply.

`InterventionPolicy` changes:

- Level 3 is now the **Break invite**. `posture` stays for Nudges. A new `inviteReason: InviteReason?` names why the invite came: `.posture(p)` from the Ladder, `.endurance`, or `.longSit(minutes)` from the Sitting clock.
- **One budget** (decision 52). A new `lastInviteAt`. No invite of any kind within 30 min of the last one, except a Ladder escalation after two dismissals, which keeps decision 33. The Sitting clock asks through `tick(…, sittingDue: Bool, sitMinutes: Int)`. It is offered at level 0 when nothing else is shown and the cooldowns, snooze and budget allow it.
- **Calls** (decision 50). `held` now covers meeting mode, someone near, the camera prompt and `onCall`. When a call ends, `inviteHeldUntil = now + 60`, so any invite waits a minute.
- Snooze, dismiss and timeout rules from Phase 2 are unchanged.

`Session` changes:

- `breakTracker` → `guided: GuidedBreak?`. `sitting: SittingClock`, `day: DayLog`, `onCall: Bool`.
- Actions:
  - `.startBreak`: from the invite.
  - `.takeBreakNow`: from the menu or dashboard, when monitoring and no break is running. The reason is the lead Posture if drifting, otherwise `.manual`.
  - `.skipMove`, `.keepGoing`, `.enough`, `.leaveBreak`.
  - `.endBreak(took:)`: the summary's Done (`true`), or closing the summary (`false`).
  - `.setOnCall(Bool)`, `.setSitLimit(minutes: Int)`, `.newDay`.
- Effects:
  - `.showPrompt(level:posture:)` stays for levels 1–2.
  - New `.showInvite(InviteReason)` for level 3.
  - `.breakEvent(BreakEvent)` replaces `.signal`.
  - New `.persistDay` asks the App to save today.
- A confirmed break calls `sitting.breakTaken()`, records a `breakTime` segment, and keeps Phase 2's after-break learning.
- `Session` records day segments every tick, from presence, `onCall` and the mode.

`HistoryStore` stays the only file writer. It now keeps a single `DayRecord { day, events, segments, stats, sitting: (today, longest) }` for today. A record from another day is discarded on load. "Keep history" off means nothing is written, and today's numbers live in memory only.

`EventSummary.Action` gains `.longSitInvite` and `.moveOutcomes(matched:total:)`, encoded as strings.

## App: new and changed parts

### Break room (track B)

- `UI/BreakRoom/BreakRoomController.swift`: one borderless `NSPanel` subclass that can become key. It covers the visible frame of the screen holding the key window, falling back to the screen under the pointer. Level `.screenSaver − 1`, so it sits above full-screen apps. `collectionBehavior` is `[.canJoinAllSpaces, .fullScreenAuxiliary]`. It fades in over 0.25 s, or appears instantly with Reduce Motion. Other displays are untouched. Esc maps to `leaveBreak`, Space to `skipMove`, Return to the primary button.
- `UI/BreakRoom/BreakRoomView.swift`, from back to front:
  1. The mirror, filling the window in aspect-fill.
  2. The `GhostOverlay`: a SwiftUI `Canvas` over the mirror. It maps `GhostClip.pose(at:)` through the user's live shoulder midpoint and width (from `AppModel.landmarks`, smoothed, mirrored). It strokes the Ghost as 6 pt translucent white limbs with a soft glow, and draws the user's own joints as dots that turn green when in `onTarget`.
  3. The HUD. Top left: "Move 2 of 5" and the move name. Bottom centre: the instruction, a hold ring or rep dots, Skip move and End break. Top right: a mute toggle.
  - In `.keepGoing`, a centred card offers Continue and That's enough.
  - In `.summary`, a centred card shows "4 of 5 moves", "On your feet 1 min 10 s", Done and Close.
  - SF Pro and SF Symbols throughout, white on the dimmed mirror, contrast ≥ 4.5:1.
- `Capture/MirrorRenderer.swift`, plus a mirror slot in `CapturePipeline`. While `setMirrorWanted(true)`, every frame (30 fps) runs `VNGeneratePersonSegmentationRequest` (`.balanced`, on the capture queue). Core Image then composites: the person sharp over the room, with the room blurred (radius 24) and dimmed to 45%. The result is flipped horizontally and rendered into a pooled IOSurface-backed BGRA buffer, which is the single mirror slot; each frame overwrites it. `mirrorSurface()` returns it. Wanting the mirror off empties the slot and drops the frame rate back to 15. Nothing is written or kept. Pose analysis stays at 10 Hz on the same frames. If segmentation fails, it falls back to a uniformly dimmed mirror.
- `UI/BreakRoom/MirrorView.swift`: an `NSViewRepresentable` whose layer's `contents` is the latest surface, pulled each display frame by a `CADisplayLink` (macOS 14 `NSView.displayLink`). It takes over from `CameraPreviewView`.
- `System/BreakMusic.swift`: AVAudioEngine with `AVAudioSourceNode` synth voices, 120 BPM. Load `ui-sound-design` before writing it.
  - Layers: soft kick on beats 1 and 3; shaker on eighths; a sub-bass on the root; a warm pad (detuned saws, low-passed) on a I–vi–IV–V progression in D major; a pluck arpeggio on sixteenths.
  - `intensity` 0…1 ramps over 1 beat: 0.35 = pad only (during holds); 0.7 = pad, kick, bass (watch and transitions); 1 = everything (reps and the standing finish).
  - Cue tones: a soft tick (1.2 kHz, 30 ms) per rep, and a rising two-note chime (E5→A5) when a hold completes.
  - Starts on entering the room and fades out over 1.5 s at the summary. Master at −18 dBFS, never louder than the Chime. Muted when the "Break music" setting is off or the mute toggle is on.
- `UI/Panels/InvitePanel.swift` replaces `BreakCardPanel.swift`. It shows the tiny ask, with a title that depends on the reason:
  - "Try one 20-second stretch?", with the posture named in the subtitle (posture reasons);
  - "You've been sitting for 52 min. Stand up for 20 seconds?" (long sit);
  - "A quick stretch before your usual slouch?" (Endurance).
  - Buttons: Start, Later (20 min), Dismiss, plus a one-line "Why".
- `PanelController` loses the Breaking panel and shows the invite. The Break room has its own controller.

### Shell, dashboard, settings and system (track C)

- **Look.** `Theme` moves to system fonts (SF Pro; SF Mono only for timers), SF Symbols, `.regularMaterial` panel backgrounds and standard control styles. The brand green stays as the accent colour, coral for the Chime outline, and Bricolage only for the "Unturtle" wordmark. Delete the paper-textured backgrounds in windows; use the window background colour.
- **Main window = Today dashboard** (`MainWindow.swift`), one pane, about 720×560:
  - Header: the wordmark and the status pill, plus Pause ▾ (30 min, 1 h, until tomorrow, Resume).
  - Hero: "Current sit 38m" in large tabular numerals, a progress bar toward your sit limit, and **Take a break now**.
  - Grid: Sitting today, Longest sit, Breaks, Sat back up, Nudges.
  - Day strip: a horizontal bar from the first segment to now, coloured sitting / away / break / call / off, with an hour axis and an accessible summary ("Sitting 4 h 10 min, away 52 min, 3 breaks, 1 call").
  - Footer: the privacy line ("On this Mac only · nothing uploaded") and "Not medical advice".
  - No camera view, no log, no sparkline, no ladder diagram.
- **Settings** as a native `Settings` scene with a `TabView`:
  - General: launch at login; Chime; Break music; sit limit slider 20–90 min; work hours (enable, weekdays, start, end).
  - Camera: picker; Recalibrate; Re-baseline.
  - Prompts: hold prompts during calls; hold while someone's beside you; edge glow; your lines with Undo and Reset loosening.
  - Privacy: keep history; delete today's history; what's stored.
  - About: team, "a work-habit aid, not a medical device".
- **Menu bar.** The label is the turtle glyph plus `menuBarText` ("38m", "paused", "on a call", "off hours"). The popover holds the status, the current sit, any current prompt mirrored, Take a break now, the Pause menu, Open Unturtle, Settings… and Quit.
- `System/CallMonitor.swift`: a CoreAudio property listener on `kAudioDevicePropertyDeviceIsRunningSomewhere` for every input device, plus `kAudioHardwarePropertyDevices` changes. "On a call" turns on after 10 s of continuous input use and off as soon as no input is in use. It reports through a closure on the main actor and needs no entitlement.
- **Camera picker.** `CameraFrameSource` takes a device unique ID. `CameraList` uses `AVCaptureDevice.DiscoverySession` with `.builtInWideAngleCamera`, `.external` and `.continuityCamera` (macOS 14), and observes connects and disconnects. The selection is saved in `UserDefaults` (`cameraID`), falling back to the system default. Changing camera while monitoring asks for a re-baseline.
- **Calibration window** shows the Setup hint on the Done step when `AppModel.setupHint` is non-nil.
- Deleted: `InsideUnturtle.swift`, `TodayWindow.swift`, `BreakingPanel.swift`, the Today `Window` scene.

### AppModel view API (Opus; added before the tracks start)

New observable state:

- Break: `guided: GuidedBreak?`, `inviteReason: InviteReason?`, `musicMuted: Bool`.
- Sitting: `currentSit: TimeInterval`, `todaySitting: TimeInterval`, `longestSit: TimeInterval`, `sitLimitMinutes: Int` (setting), `daySegments: [DaySegment]`.
- Holds: `onCall: Bool`, `pausedUntil: Date?`, `pauseReason: PauseReason?` (`.manual`, `.offHours`).
- Settings: `holdDuringCalls: Bool`, `workHours: WorkHours`, `breakMusic: Bool`, `chime: Bool` (was `sound`).
- Camera: `cameras: [CameraOption]`, `selectedCameraID: String?`.
- Calibration: `setupHint: SetupHint?`.
- Derived: `menuBarText: String`.

New actions:

- Break room: `takeBreakNow()`, `skipMove()`, `keepGoing()`, `enough()`, `leaveBreak()`, `finishBreak(done:)`, `toggleMute()`.
- Holds and camera: `pause(for: PauseDuration)`, `resume()`, `selectCamera(_ id: String?)`.

The `AppModel` wiring of Session effects, CallMonitor, WorkHours, the mirror and BreakMusic is integration work, done by Opus after tracks A2 and B.

## Privacy invariants after Phase 3

These replace the list in `CLAUDE.md`:

- Entitlements stay exactly `app-sandbox` and `device.camera`.
- No network APIs.
- `HistoryStore` remains the only file writer.
- **The camera image appears only in the Break room, during a break you started, from a single overwritten slot; it's never written, recorded or kept.**
- The background check's grey thumbnail stays in memory only.
- No face recognition: you're tracked by Seat spot.
- The microphone is never opened: `CallMonitor` reads only whether some app is using an input device.
- Levels 1–3 are non-activating panels; only the Break room takes focus.
- UI copy comes from `Copy.swift`, with no posture score and no health-outcome claims.

## Build tracks and ownership

| Track | Owner | Files (nothing else) | Done when |
|---|---|---|---|
| A1 Moves | Sonnet | `Core/Move.swift`, `MoveCheck.swift`, `Ghost.swift`, `Routine.swift`, `GuidedBreak.swift`; `Tests/…/MoveCheckTests.swift`, `GhostTests.swift`, `RoutineTests.swift`, `GuidedBreakTests.swift`, `MoveSupport.swift` | `swift test` green, including the new tests, red-green per module |
| A2 Session | Sonnet | `Core/Session.swift`, `InterventionPolicy.swift`, `SittingClock.swift`, `DayLog.swift`, `WorkHours.swift`, `SetupHint.swift`, `HistoryStore.swift`, `EventSummary.swift`, `SimClock.swift`, `BreakTracker.swift` (delete), `Autopilot.swift`; `UnturtleReplay/**`, `unturtle-replay/**`; every other test file | `swift test` green; replay passes |
| B Break room | Sonnet | `Unturtle/UI/BreakRoom/**`, `Capture/MirrorRenderer.swift`, `Capture/FrameSource.swift`, `Capture/CameraPreviewView.swift` (→ `MirrorView`), `System/BreakMusic.swift`, `UI/Panels/InvitePanel.swift`, `BreakCardPanel.swift` and `BreakingPanel.swift` (delete), `App/PanelController.swift`, `App/Copy+Break.swift` | `./scripts/build.sh` succeeds |
| C Shell | Sonnet | `Unturtle/UI/Theme.swift`, `UI/Windows/**` except BreakRoom, `UI/MenuBar/**`, `UI/Panels/` (Nudge, PanelCard, Scene, Toast, EdgeGlow), `App/UnturtleApp.swift`, `App/Copy.swift`, `System/CallMonitor.swift`, `Capture/CameraFrameSource.swift`, `Capture/CameraList.swift`, `Resources/Assets.xcassets` | `./scripts/build.sh` succeeds |
| Integration | Opus | `App/AppModel.swift`, `App/AutopilotRunner.swift`, docs | autopilot exits 0 through invite → room → keep going → summary → Done |

Each track builds with its own mirror (`UNTURTLE_MIRROR`) so parallel builds don't collide.

## As built: where the code differs from the design above

- **Break room size.** It covers the whole screen (`screen.frame`, menu bar included), not just the visible frame.
- **Break speed.** `SessionConfig.breakSpeed` sets the Break room's sim speed. Demo mode runs the room in real time so people can follow it; the Autopilot keeps the fast clock.
- **Rep checks.** `MoveFit` gained `released`: a rep needs the shoulders back down, not just "not matched". `GhostClip.target` is the key furthest from neutral, which Reduce Motion uses.
- **Sign assumptions.** `MoveCheck.rollSignLeft` and `yawSignLeft` are assumptions until checked on a real camera. `SetupHint` reads a chin-down pitch as positive (the PostureMeter convention).
- **Standing.** `PostureDetector.stood` is latched, so `Session` keeps its own `standing` flag (shoulders above seated height, cleared when seen back down). It feeds both presence and the Move checks.
- **Presence during a Break.** The Sitting clock counts nothing during a Break, and the Day strip records `breakTime`. Paused time becomes an `off` segment through `idle(seconds:)` (real mode only).
- **History.**
  - `HistoryStore(fileURL:enabled:today:)` holds one `DayRecord { day, events, segments, stats, sittingToday, longestSit }`.
  - `.persistDay` is emitted every 60 sim-seconds while live, on every break end and on `.newDay`. The App detects the new day (every 5 s) and performs `.newDay`.
  - Demo mode's day key is `"demo"`, and it never reads or writes the file.
  - `EventSummary` has optional `matched`/`total` fields rather than a new action case.
- **Budget details.**
  - `lastInviteAt` is set whenever an invite shows. A blocked invite waits at its level rather than dropping.
  - "Take a break now" doesn't touch the budget.
  - Endurance is tried before the long-sit invite.
- **Calls.**
  - `Session.onCall` is the mic-in-use signal ANDed with the "Hold prompts during calls" setting, so the Day strip shows calls only when they held prompts.
  - CallMonitor doesn't run in Demo mode, so a call while recording a demo can't hold its prompts.
- **Demo clip.** During a Break, seated moves loop the clip's seated section (the Ghost sits on the actor). A standing move plays her standing up and leaving.
- **Preview slot.** `CapturePipeline`'s old preview slot and `CameraPreviewView` are gone. The mirror slot is the only path from a frame to the screen.
