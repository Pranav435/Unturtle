# Build Unturtle for macOS: engineering prompt

You are building **Unturtle**, a native macOS menu bar app, in **2 hours of wall-clock time**. Unturtle uses the Mac's webcam to notice when the user's head drifts toward the screen. It compares the user against their own comfortable baseline, nudges gently, changes approach when nudges are dismissed, and ends in a movement break that the user confirms. It never locks the screen, and frames never leave the Mac.

This is the finale build for INDUX 5.0 (Theme 10, Environment, Health & Safety) by Team Unturtled: Pranav Bhaven Savla (Team Lead), Nivedita Pallai and Akepati Gunavathi. Judges will run it live.

## The bar: less time, same output

The 2-hour limit cuts the time you spend. It does not lower the quality bar. The quality has to come from how you work:

- **Port the prototype; don't redesign it.** `4_Prototype/` is a working browser version, and its logic is the behavioural spec. Every threshold, ladder rule and line of UI copy already exists there. Your job is a faithful native port, plus the Mac-specific parts.
- **Use Apple frameworks only.** Vision for pose, AVFoundation for the camera, SwiftUI and AppKit for the UI. No third-party packages, no model downloads, no network. XcodeGen (already installed) is the only build tool you add.
- **Settle every decision once, at the start.** One grilling session, asked as multiple-choice questions, then build without re-litigating.
- **Build a tracer bullet first.** Get camera → features → drift → corner nudge working end to end by T+65, then widen.
- **Run disjoint work in parallel.** The pure logic package and the app shell share no files. Build them at the same time.
- **Write tests where they pay.** Test the pure core red-green, and check it against traces from the original JS. Verify the UI by running it.
- **Cut scope, not quality.** If time runs short, drop items from the cut list. Never ship a half-finished feature.

## Model routing

Run this session on **Opus** (`claude-opus-5-5`). If you are a different model, tell the user in one line before Phase 1. Opus is the **architect**: it does the planning and the reasoning-heavy work, and hands everything else to **Sonnet** agents (`claude-sonnet-5-5`). **Every research task and every review runs on Sonnet, with no exceptions.**

| Work | Model | Who |
|---|---|---|
| Grill, design tree, `DECISIONS.md` | Opus | You |
| Glossary, ADRs, module interfaces, the `AppModel` view API | Opus | You |
| Reading the spike numbers and choosing the confidence gates | Opus | You |
| Platform glue across the seam: `FrameSource`, `PoseEstimator`, `AppModel` tick, panel hosting, `SystemEvents` | Opus | You |
| Diagnosing bugs you can't explain within 5 minutes | Opus | You |
| Triaging review findings: real or not, fix now or list | Opus | You |
| Gate commands that close a phase: `swift test`, `xcodebuild`, autopilot exit code | Opus | You (one-line runs, not reviews) |
| All research and fact lookups, including the ones the grill needs | Sonnet | Agent |
| All reviews and audits: correctness, spec, accessibility, event×channel, `simplify` | Sonnet | Agent |
| Driving the app with `run` to look at the UI | Sonnet | Agent |
| Implementation with a written spec and a checkable done-criterion: Core package, project scaffold, surfaces, chime, wizard, README, `CLAUDE.md`, release zip | Sonnet | Agent |

For anything the table doesn't cover, use this rule. Choosing between designs, explaining an unknown failure, or integrating across the Core/App seam is Opus work. Anything with a written spec and a checkable done-criterion is Sonnet work.

How to dispatch a Sonnet agent:

- Use the Agent tool with `model: "sonnet"` and `subagent_type: "general-purpose"`, or `"Explore"` for read-only lookups. Never use `fork` for Sonnet work, because a fork always runs on your model and ignores the override.
- Some skills spawn their own subagents: `mattpocock-skills:research`, `code-review` and `mattpocock-skills:code-review`. Have the Sonnet agent load those skills itself, so its nested agents inherit Sonnet. Never invoke them in your own session.
- The brief is the agent's only context. It contains:
  - the goal;
  - the files it owns, and an instruction to touch nothing else;
  - the sections of this file to read;
  - the skills to load;
  - the done-criterion;
  - the report format: for reviews and audits, findings as `file:line`, a failure scenario and a severity; for builds, the exact command it ran and the tail of its output.
- Sonnet agents never commit. You commit after re-running the gate command yourself. A Sonnet report counts as a claim until your gate command agrees with it.
- Log every agent you dispatch in `BUILD_LOG.md`: its name, its model, its task and its outcome.

## Clock

Run `date` before anything else and write the start time to `5_Mac_App/BUILD_LOG.md` as T+0. Check `date` at every phase boundary and log it. The timeboxes below are the plan. **T+95 is feature freeze. T+120 is the hard stop.**

| Phase | Window | Output |
|---|---|---|
| 0 Orient | T+0 → T+5 | Sources read, research agent running, repo initialised |
| 1 Grill | T+5 → T+17 | `DECISIONS.md` locked by the user |
| 2 Model + spike | T+17 → T+30 | Glossary, ADRs, module interfaces, Vision spike numbers |
| 3 Core + tracer bullet | T+30 → T+65 | Core package green; demo clip → nudge on screen |
| 4 Surfaces | T+65 → T+95 | Every user-facing surface working |
| 5 Harden | T+95 → T+110 | Accessibility, review, autopilot run green |
| 6 Ship | T+110 → T+120 | Release zip, README, wizard, handoff report |

## Skills, by phase

Load each skill with the Skill tool at the step that names it. Only the skills listed here are in play for this build.

