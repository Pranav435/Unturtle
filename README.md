# Unturtle for macOS

Team Unturtled's native Mac build for the INDUX 5.0 finale. Menu bar item plus Dock app, Swift 6, SwiftUI and AppKit.

There's more about Unturtle on [Pranav Bhaven Savla's website](https://blindiephoenix.com/work/unturtle).

## What it is

Unturtle watches, through the webcam and on this Mac only, for four ways of slouching compared with your own comfortable posture: your head dropping, leaning in close to the screen, sinking in your chair and leaning to one side. Calibration first checks it can see your head and both shoulders, then takes 20 seconds of you sitting comfortably and 10 seconds of your usual slouch, so the lines fit you. It counts only while it can see you and says out loud what's in the way ("I can see your face, but not your shoulders"); it shows a live dot diagram of what it sees (never the camera image), tells you what your slouch moved, and offers one retry if it saw almost no change. When one posture stays past its line for 20 seconds (5 when it's well past), a nudge names it ("You've moved in close"). Sit back up and it says "Back to your baseline". Ignore it and a short ladder of gentle prompts ends in a Break invite that asks for just one 20-second stretch.

Accept, and a full-screen Break room opens on the display you're working on. Your mirrored camera image is shown with the room behind you softened, and a translucent Ghost guide anchored to your shoulders shows each move. Each move opens with a 6-second preview of the Ghost doing it, numbered steps and a 3-2-1 to Go. Your joints turn green as you match it, a large count shows the seconds or reps left, and a hint names the one thing to change ("Reach your arms higher"). Matching is lenient (70% of the full move) and a hold counts through camera blips under a second. Soft tones mark Go, getting into and out of the pose, the last 3 seconds and a finished move. After 30 seconds without a match it moves on, so it never traps you; an "Up next" card names each following move. After the first move it asks whether to keep going. Music generated on the Mac follows the moves, and the break ends on a summary you confirm.

A Sitting clock sends the same invite after a long sit (your limit, 20–90 min, default 50); stepping away for 2 minutes resets it. Every kind of invite shares one budget: at most one every 30 minutes. Prompts hold while any app uses the microphone. You can pause for 30 minutes, an hour or until tomorrow, set work hours, and pick a camera. The menu bar shows your current sit, and the main window is a Today dashboard: current sit, today's sitting, longest sit, breaks and a strip of your day. It never locks, dims or blurs the screen; the Break room is one keypress from closing. It is a work-habit aid, not a medical device: there is no posture score, and it makes no claim about health outcomes.

## Requirements

- macOS 14 Sonoma or later (tested on macOS 27.2)
- Apple silicon (tested on a MacBook Air M4)
- Xcode 27.2 and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)

## Build, test, run

```sh
./scripts/build.sh            # Debug  -> build/Build/Products/Debug/Unturtle.app
./scripts/build.sh Release    # Release -> build/Build/Products/Release/Unturtle.app
```

The script builds from a mirror in `$TMPDIR` and copies the `.app` back. Reason: inside `~/Documents` (iCloud-managed), `xcodebuild` blocked forever in `NSFileCoordinator` before reading the project (diagnosed in `BUILD_LOG.md`, Notes). Set `UNTURTLE_BUILD_IN_PLACE=1` to build in place.

```sh
cd Packages/UnturtleCore && swift test     # 244 tests, including the synthetic replay suite
cd Packages/UnturtleCore && swift run -c release unturtle-replay --clip ../../4_Prototype/assets/demo-camera.mp4

open build/Build/Products/Debug/Unturtle.app    # real camera
```

Use `open`, not the binary. Launching the binary from a terminal makes macOS attribute the camera request to the terminal.

**Demo mode** replaces the camera with a labelled stock clip and a faster clock:

```sh
build/Build/Products/Debug/Unturtle.app/Contents/MacOS/Unturtle -demo 1 -speed 30 -calSpeed 4
```

