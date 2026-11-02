# Unturtle for macOS

Team Unturtled's native Mac build for the INDUX 5.0 finale. Menu bar item plus Dock app, Swift 6, SwiftUI and AppKit.

## What it is

Unturtle watches, through the webcam and on this Mac only, for four ways of slouching compared with your own comfortable posture: your head dropping, leaning in close to the screen, sinking in your chair and leaning to one side. Calibration takes 20 seconds of you sitting comfortably and 10 seconds of your usual slouch, so the lines fit you. When one posture stays past its line for 20 seconds (5 when it's well past), a nudge names it ("You've moved in close"). Sit back up and it says "Back to your baseline". Ignore it and a short ladder of gentle prompts ends in a movement break you confirm yourself. It never locks, dims or blurs the screen. It is a work-habit aid, not a medical device: there is no posture score, and it makes no claim about health outcomes.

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
cd Packages/UnturtleCore && swift test     # 107 tests, including the synthetic replay suite
cd Packages/UnturtleCore && swift run -c release unturtle-replay --clip ../../../4_Prototype/assets/demo-camera.mp4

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

**⌃⇧U** acts on the current prompt: Dismiss at levels 1–2, Start break at level 3, "I took a break" at level 4. With no prompt it opens the main window. (Not ⌃⌥, which is the VoiceOver modifier.) The "Current prompt" section in the menu bar popover and the main window mirrors every panel button, so everything is reachable without the floating panels.

## Privacy

- App Sandbox with exactly two entitlements, `app-sandbox` and `device.camera`. Check:
  `codesign -d --entitlements - --xml build/Build/Products/Debug/Unturtle.app | plutil -p -`
- No networking code. Check:
  `grep -rEn "URLSession|import Network|NWConnection|CFNetwork|CFSocket" Unturtle Packages/UnturtleCore/Sources` prints nothing. Without the network entitlement, macOS itself blocks outgoing connections.
- The only file Unturtle writes is `~/Library/Containers/com.unturtled.Unturtle/Data/Library/Application Support/Unturtle/events.json`, while Keep history is on. "Delete my history" removes it. Settings and your baseline numbers live in UserDefaults.
- Frames never leave the capture queue. Only a small `Landmarks` value (joint positions) reaches the rest of the app. The camera preview is kept in a single slot, filled only while the main window is visible, and overwritten by the next frame.

## Replay tool

`unturtle-replay` runs scripted scenes through the real `Session` and prints, per scene, how many slouches it caught, the median seconds to the first prompt, and any prompt shown while sitting fine. The scenes cover each posture, a slouch well past the line, 30 minutes of upright work with second-monitor glances, drinks and stretches, mild drift under every line, a colleague beside you, a moved camera and someone else in the seat. With `--clip` it then calibrates on the stock clip's seated section and its leaning-in section, plays seated → leaning in → seated, and reports what it caught. Last run: every synthetic slouch caught in 4–15 s with no false prompts; the clip's lean caught after 10.5 s, named Side lean (the person's head rolls 17° there, more than the head drops).

## Measured inference

Measured on this MacBook Air M4: one Vision request for body pose and face rectangles costs about 12 ms per frame in `unturtle-replay` and 18 ms in the running app (Release autopilot, `INFERENCE_MS_AVG`; the Inside panel shows the rolling figure). It runs at most 10 times a second, so roughly 12–18% of one core, about what Phase 1 spent on body pose alone at 15 Hz.

## Honesty notes

- The demo runs the real app and the real pose model, but the webcam feed is a Pexels stock clip (7279471), labelled on screen along with the demo clock (30× by default).
- Pose detection is Apple Vision on the Mac. The browser prototype used MediaPipe in Chrome; the two are different models and their timings are not comparable.
- The 69% figure (software professionals in Chennai) counts any work-related musculoskeletal disorder, not neck or back pain alone. Neck was the most affected region. It is an association, not proof that posture causes pain.
- On-device processing and personal calibration already exist in other apps. What we claim as new is reminders that adapt to how you respond, plus a break you confirm, with no lock.
- Windows is untested. Every figure here comes from one MacBook Air M4.
- See `../SOURCES.md` for the claims we make and the ones we avoid.

## Not in this build

Nothing from the cut list was cut. Not included, by choice or constraint:

- Automatic meeting mode from the microphone. Not chosen in the planning round; meeting mode is a manual toggle.
- Windows or any non-Mac build (untested).
- Notarisation. The app is signed with an Apple Development certificate (team `UKGCS25ZFJ`); there is no Developer ID on this Mac, so Gatekeeper will warn on other machines.
- History CSV export (would need a new entitlement, see `docs/adr/0003-sandbox-no-network.md`).

## Known issues

- Run the autopilot hands-off: the Break panel takes key focus by design, so a stray Return confirms the break early.
- Prompt panels appear and disappear instantly. The spec's 200 ms fade + 8 pt slide was removed after window animations, interrupted by re-fits, left panels half-transparent or never hidden.
- Esc in the Break panel does nothing (the spec defines Enter to confirm; Skip is a button).
- Thresholds are starting points from synthetic scenes and one stock clip, not from recorded sessions with real users (DECISIONS 20). Calibration's slouch step is what fits them to you.
- "Someone else in your seat" compares face-to-shoulder proportions, ±25%. Two people of similar build look like one user.
- With a calibration slouch at least twice a posture's line, slouching that far again nudges after 5 s, not 20.
- Faithful to the prototype, and left as is: turning meeting mode off sets no cooldown; Pause leaves a visible prompt up (its buttons do nothing while paused); no cue when the break countdown reaches 0:00.
- The app starts monitoring when its first window appears at launch; if no window opens, it waits until a window or the menu bar popover is opened.
- Today lists the last 7 stored events by 5-minute bucket without a date; an existing history file is still shown while Keep history is off (nothing new is written).
- If the camera disappears mid-session there is no "camera unavailable" message; calibration keeps restarting with "Couldn't see you clearly".
- Not verified by the build agents, needs a person (see `scripts/first-run-wizard.sh`): real-webcam smoke test, VoiceOver pass (menu bar item label, Full Keyboard Access focus rings on custom buttons), sleep/lock stopping and resuming the camera (`com.apple.screenIsLocked` is undocumented).
- Signed with an Apple Development certificate, not notarised: on another Mac, right-click → Open the first time.
- `xcodebuild` run in place inside ~/Documents can hang in NSFileCoordinator from an agent sandbox; `scripts/build.sh` builds from a mirror.

## Docs

`DECISIONS.md` (scope; Phase 2 starts at decision 13), `GLOSSARY.md` (terms), `docs/adr/` (why Vision, why rule-based, why no network, why four postures, why seat-spot tracking, why the in-memory thumbnail), `docs/spike-vision-2.md` (what was measured), `BUILD_LOG.md` (how it was built, agents, deviations).

## Team

Team Unturtled: Pranav Bhaven Savla (Team Lead), Nivedita Pallai, Akepati Gunavathi.