| Phase | Skill | Loaded by | Use it for |
|---|---|---|---|
| 0 | `mattpocock-skills:research` | Sonnet research agent | Checking Apple API facts against primary docs, in the background |
| 1 | `mattpocock-skills:grilling` | You (Opus) | The decision grill, every question asked as an MCQ (see Phase 1) |
| 2 | `mattpocock-skills:domain-modeling` | You (Opus) | `GLOSSARY.md` and ADRs |
| 2, 4 | `mattpocock-skills:codebase-design` | You (Opus) | Deep-module interfaces, the Core/App seam, the `AppModel` view API |
| 2 | `mattpocock-skills:prototype` | Sonnet spike agent | Throwaway Vision spike on the stock clip. You read the numbers. |
| 3 | `mattpocock-skills:tdd` | Sonnet Core agent | Red-green on every Core module |
| 3–5 | `mattpocock-skills:diagnosing-bugs` | You (Opus) | Any failure you can't explain within 5 minutes |
| 4 | `emil-design-eng` | Both Sonnet surface agents | Panel polish, motion values, the details |
| 4 | `unslop-ui` | Both Sonnet surface agents | Guard every view against generic AI-UI patterns |
| 4 | `dataviz` | Sonnet windows agent | Drift sparkline and the Today stats |
| 4 | `ui-sound-design` | Sonnet panels agent | Chime fidelity (port the exact parameters to AVAudioEngine) |
| 5 | `accessibility` | Sonnet audit agent | VoiceOver and keyboard audit (apply its checklist to AppKit/SwiftUI) |
| 5 | `game-feel` | Sonnet audit agent | Only its event×channel audit: every event reaches the user through the right channel. Add no "juice". |
| 5 | `code-review` with arg `medium` | Sonnet review agent | Correctness review of the diff since the Phase 2 commit |
| 5 | `mattpocock-skills:code-review` | Sonnet review agent | Standards and Spec review against this file and `DECISIONS.md` |
| 5 | `run` | Sonnet agent | Driving the app and looking at each surface |
| 5 | `simplify` | Sonnet agent | Only if at least 8 minutes remain before T+110 |
| 6 | `mattpocock-skills:wizard` | Sonnet ship agent | Script for the steps only a human can do |
| 6 | `mattpocock-skills:writing-for-agents` | Sonnet ship agent | The app's `CLAUDE.md` |

## Questions to the user: MCQ only

Every question you ask the user in this session, in the grill or later, goes through the **AskUserQuestion** tool as multiple choice:

- 1–4 questions per call, 2–4 options per question, `header` of 12 characters or fewer.
- Put your recommended option first and end its label with ` (Recommended)`.
- Each option's `description` states the consequence, including any time cost ("+10 min").
- Use `preview` for layout choices (an ASCII mockup of a panel or popover).
- Use `multiSelect: true` only for "which of these extras" questions.
- "Other" is added automatically, so don't add it yourself.

Facts are your job. Look them up with a Sonnet agent (see Model routing), and never ask the user something the environment can answer. Decisions are the user's. Outside the grill, ask only when you are blocked on a real decision. Otherwise take the recommended path and log it in `DECISIONS.md` as `defaulted`.

---

## Phase 0: Orient (T+0 → T+5)

1. Run `date` and log T+0.
2. Read these sources, in this order. They are the product's single source of truth.
   - `README.md` and `SOURCES.md`: claims you may and may not make, and the honesty notes.
   - `1_Abstract/Unturtle_Abstract.txt` and `1_Abstract/Unturtle_Devpost_Story.md`: product promise and challenges already solved.
   - `3_Video_Pitch/Unturtle_Video_Script.txt`: the demo story judges expect.
   - `2_Pitch_Deck/Unturtle_Pitch_Deck.pptx`: read the slide text and speaker notes by unzipping `ppt/slides/*.xml` and `ppt/notesSlides/*.xml`. The PDF copy is corrupt.
   - `4_Prototype/src/detector.js`, `policy.js`, `pose.js`, `main.js`, `demo.js`, plus `index.html` and the `:root` tokens in `styles.css`. This is the behavioural spec.
3. Create `5_Mac_App/`, run `git init` there, and add `.gitignore` (`build/`, `*.xcodeproj/xcuserdata`, `.DS_Store`, `dist/`).
4. Spawn a **background** Sonnet agent (`general-purpose`, `model: "sonnet"`, `run_in_background: true`) that loads `mattpocock-skills:research`. Ask it to verify the following for the Xcode 27.2 / macOS 27.2 SDK, and to write `5_Mac_App/docs/research/macos-apis.md`, marking anything it couldn't confirm as `UNVERIFIED`:
   - `VNDetectHumanBodyPoseRequest`: joint names, lower-left coordinate origin, confidence range, cost per frame.
   - `MenuBarExtra` with `.window` style.
   - A non-activating `NSPanel` that floats over full-screen apps without taking focus.
   - `AVCaptureSession` presets on Mac cameras.
   - `SMAppService.mainApp`.
   - `SecTaskCreateFromSelf` / `SecTaskCopyValueForEntitlement`.
   - `NSAccessibility` announcement posting.
   - Sandbox entitlements for the camera.
   - `AVPlayerItemVideoOutput` frame pulling.
   - Anything here deprecated in the macOS 27 SDK.

**Done when:** T+0 is logged, every source above has been read, the repo exists, and the research agent is running. Don't wait for it to finish.

## Phase 1: Grill (T+5 → T+17)

Load `mattpocock-skills:grilling` and follow its method: a design tree, rounds of the current frontier, and facts sent to subagents. **Replace its text question format with AskUserQuestion calls, following the MCQ rules above.** One frontier round may take several AskUserQuestion calls if it has more than 4 questions. You run the grill yourself, on Opus. Every fact-finding subagent the skill dispatches is a Sonnet agent.

- Seed the tree with the question bank below, and add a question only where you find a real fork it misses.
- Limits: at most 3 rounds and 12 questions in total. Anything left unasked takes its recommended answer and is logged as `defaulted`.
- Finish with one closing MCQ: "Lock these N decisions and start building?", with the options `Lock and build (Recommended)` and `Change one first`.

### Question bank