The window says "stock clip (Pexels 7279471) used as the camera feed" and shows the demo timing. Add `-autopilot 1` and the app drives itself through the whole story, prints `MARK` lines, `INFERENCE_MS_AVG` and `AUTOPILOT pass`, and exits 0 (pass) or 1 (fail). Run the autopilot hands-off: the Break panel takes key focus by design, so a stray Return confirms the break early.

`./scripts/first-run-wizard.sh` walks a person through the checks only a human can do (camera grant, webcam smoke test, VoiceOver, lock/unlock).

## Permissions

- The Consent window explains what Unturtle does before the macOS camera prompt appears.
- "Not now" leaves the app usable with the camera off.
- Reset the grant: `tccutil reset Camera com.unturtled.Unturtle`. Or change it in System Settings → Privacy & Security → Camera.

## Keyboard

**⌃⇧U** acts on the current prompt: Dismiss at levels 1–2, Start at the Break invite, End break in the Break room (Done on its summary). With no prompt it opens the main window. In the Break room: Space skips a move, Esc ends the break (Close on the summary), Return is Continue or Done. Every move, completed hold and the summary are announced to VoiceOver. (Not ⌃⌥, which is the VoiceOver modifier.) The "Current prompt" section in the menu bar popover and the main window mirrors every panel button, so everything is reachable without the floating panels.

## Privacy

- App Sandbox with exactly two entitlements, `app-sandbox` and `device.camera`. Check:
  `codesign -d --entitlements - --xml build/Build/Products/Debug/Unturtle.app | plutil -p -`
- No networking code. Check:
  `grep -rEn "URLSession|import Network|NWConnection|CFNetwork|CFSocket" Unturtle Packages/UnturtleCore/Sources` prints nothing. Without the network entitlement, macOS itself blocks outgoing connections.
- The only file Unturtle writes is `~/Library/Containers/com.unturtled.Unturtle/Data/Library/Application Support/Unturtle/events.json`, holding today only (a record from another day is dropped on load), while Keep history is on. "Delete my history" removes it. Demo mode never reads or writes it. Settings and your baseline numbers live in UserDefaults.
- Frames never leave the capture queue. Only a small `Landmarks` value (joint positions) reaches the rest of the app. The camera image is shown in one place only: the Break room's mirror, during a break you started, from a single slot that each frame overwrites and that empties when the room closes. Nothing is recorded.
- The microphone is never opened. Call holds read only whether some app is using an input device (CoreAudio), which needs no permission.

## Replay tool