| # | Header | Question | Options, recommended first |
|---|---|---|---|
| 1 | App shape | How should Unturtle live on the Mac? | Menu bar only, no Dock icon, windows on demand · Dock app with a main window and a menu bar item |
| 2 | Prompts | Where do nudges and break suggestions appear? | Unturtle's own floating corner panels that never take focus, plus a VoiceOver announcement · macOS Notification Center · Both |
| 3 | Min macOS | Lowest macOS version to support? | macOS 14 Sonoma (`@Observable`, `MenuBarExtra`, `SMAppService`) · macOS 15 · macOS 26+ |
| 4 | Internals | Include the "Inside Unturtle" window (camera preview, skeleton, drift graph, ladder, policy log) from the prototype's side panel? | Yes, hidden by default and opened automatically in demo mode · Always available but never automatic · Skip |
| 5 | Baseline | Keep the calibrated baseline between launches? | Save the 4 baseline numbers and any false-alert adjustment locally, and offer Recalibrate · Calibrate on every launch |
| 6 | Meetings | How does meeting mode turn on? | Manual toggle only · Manual, plus automatic hold while any app is using the microphone (CoreAudio `kAudioDevicePropertyDeviceIsRunningSomewhere`, +10 min) |
| 7 | Look | Visual style? | Brand palette with light and dark variants · Brand light only · Native system styling |
| 8 | Edge glow | The prototype puts a 6 px coral edge around the screen at levels 1–2. On the Mac? | Settings toggle, off by default · On by default · Skip |
| 9 | Proto bugs | Two prototype policy bugs (F1, F2 below). Fix or port them as they are? | Fix both, with tests · Port bug-for-bug |
| 10 | Signing | How should the app be signed? | Ad-hoc, with camera permission reset via `tccutil` when it re-prompts · Your Apple Development team (Team ID via Other) |
| 11 | Login | Start at login? | Settings toggle, off by default · On by default · Skip |
| 12 | Extras | Which extras, if time allows? (multiSelect) | App icon from the turtle glyph · Global hotkey to act on the current prompt · History export as CSV · None |

**Done when:** `5_Mac_App/DECISIONS.md` lists every question with its chosen option, the consequence, and whether it was answered or `defaulted`, and the user has picked "Lock and build". Commit with message `phase 1: decisions`.

## Phase 2: Model, design, spike (T+17 → T+30)

Dispatch the spike (step 3) first, so it runs while you do steps 1 and 2.

1. **`mattpocock-skills:domain-modeling`** (you, Opus). Write the glossary in the location that skill uses. Use these terms exactly in code, UI and docs: Baseline, Calibration, Steady sample, Features, Drift, Alert line, All-clear line, Persistence window, Ladder, Level (0–4), Nudge, Chime, Break suggestion, Break, Movement signal, Meeting mode, Snooze, Cooldown, False alert, Policy log, Reason, Event summary, Sim clock, Demo mode, Autopilot. Write 3 ADRs:
   - Apple Vision instead of MediaPipe. The deck said Tauri, and the user chose a native Mac app.
   - A transparent, rule-based policy instead of a learned one.
   - App Sandbox with no network entitlement, as proof of privacy the OS enforces.
2. **`mattpocock-skills:codebase-design`** (you, Opus). Fix the module interfaces in the Architecture section below. The seam is `Landmarks` (top-left-origin points with confidences). Everything below it is the App target, impure: camera, Vision, UI. Everything above it is `UnturtleCore`, pure and fully testable. Pixel buffers never cross the seam.
3. **The Vision spike: a Sonnet agent with `mattpocock-skills:prototype`.** It writes `spike/vision_spike.swift`, runnable with `swift spike/vision_spike.swift ../4_Prototype/assets/demo-camera.mp4`. The clip is 1366×720, 24 fps, 25.75 s. The spike should:
   - Read every 2nd frame with `AVAssetReader`.
   - Run `VNDetectHumanBodyPoseRequest`, flip y to a top-left origin, and compute `features()` exactly as `pose.js` does.
   - Print one row per 0.5 s: time, the confidences of nose/lSh/rSh/lEar/rEar, `neck`, `nose`, `plausible`.
   - From the rows over 0.3–9.0 s, compute a baseline, then print the raw drift for 11.2–18.2 s and for 18.2 s to the end.
   - The agent writes the raw rows to `docs/spike-vision.md`. You (Opus) read them and append a **Decision** section that answers three things:
     - Which Vision confidence value replaces MediaPipe's `vis > 0.6` and `vis > 0.5` gates (pick it from the observed distribution).
     - Whether 11.2–18.2 s reads as drift above 12%.
     - Whether the clip after 18.2 s produces implausible or no pose ("away").

   If Vision can't produce plausible seated poses on this clip, stop and ask the user one MCQ with the fallbacks. Recommend lowering the confidence gate with ear fallback first.

**Done when:** the glossary and 3 ADRs exist, the interfaces are written as Swift protocol or type stubs, and `docs/spike-vision.md` answers all three questions with numbers. Commit with message `phase 2: model + spike`.

## Phase 3: Core + tracer bullet (T+30 → T+65), two parallel tracks

### Track A: `UnturtleCore`, delegated to a Sonnet agent

Spawn one Sonnet agent (`general-purpose`, `model: "sonnet"`). It owns `Packages/UnturtleCore/**` and nothing else, and it does not commit; you commit. Brief it with:

- This file's **Core spec** section.
- `docs/spike-vision.md`.
- The paths of `4_Prototype/src/detector.js`, `policy.js` and `pose.js`.
- An instruction to load `mattpocock-skills:tdd`.

Its work:

1. Write `Packages/UnturtleCore` as a SwiftPM library: Swift 6 language mode, macOS 14, tests in Swift Testing (`import Testing`). It must not import AppKit, SwiftUI, AVFoundation or Vision.
2. Go red-green through every test in **Core tests** below.
3. **JS parity.** Copy `detector.js` and `policy.js` unchanged to `tools/js/*.mjs`. Write `tools/gen-golden.mjs`, which feeds 4 deterministic scenarios into the JS and writes `Tests/UnturtleCoreTests/Fixtures/golden-*.jsonl`. Each line is `{t, d, state, drifting, level, log?}` at 30 Hz with dtReal = 1/30. The scenarios avoid the paths changed by F1 and F2:
   1. Continuous drift at −16%, sound on, no responses: 0 → 1 → 2 → 3 → hidden → cooldown → 1.
   2. Drift → level 1 → `dismiss-nudge` → 3-minute cooldown → drift → level 3 with the dismissal reason → `start-break` → `break-done`.
   3. Drift → level 1 → `false-alert` → the trigger rises to 0.14.
   4. Sound off: 1 → 3 after 2 minutes.

   The generator copies what `main.js` does around the policy: it skips `policy.tick` during a break, starts a new `DriftDetector` after one, and calls `det.markFalseAlert()` before `respond("false-alert")`. The Swift tests replay the same feature streams and assert, at every step, equal `level`, `state` and `drifting`, `d` within 1e-9, and identical log text (demo clock labels).

**Track A is done when:** `swift test` passes with every listed test, including the 4 parity tests, and the subagent reports the test count.

### Track B: app shell and tracer bullet

1. **Scaffold: a Sonnet agent**, started at the same time as Track A. It owns `project.yml`, `Unturtle/Resources/**` and `Unturtle/UI/Theme.swift`.
   - It builds the asset catalog: colour sets from the Theme section, plus `turtle-up`, `turtle-down` and `turtle-off` template SVGs taken from `index.html:181-206`.
   - It writes `Theme.swift`: colours, fonts and spacing tokens.
   - It is done when `xcodegen generate && xcodebuild … build` succeeds on an app that is just a placeholder `MenuBarExtra`.

   Spec for `project.yml`, written by XcodeGen:
   - Target `Unturtle`, macOS app, deployment target from DECISIONS (default 14.0), bundle id `com.unturtled.Unturtle`.
   - Swift 6, `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`.
   - Local package dependency `Packages/UnturtleCore`.
   - `CODE_SIGN_IDENTITY = "-"` unless DECISIONS says otherwise, `ENABLE_HARDENED_RUNTIME = YES`.
   - Entitlements: `com.apple.security.app-sandbox` and `com.apple.security.device.camera`, and nothing else.
   - Info.plist: `LSUIElement` (per decision 1), `NSCameraUsageDescription` = "Unturtle reads camera frames on this Mac to notice when your head drifts forward. Frames are dropped straight away and never saved or sent.", `ATSApplicationFontsPath = Fonts`.
   - Resources: the 4 Bricolage Grotesque TTFs from `4_Prototype/assets/fonts/`, and `demo-camera.mp4` copied from `4_Prototype/assets/`.
2. **Platform glue: you (Opus).** This is the integration risk, so it stays with you. Build in this order, so the tracer bullet comes together:
   1. `FrameSource`.
   2. `VideoFileFrameSource` playing the bundled clip.
   3. `PoseEstimator` (Vision → `Landmarks`).
   4. `AppModel` with the 30 Hz tick.
   5. `MenuBarExtra`, showing status, calibration progress and live drift %.
   6. The level 1 nudge panel host: the `NSPanel` subclass and its positioning, with placeholder content until Phase 4.

   Until Track A lands, stub the Core behind its interfaces. Swap the real Core in the moment it is green.
3. Then add `CameraFrameSource`, and the consent and calibration logic in `AppModel`. Their windows come in Phase 4.

**Phase 3 is done when:** `xcodegen generate && xcodebuild -project Unturtle.xcodeproj -scheme Unturtle -configuration Debug -derivedDataPath build build` succeeds. Launching `build/Build/Products/Debug/Unturtle.app/Contents/MacOS/Unturtle -demo 1 -speed 30 -calSpeed 4` should show calibration progress, then drift numbers in the menu bar popover, then the corner nudge, all driven by the real Core. Track A and the scaffold must also be green. You run these gate commands yourself, before committing. Commit with message `phase 3: core + tracer bullet`.

## Phase 4: Surfaces (T+65 → T+95)

1. **You (Opus), with `mattpocock-skills:codebase-design`:** write the view-facing API on `AppModel`. Every surface binds to it, and it is the contract the Sonnet agents build against.
   - Observable state: mode, status text, drift, state chip, level, reason, break tracker, log, Today stats, privacy counts, settings.
   - Action methods: `respond(_:)`, `startBreak()`, `endBreak(took:)`, `toggleMeeting()`, `pause()`, `recalibrate()`, `deleteHistory()`, and the others the surfaces need.

   Commit it before dispatching.
2. **Two Sonnet agents in parallel**, each owning disjoint files.
   - **Panels agent.** Owns `UI/Panels/**` and `System/Chime.swift`: the nudge, break card, break panel, toast, edge glow (if chosen) and chime. Loads `emil-design-eng`, `unslop-ui` and `ui-sound-design`.
   - **Windows agent.** Owns `UI/MenuBar/**` and `UI/Windows/**`: the menu bar popover and the Consent, Calibration, Today, Inside and Settings windows. Loads `emil-design-eng`, `unslop-ui` and `dataviz`.

   Each brief includes:
   - the Surfaces, Accessibility, Hard guardrails and Demo mode sections;
   - the `AppModel` API file and `Theme.swift`;
   - `4_Prototype/index.html` as the source of the copy.

   Each agent is done when `xcodebuild` succeeds and it has run demo mode and reported what it saw on every surface it owns.
3. **You (Opus):** integrate, then run demo mode yourself. Diagnose anything broken with `mattpocock-skills:diagnosing-bugs`. Send view-level fixes back to the agent that owns the file, using SendMessage so it keeps its context. Fix it yourself only when the fix crosses the seam.

**Done when:** every item in Acceptance A–C below works in a demo-mode run you watched, and each cut you made is logged in `BUILD_LOG.md`. Commit with message `phase 4: surfaces`.

## Phase 5: Harden (T+95 → T+110). Feature freeze is in effect.

1. **Four Sonnet agents, in parallel, all read-only.** Each returns findings as `file:line`, a failure scenario and a severity.
   - **Accessibility audit.** Loads `accessibility` and audits every view against the Accessibility section.
   - **Event×channel audit.** Loads `game-feel` and runs only its event×channel audit. The events are: level 1, level 2, level 3, break start, movement signal, back, confirm, skip, meeting on/off, pause, false alert and history delete. Each must reach a sighted user, a VoiceOver user and a keyboard-only user, and get no louder than the ladder allows.
   - **Correctness review.** Loads `code-review` with arg `medium`, on the diff since the Phase 2 commit.
   - **Spec review.** Loads `mattpocock-skills:code-review` against the Phase 2 commit, with this file and `DECISIONS.md` as the spec.
2. **You (Opus): triage.** Check each finding against the code, then decide whether it's real and whether to fix it now or list it.
   - Give the confirmed fixes, as an exact list, to one Sonnet fixer agent, or back to the agent that owns the file.
   - Fix the ones that cross the seam yourself.
   - List everything else under "Known issues" in the README.