`unturtle-replay` runs scripted scenes through the real `Session` and prints, per scene, how many slouches it caught, the median seconds to the first prompt, and any prompt shown while sitting fine. The scenes cover each posture, a slouch well past the line, 30 minutes of upright work with second-monitor glances, drinks and stretches, mild drift under every line, a colleague beside you, a moved camera and someone else in the seat. With `--clip` it then calibrates on the stock clip's seated section and its leaning-in section, plays seated → leaning in → seated, and reports what it caught. Last run: every synthetic slouch caught in 4–15 s with no false prompts; the clip's lean caught after 10.5 s, named Side lean (the person's head rolls 17° there, more than the head drops).

## Measured inference

Measured on this MacBook Air M4: one Vision request for body pose and face rectangles costs about 12 ms per frame in `unturtle-replay` and 18 ms in the running app (Release autopilot, `INFERENCE_MS_AVG`; the Inside panel shows the rolling figure). While monitoring it runs 10 times a second, so roughly 12–18% of one core, about what Phase 1 spent on body pose alone at 15 Hz. In the Break room it runs 20 times a second (two of every three 30 fps camera frames), so the Ghost, your joints and the move checks keep up with quick moves: 15–18 ms a frame, about 30% of one core, and only while the room is open.

## Honesty notes

- The demo runs the real app and the real pose model, but the webcam feed is a Pexels stock clip (7279471), labelled on screen along with the demo clock (30× by default).
- Pose detection is Apple Vision on the Mac. The browser prototype used MediaPipe in Chrome; the two are different models and their timings are not comparable.
- The 69% figure (software professionals in Chennai) counts any work-related musculoskeletal disorder, not neck or back pain alone. Neck was the most affected region. It is an association, not proof that posture causes pain.
- On-device processing and personal calibration already exist in other apps. What we claim as new is reminders that adapt to how you respond, plus a break you confirm, with no lock.
- Windows is untested. Every figure here comes from one MacBook Air M4.
- See `SOURCES.md` for the claims we make and the ones we avoid.

## Not in this build

Nothing from the cut list was cut. Not included, by choice or constraint:

- Week trends, streaks and goals, a choice of two routines, a voice coach, Shortcuts actions, a sit-stand mode and an end-of-day notification: considered in the Phase 3 grill and not chosen (`DECISIONS.md` 38, 46, 49, 50).
- Moves the camera can't check (chin tuck, the 20-20-20 far-look eye rest) are left out (DECISIONS 47).
- Windows or any non-Mac build (untested).
- Notarisation. The app is signed with an Apple Development certificate (team `UKGCS25ZFJ`); there is no Developer ID on this Mac, so Gatekeeper will warn on other machines.
- History CSV export (would need a new entitlement, see `docs/adr/0003-sandbox-no-network.md`).

## Known issues

- Run the autopilot hands-off: the Break room takes key focus by design, so a stray Space or Return acts in it.
- Move checks have not been tuned on a real person. Phase 4 fixed them from the code, synthetic tests and Vision output from six free stock clips (the user chose not to be recorded): `unturtle-replay --moves` passes all 44 labelled spans. Those clips settled the roll and yaw signs (Phase 3 read every head turn backwards). No clip had exercise shrugs, so the shrug and roll targets are estimates. The demo clip never stretches, so in Demo mode seated moves time out after 30 s.
- Prompt panels appear and disappear instantly. The spec's 200 ms fade + 8 pt slide was removed after window animations, interrupted by re-fits, left panels half-transparent or never hidden.
- Thresholds are starting points from synthetic scenes and one stock clip, not from recorded sessions with real users (DECISIONS 20). Calibration's slouch step is what fits them to you.
- "Someone else in your seat" compares face-to-shoulder proportions, ±25%. Two people of similar build look like one user.
- With a calibration slouch at least twice a posture's line, slouching that far again nudges after 5 s, not 20.
- Faithful to the prototype, and left as is: turning meeting mode off sets no cooldown; Pause leaves a visible prompt up (its buttons do nothing while paused).
- The app starts monitoring when its first window appears at launch; if no window opens, it waits until a window or the menu bar popover is opened.
- If the camera disappears mid-session there is no "camera unavailable" message; calibration says "I can't see you" and stops after a minute.
- Not verified by the build agents, needs a person (see `scripts/first-run-wizard.sh`): real-webcam smoke test, the Break room with a real person (move checks, mirror segmentation cost, music levels), a real call holding prompts, a Continuity Camera switch, VoiceOver pass (menu bar item label, Break room reading order), sleep/lock stopping and resuming the camera (`com.apple.screenIsLocked` is undocumented).
- Signed with an Apple Development certificate, not notarised: on another Mac, right-click → Open the first time.
- `xcodebuild` run in place inside ~/Documents can hang in NSFileCoordinator from an agent sandbox; `scripts/build.sh` builds from a mirror.

## Docs

`DECISIONS.md` (scope; Phase 2 starts at decision 13, Phase 3 at 34), `docs/phase3-design.md` (Phase 3 architecture), `docs/research/` (evidence behind Phase 3), `unturtle_final.pdf` (the full reference), `SUBMISSION.md` (the online-round submission: abstract, deck, video script, browser prototype), `GLOSSARY.md` (terms), `docs/adr/` (why Vision, why rule-based, why no network, why four postures, why seat-spot tracking, why the in-memory thumbnail), `docs/spike-vision-2.md` (what was measured), `BUILD_LOG.md` (how it was built, agents, deviations).

## Team

Team Unturtled: Pranav Bhaven Savla (Team Lead), Nivedita Pallai, Akepati Gunavathi.