3. **You (Opus): gate.** Run the build, `swift test`, and the autopilot (`-demo 1 -speed 30 -calSpeed 4 -autopilot 1`). The autopilot must print every MARK in order and exit 0 (see Demo mode). If there's time, a Sonnet agent with `run` can also drive the app and look at each surface.
4. **`simplify`, on a Sonnet agent**, only if at least 8 minutes remain before T+110. Re-run the gate afterwards.

**Done when:** the autopilot run is green, every confirmed review finding is fixed or listed, and Acceptance D passes. Commit with message `phase 5: harden`.

## Phase 6: Ship (T+110 → T+120)

Steps 1–4 go to one **Sonnet ship agent**. Its brief includes `BUILD_LOG.md`, `DECISIONS.md`, the autopilot output (with `INFERENCE_MS_AVG`) and the root `README.md`. Once it reports back, you check that the zip exists and the README has the measured number, then do step 5.

1. Do a Release build. Zip it with `ditto -c -k --keepParent Unturtle.app dist/Unturtle.zip`.
2. Write `README.md` covering:
   - What Unturtle is.
   - How to build, run and run demo mode.
   - Permissions, and resetting them with `tccutil reset Camera com.unturtled.Unturtle`.
   - The measured average inference ms per frame on this M4, as a real number from the Inside window. Don't reuse "~15 ms".
   - The honesty notes carried over from the root `README.md`.
   - "Not in this build" (your cuts) and "Known issues".
3. **`mattpocock-skills:wizard`.** Generate `scripts/first-run-wizard.sh`. It walks a human through the steps only a person can do:
   - Building, opening the app and granting the camera.
   - A 2-minute real-webcam smoke test: calibrate, lean in, see the nudge with `-speed 30`.
   - A VoiceOver pass: Cmd-F5, then hear the nudge announcement and confirm a break with the keyboard.
   - Setting a signing team, if they chose that.
4. **`mattpocock-skills:writing-for-agents`.** Write a short `5_Mac_App/CLAUDE.md`: the build and test commands, the Core/App seam, the privacy invariants, and pointers to `DECISIONS.md` and the ADRs.
5. Final commit with message `phase 6: ship`, then the handoff report (format at the end of this file).

---

# Reference

## Hard guardrails

1. **Frames stay on the capture queue.** A `CVPixelBuffer` is used inside the capture callback for exactly two things: the Vision request, and, only while the Inside window is visible, a single-slot preview holder that the next frame overwrites. Only a `Sendable` `Landmarks` value crosses to the main actor. Frames are never written, encoded, cached or retained beyond the next frame.
2. **There is no network.** App Sandbox is on, and the only entitlements are `app-sandbox` and `device.camera`. No `URLSession`, `Network.framework`, sockets, analytics, crash reporting or third-party code.
3. **Storage is limited to three things:** the baseline numbers and false-alert adjustment (if decision 5 says to keep them), settings in `UserDefaults`, and event summaries in `Application Support/Unturtle/events.json` while Keep history is on. "Delete my history" removes the file and clears it from memory.
4. **The user stays in control.** Levels 1–3 appear in non-activating panels that never take keyboard focus from the frontmost app. Nothing locks, dims or blurs the screen. Escalation stops at a break suggestion. The consent screen appears before the macOS camera prompt, and declining leaves the app usable with the camera off.
5. **Claims stay honest.** Copy UI text verbatim from `4_Prototype/index.html` and the `note()` / `reason` strings in `src/*.js`, changing "this laptop" to "this Mac". Unturtle is "a work-habit aid, not a medical device". No posture score, no health-outcome claims. In demo mode, label the stock clip on screen: "stock clip (Pexels 7279471) used as the camera feed", plus the demo timing.

## Architecture

```
5_Mac_App/
  project.yml                     XcodeGen
  Unturtle/
    App/        UnturtleApp.swift (MenuBarExtra + windows), AppModel.swift (@Observable, modes, 30 Hz tick)
    Capture/    FrameSource.swift, CameraFrameSource.swift, VideoFileFrameSource.swift, PoseEstimator.swift
    UI/         MenuBar/, Panels/ (Nudge, BreakCard, Breaking, Toast, EdgeGlow), Windows/ (Consent, Calibration, Today, Inside, Settings), Theme.swift
    System/     Chime.swift, SystemEvents.swift, PrivacyMeter.swift, LaunchAtLogin.swift, MicActivity.swift (only if decision 6 says so)
    Resources/  Assets.xcassets (colours, turtle glyphs as template SVGs, AppIcon), Fonts/, demo-camera.mp4, Info.plist, Unturtle.entitlements
  Packages/UnturtleCore/
    Sources/UnturtleCore/  Landmarks, FeatureExtractor, BaselineCalibrator, DriftDetector, InterventionPolicy,
                           BreakTracker, SimClock, EventSummary, HistoryStore, TodayStats, DemoDirector, Autopilot (script only)
    Tests/UnturtleCoreTests/ (+ Fixtures/golden-*.jsonl)
  tools/js/, tools/gen-golden.mjs, spike/, scripts/, docs/, DECISIONS.md, BUILD_LOG.md, README.md, CLAUDE.md
```

- **`FrameSource`.** A protocol that emits `(CVPixelBuffer, CMTime)` on a serial capture queue. Mark the capture-side types `nonisolated`, because the target defaults to MainActor. It is implemented by:
  - `CameraFrameSource`: `AVCaptureSession`, `.vga640x480` if `canSetSessionPreset` allows it (else `.medium`), BGRA, `alwaysDiscardsLateVideoFrames = true`.
  - `VideoFileFrameSource`: `AVPlayer` + `AVPlayerItemVideoOutput`, pulled at 30 Hz, with `seek(to:)` and a loop range `[a, b]` controlled by `DemoDirector`. When there is no loop and the clip ends, it keeps emitting the last frame.
- **`PoseEstimator`.** Runs `VNDetectHumanBodyPoseRequest` through `VNImageRequestHandler(cvPixelBuffer:orientation: .up)`, at no more than 15 analysed frames per second.
  - If there are several observations, keep the one with the widest shoulders.
  - Map nose, lEar, rEar, lShoulder, rShoulder, lElbow, rElbow, lWrist and rWrist into `Landmarks`, converting **y to a top-left origin (`y' = 1 − y`)** so `pose.js` math ports unchanged. A missing joint gets confidence 0.
  - Keep a rolling average of inference ms for the Inside window and the README.
- **`AppModel`.**
  - Modes: `consent | calibrating | monitoring | paused | break | off`.
  - A 30 Hz main-actor `Timer` (common run-loop mode) is the equivalent of the prototype's `requestAnimationFrame`. Each tick advances the sim clock by `dtReal × speed` (`calSpeed` during calibration, `dtReal` capped at 0.1 s). It then feeds the latest `Features` to the calibrator, detector, policy and break tracker. Features older than 1.0 s count as `nil`.
- **`SystemEvents`.** On screen sleep, system sleep, screen lock (`com.apple.screenIsLocked`) or a session switch, stop the capture session. On return, restart it with a fresh `DriftDetector` that keeps the same baseline.
- **`PrivacyMeter`.** Counts frames read. Frames saved is the constant 0. It reads the network entitlement at runtime with `SecTaskCreateFromSelf` and `SecTaskCopyValueForEntitlement("com.apple.security.network.client")` and shows "network: none (sandbox)" when it is absent. It also shows "landmarks kept: last frame only".

## Core spec

`4_Prototype/src/*.js` is the source of truth. This table is a cache of it. If they disagree, the JS wins, except for F1 and F2.

**Features** (`pose.js:42-56`, top-left coordinates):

- `sw = hypot(lSh − rSh)` and `shY = mean(lSh.y, rSh.y)`.
- `earY` is the mean of both ears. *Mac change:* if exactly one ear has confidence ≥ the spike's gate, use that ear alone.
- `neck = (shY − earY)/sw` and `nose = (shY − nose.y)/sw`.
- `tilt` is the shoulder-line angle, normalised to ±90°.
- `vis = min(nose, lSh, rSh, max(lEar, rEar))`.
- `plausible = sw > 0.04 && 0.15 < neck < 2.5 && nose > 0.05 && shY < 0.97`.

**Calibration** (`detector.js:6-20`):

- Lasts 20 s on the sim clock.
- A steady sample is `plausible && vis > GATE_STEADY` (the spike's replacement for 0.6).
- With fewer than 10 samples, the result is `nil` and the UI shows the toast "Couldn't see you clearly. Try more light or move the laptop back." and restarts.
- The baseline is the median of `neck`, `nose`, `shY` and `tilt`.

**DriftDetector** (`detector.js:22-59`):

| Quantity | Value |
|---|---|
| Raw drift | `1 − (neck/b.neck + nose/b.nose)/2` |
| Smoothing | `d += (raw − d)·(1 − exp(−dtReal/0.45))` |
| Accumulation | Above trigger: `acc += dtSim`, `recAcc = 0`. Otherwise: `acc = max(0, acc − 0.5·dtSim)` |
| Alert line | `trigger` 0.12 |
| Drifting | Starts when `acc ≥ 90` s |
| All-clear | Drifting ends after `recAcc ≥ 20` s with `d < 0.06`, and resets `acc` |
| Not ok (`!plausible` or `vis ≤ gate`) | `lost += dtSim`. State is `unsure`, or `away` once `lost > 25` s |
| Stood | Set when `vis > GATE_STOOD && shY < b.shY − 0.08` |
| `markFalseAlert` | `trigger = min(trigger + 0.02, 0.30)` and resets `acc` and `drifting` |
| States | `ok`, `drift`, `unsure`, `away` |

**InterventionPolicy** (`policy.js`, MIN = 60 sim seconds):

- In meeting mode (held), nothing changes. Turning meeting mode on hides every prompt and sets the level to 0.
- If the detector is `unsure` or `away`, there is no escalation.
- If the user isn't drifting and the level is 1 or 2, go to level 0 and log "Back near your baseline. Nudge cleared on its own."
- At level 0 while drifting, outside any cooldown or snooze:
  - If the last nudge dismissal was less than 60 minutes ago, go to **level 3**. The reason is "You dismissed the nudge at HH:MM. Repeating it won't help…"
  - Otherwise go to **level 1**. The reason is "Your head has been about N% lower than your own baseline for 1½ minutes."
- Level 1 shown for 2 minutes: go to level 2 (one chime), or to level 3 if sound is off.
- Level 2 shown for 2 minutes: go to level 3. The reason is "You've stayed leaned in through a nudge and a chime."
- Level 3 shown for 6 minutes: go to level 0 with a 10-minute cooldown, and escalate no further.

User responses:

| Response | Effect |
|---|---|
| `dismiss-nudge` | 3-minute cooldown, `lastDismissAt = now`, level 0 |
| `start-break` | Level 4 |
| `later` | 20-minute snooze |
| `dismiss-break` | 15-minute cooldown, or 45 minutes from the second dismissal on |
| `break-done` | 10-minute cooldown, and `lastDismissAt` resets |
| `break-skipped` | 10-minute cooldown |
| `false-alert` | 5-minute cooldown, plus `markFalseAlert` |

Every transition writes the exact `note()` text from `policy.js` and `main.js` to the Policy log, flagged `hi` where the JS flags it.

**Fixes** (only if decision 9 says to fix them):

- **F1.** The level 3 six-minute timeout must also fire after the drift has cleared. In the JS, `policy.js:30-36` returns before the check at `:62`, so the card can stay up forever.
- **F2.** Freeze ladder timers for real while the detector is `unsure` or `away`: add `dtSim` to `shownAt`. `policy.js:27` is a no-op, so after 5 minutes away the ladder jumps a level the moment you return.

**BreakTracker** (`main.js:155-185`):

- A 120 s countdown on the sim clock.
- Three movement signals: **Stood up** (detector `stood`), **Away from the desk** (state `away`), **Back in your seat** (state `ok` or `drift`, counted only after away).
- When the user is back, the title becomes "Welcome back. Take one?" and the log says "Seated pose is back. Asking you, not assuming."
- It never confirms on its own. "I took a break" or Enter means done; "Skip" means skipped. Either way, a fresh `DriftDetector` starts with the same baseline.

**EventSummary and HistoryStore:**

- An event is `{bucket, level, action}`. The bucket is the 5-minute floor of the wall-clock time (sim clock in demo mode), never an exact time.
- `action` is one of: `shown`, `dismissed`, `marked wrong`, `snoozed`, `accepted`, `confirmed by you`, `skipped`.
- `TodayStats` counts prompts, confirmed breaks, snoozed, dismissed and marked wrong.

**SimClock labels:**

- Real mode: wall clock `HH:mm`.
- Demo mode: 10:40 plus sim seconds, matching `fmt()` in `policy.js:110`.

### Core tests (the minimum set)

- **FeatureExtractor:**
  - An upright fixture is plausible.
  - A head below the shoulders, or `sw < 0.04`, is implausible.
  - Scaling every point by 0.5 about the centre leaves `neck` and `nose` unchanged (within 1e-9).
  - The single-ear fallback works.
- **BaselineCalibrator:**
  - Finishes at 20 s on the sim clock.
  - Returns `nil` with fewer than 10 steady samples.
  - The median is correct.
  - The visibility gate excludes low-confidence frames.
- **DriftDetector:**
  - Not drifting at 89 s, drifting at 90 s.
  - The half-rate decay.
  - Hysteresis: still drifting at d = 0.09, clear after 20 s below 0.06.
  - `unsure` turns to `away` after 25 s.
  - `stood`.
  - The false-alert cap at 0.30.
- **InterventionPolicy:**
  - One test per rule and per response above.
  - Meeting mode holds the ladder.
  - Sound off goes from level 1 to level 3.
  - The second break dismissal gives a 45-minute cooldown.
  - The level 3 reason mentions the dismissal time.
  - F1 and F2.
- **BreakTracker:** the signal order, "back only after away", and no automatic confirmation.
- **HistoryStore:** disabled means nothing is written, delete removes the file, and buckets are 5-minute floors.
- **DemoDirector:** the right segment for each phase (see Demo mode).
- **JS parity:** the 4 golden scenarios.

## Surfaces

The copy comes verbatim from `4_Prototype/index.html`, with "laptop" changed to "Mac".

- **Menu bar item.** A template turtle glyph built from the `turtle-up` / `turtle-down` paths in `index.html:181-206`: up while fine, down at level 1 or higher, dimmed when paused or off. The popover contains:
  - A status pill: "Camera off", "Monitoring on · calibrating", "Monitoring on", "Meeting mode · prompts held", "Paused · camera not read" or "Monitoring on · break".
  - The drift % and a state chip ("fine", "drifting", "not sure · no alert", "away from desk").
  - A **Current prompt** section that mirrors the active panel's buttons, so keyboard and VoiceOver users can act on it.
  - Buttons: Pause/Resume, Meeting mode (pressed state), Recalibrate, Today, Inside Unturtle, Settings, Quit Unturtle.
  - A privacy line: "On-device · frames read N · saved 0 · network: none".
- **Consent window.** Appears on first launch and from the "Turn on camera…" menu item.
  - Copy from `index.html:86-101`.
  - "Turn on camera" calls `AVCaptureDevice.requestAccess`. If access is denied, explain why and offer a button that opens `x-apple.systempreferences:com.apple.preference.security?Privacy_Camera`.
  - "Not now" sets the mode to `off`.
- **Calibration window.** Copy from `index.html:104-111`. Shows a progress bar and `N / 20 s · steady samples M`.
- **Nudge panel (levels 1–2).** A non-activating `NSPanel`: `[.nonactivatingPanel, .borderless]`, `.floating` level, `[.canJoinAllSpaces, .fullScreenAuxiliary]`, inset 20 pt from the top-right of the active screen's `visibleFrame`.
  - Content: the turtle-down glyph, "Head's drifting forward", "Sit back when you get a second.", and the actions **Dismiss** and **Not slouching**.
  - Level 2 adds a 2 pt coral outline, the subtitle "Still drifting. One chime, that's all.", and plays the chime once.
- **Break card (level 3).** Same panel style.
  - Content: "Want a two-minute movement break?", "You've been leaning in for a while.", the buttons **Start break** (primary), **Remind me in 20 min** and **Dismiss**, and a "Why am I seeing this?" disclosure showing `policy.reason`.
- **Break panel (level 4).** Becomes key, because the user chose it.
  - A "Break" title and an `m:ss` countdown.
  - The text "Stand, roll your shoulders, look at something far away. Seated works too."
  - The 3 signal rows with ticks, and the fine print "Coarse camera signal. It supports your answer; it doesn't prove anything."
  - **I took a break** (default button, Enter) and **Skip**. Done shows the toast "Nice. Back to it."
- **Toast.** A small panel that disappears after 2.6 s.
- **Today window.**
  - The 5 stats and the last 7 events (bucket, level N, action), or "History is off or empty".
  - A Keep history toggle and a **Delete my history** button (toast: "History deleted from this Mac.").
  - The fine print "Not a posture score. Not medical advice. If something hurts, see a professional."
- **Inside Unturtle window.** A port of the prototype's `<aside>`:
  - **Camera preview** with bones (`main.js:251`): green `--skin`, coral while drifting.
  - **Baseline ghost lines**, "yours" dashed white against "now".
  - **Big drift number** and its chip.
  - **Sparkline** of the last 240 samples, taken every 80 ms, with the alert line (current trigger, coral dashed) and all-clear line (0.06, green dashed).
  - **Confidence**.
  - **Ladder**: 0 Observe, 1 Corner nudge, 2 Soft chime, 3 Suggest a break, 4 Confirm the break.
  - **Policy log**: the last 5 entries, `hi` ones emphasised.
  - **Privacy bar**.
  - **Avg inference ms**.
  - **Camera label**: the stock-clip label and "Demo timing ×30 · 1 s here = 30 s of real use" in demo mode.
- **Settings window.** Sound (chime), Keep history, plus Launch at login and Edge glow if the decisions include them. An About section lists Team Unturtled and its three members, with Pranav Bhaven Savla as Team Lead.
- **Chime.** Sine tones at 660 Hz, then at 880 Hz starting 0.18 s later. Each ramps from 0 to gain 0.08 over 30 ms and decays exponentially to 0.0001 over 0.9 s (`main.js:203-215`). Render it once into an `AVAudioPCMBuffer` and play it with `AVAudioEngine`.
- **Theme.**
  - Colours from `styles.css:8-21`: paper `#F4EFE5`, paper-2 `#EAE3D4`, ink `#1B241F`, muted `#6B6E64`, line `#D8CFBE`, green `#1F5C43`, shell `#2F7A55`, skin `#9DC48A`, coral `#E05A37`, coral-ink `#B8411F`.
  - Cards are white with 14 pt corners. Primary buttons are green with white text.
  - Bricolage Grotesque for UI text (800 weight for titles). SF Mono for numbers and the log.
  - If decision 7 calls for dark variants, derive them from the video's dark scenes (background `#1B241F`, text `#F4EFE5`, accent `#9DC48A`, coral unchanged) and keep every text pair at a contrast of 4.5:1 or higher.
  - Panels enter with a fade and an 8 pt slide over 200 ms, ease-out, with no bounce. With Reduce Motion on, they fade only.

## Demo mode and autopilot

Launch arguments come from the `UserDefaults` argument domain: `-demo 1` (use the bundled `demo-camera.mp4` instead of the camera), `-speed 30`, `-calSpeed 4` and `-autopilot 1`.

**`DemoDirector`** is pure Core. It maps app phase to clip segment, following `demo.js`:

- **Calibrating:** play from 0.3 s.
- **Monitoring before the first break:** keep playing into 11.2 s, then loop [11.2, 18.2].
- **Break:** seek to 18.2 and play on, as she stands and leaves.
- **Away for 2.6 s real:** seek to 0.3 and loop [0.3, 9.0], as she is back at the desk.
- **After the break:** keep the [0.3, 9.0] loop.

**Autopilot** reproduces `demo.js` through `AppModel` actions, with no simulated clicks. It prints a `MARK <name> <seconds since start>` line to stdout and the run fails on any 60 s wait timeout. The steps:

1. Consent.
2. Calibrated.
3. Level 1.
4. Level 2.
5. Dismiss.
6. Level 3.
7. Open Why.
8. Start break.
9. Away.
10. Back.
11. Confirm.
12. Meeting on, then off.
13. Open Today.
14. End.

At the end it prints `INFERENCE_MS_AVG <n>`. It exits 0 if every mark arrives in order, and 1 otherwise. This is how you verify the whole flow without a human.

When you test the real camera, launch with `open Unturtle.app`. Running the binary directly from a terminal makes macOS give the camera permission to the terminal, not to Unturtle. Demo mode and autopilot don't use the camera, so running the binary directly is fine for them.

## Accessibility

VoiceOver and the keyboard are primary interfaces. Treat them as a release requirement.

- Every control's accessibility label matches its visible text. Icon-only elements get explicit labels. The menu bar item reads "Unturtle, <status>, <state chip>".
- Showing level 1, 2 or 3 posts `NSAccessibility` `.announcementRequested` with high priority and the panel's title and subtitle. Level 2's chime also plays.
- The **Current prompt** section in the popover makes every panel action keyboard- and VoiceOver-reachable without stealing focus from the user's work.
- In the break panel, VoiceOver focus lands on the title. Signal rows read as "Stood up, done" or "Stood up, not yet". Enter confirms.
- The camera preview and sparkline have accessibility values, for example "Head height 16% below your baseline, drifting".
- Every window works with Tab, Space and Enter alone. Esc closes the Today, Inside and Settings windows.
- Respect Reduce Motion and Increase Contrast.

## Acceptance (definition of done)

**A. Core**

- [ ] `cd Packages/UnturtleCore && swift test` is green. Test count logged.
- [ ] The 4 JS parity tests pass.

**B. Flow (demo mode, watched)**

- [ ] Consent → macOS prompt → calibration → monitoring.
- [ ] Level 1 nudge, then the level 2 chime.
- [ ] Dismiss, then level 3 with the dismissal reason under "Why".
- [ ] Break with all 3 signals ticking → "Welcome back. Take one?" → confirm → "Nice. Back to it."
- [ ] Meeting mode holds and hides prompts.
- [ ] Pause turns the camera light off (real camera) and shows "Paused · camera not read".
- [ ] Recalibrate works.
- [ ] Today shows the stats and events. Delete clears them.
- [ ] "Not slouching" raises the alert line on the sparkline by 2 points.

**C. Platform**

- [ ] Panels at levels 1–3 never take focus from the frontmost app. Test this while typing in TextEdit.
- [ ] Panels appear over a full-screen app and on every Space.
- [ ] Sleep and lock stop the camera, and wake resumes it.

**D. Privacy and verification**

- [ ] `codesign -d --entitlements - <app>` shows only `app-sandbox` and `device.camera`.
- [ ] `grep -rnE "URLSession|NWConnection|Network\.framework|socket\(" Unturtle Packages` returns nothing.
- [ ] The only file writes are in `HistoryStore`.
- [ ] Autopilot exits 0 with every MARK in order. Paste the MARK lines into `BUILD_LOG.md`.
- [ ] The Inside window shows frames read > 0, saved 0, and "network: none (sandbox)".
- [ ] The README has the measured ms per frame, and `dist/Unturtle.zip` exists.

**E. Model routing**

- [ ] `BUILD_LOG.md` lists every dispatched agent with its model.
- [ ] Every research, review and audit agent ran on Sonnet.
- [ ] No review or research skill was loaded in the Opus session.

## Cut list

Cut from the top of this list first, and log each cut in `BUILD_LOG.md` and in the README's "Not in this build":

1. Extras from decision 12.
2. Launch at login.
3. Edge glow.
4. Dark variants.
5. Automatic meeting mode from the microphone.
6. The Inside window's sparkline (keep the number and chip).
7. The skeleton overlay (keep the preview).

**Never cut:** consent, calibration, detection, nudge, chime, break card with Why, break flow with signals and confirmation, meeting mode, pause, recalibrate, Today with delete, the privacy meter, the sandbox with no network, demo mode, autopilot, the VoiceOver labels and announcements, and the Core tests.

## Handoff report (your final message)

1. What runs, in 5 bullets.
2. The exact commands to build, test, run, run demo mode and run autopilot.
3. Test count, the autopilot MARK timings, and the measured ms per frame.
4. Decisions, with `defaulted` ones marked.
5. Cuts and known issues.
6. The agent log: each subagent, its model, its task and its outcome.
7. What the human must do next: run `scripts/first-run-wizard.sh`.
