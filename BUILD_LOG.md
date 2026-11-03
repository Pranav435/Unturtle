# Unturtle for macOS: build log

## Clock

| Mark | Time (IST) | Note |
|---|---|---|
| T+0 | 14:42:01 | Start. Freeze T+95 = 16:17, hard stop T+120 = 16:42 |
| T+1 | 14:43 | Phase 0 done: sources read, repo initialised, research agent running |
| T+7 | 14:49 | Phase 1 done: 12 decisions locked (11 answered, 1 defaulted) |
| T+14 | 14:56 | Phase 2 done: glossary, 3 ADRs, Core interface stubs (Session as the deep module), spike decision (gates 0.4 / 0.3, single-ear fallback) |
| T+38 | 15:20 | Phase 3 done: Core 66 tests green, app builds, autopilot exits 0 with all 15 MARKs on the real Core + Vision |
| T+107 | 16:29 | Phase 6 done: `dist/Unturtle.zip` (Release, signed team UKGCS25ZFJ, entitlements app-sandbox + device.camera only), README, wizard, CLAUDE.md. Final commit |
| T+104 | 16:26 | Panel placement fixed and re-gated: 69 Core tests, autopilot pass (INFERENCE_MS_AVG 5.97), panels probed on screen at L1/L3+Why/break/toast. Phase 6 started |
| T+85 | 16:07 | Phase 5 gate green: 69 Core tests, autopilot pass (INFERENCE_MS_AVG 5.83), network grep empty, Release entitlements = app-sandbox + device.camera only |
| T+73 | 15:55 | Phase 4 done: all surfaces built and integrated; autopilot pass with evidence lines; light mode + edge glow checked by the architect; hotkey changed to ⌃⇧U at the user's request |

## Agents

| # | Name | Model | Task | Outcome |
|---|---|---|---|---|
| 1 | research-macos-apis | Sonnet (general-purpose, `mattpocock-skills:research`) | Verify 10 Apple API facts for the macOS 27.2 SDK → `docs/research/macos-apis.md` | Done. Key gotchas: `AVPlayerItemVideoOutput` copy API deprecated in 27 (use old API at 14 target, gate new); `.priority` takes `NSAccessibilityPriorityLevel.high.rawValue`; no public popover-dismiss API; screen-lock notification names and `SMAppService` under sandbox UNVERIFIED |
| 2 | env-facts | Sonnet (Explore) | Signing identities, Mac model, cameras, tool versions for the grill | Done. One Apple Development cert, team UKGCS25ZFJ; MacBook Air M4 16 GB; macOS 27.2; xcodegen 2.46.0; node 25.5 |
| 3 | vision-spike | Sonnet (general-purpose, `mattpocock-skills:prototype`) | `spike/vision_spike.swift` + raw rows in `docs/spike-vision.md` | Done in ~1 min. Vision finds a pose on every seated frame, about 7.1 ms/frame. rightEar always 0, so the single-ear fallback is needed; stood signal transient but present |
| 4 | scaffold | Sonnet (general-purpose) | `project.yml`, `Unturtle/Resources/**`, `Theme.swift`, placeholder app | Files done; could not finish the gate because `xcodebuild` hung in its sandbox (see Notes). Architect ran the build |
| 5 | core-tdd | Sonnet (general-purpose, `mattpocock-skills:tdd`) | `Packages/UnturtleCore/**`, `tools/js`, `tools/gen-golden.mjs`, 4 golden fixtures | Done: 66 tests in 9 suites incl. 4 JS parity, re-run green by the architect. No public API changes |
| 6 | panels | Sonnet (general-purpose, `emil-design-eng`, `unslop-ui`, `ui-sound-design`) | `UI/Panels/**`, `System/Chime.swift` | Done: Nudge (L1/L2 coral outline), Break suggestion with Why, Break panel with signal ticks and Enter default, toast, edge glow, chime rendered once into an `AVAudioPCMBuffer`. Build + autopilot pass, looked at each panel (dark). Found the toast zero-size bug in the host, which the architect fixed with a deferred re-fit |
| 7 | windows | Sonnet (general-purpose, `emil-design-eng`, `unslop-ui`, `dataviz`) | `UI/MenuBar/**`, `UI/Windows/**` | Done: menu bar label + popover, main window with Inside column, consent, calibration, Today, Settings. Build + autopilot pass. Looked at main/consent/calibration/Today captures (dark mode). Popover and light mode not seen. Ghost-line fix applied from the architect's forced-preview capture |
| 8 | a11y-audit | Sonnet (general-purpose, `accessibility`) | Read-only VoiceOver/keyboard/contrast audit | Done: 15 findings. Fix now: 1, 2, 3, 4, 5, 7, 9. Listed: 6, 8, 10, 15. Not issues: 12, 13 |
| 9 | event-channel-audit | Sonnet (general-purpose, `game-feel` event×channel only) | Read-only: every event reaches sighted/VO/keyboard users, never louder than the ladder | Done: nothing louder than the ladder. Architect fixed 2 (break-start announce + fresh panel for focus), 4 (toast under a leaving break panel), 5 (Skip / Not slouching now spoken), 11 (meeting/pause spoken). JS-faithful 3, 8, 9 and spec-defined 1, 6, 7 listed |
| 10 | correctness-review | Sonnet (general-purpose, `code-review medium`; its nested `/code-review` reviewed only the 4d0edee commit, so it reviewed the range by hand) | Read-only diff review since `4d0edee` | Done: 9 findings, no crashes or races. Architect fixed 1 (prompt actions guarded on mode + shown level; Start break while paused no longer resumes the camera), 2 (real-mode clock keeps up with the wall clock through pause/consent/lock/sleep via `Session.idle`, ladder timers held), 4 (in-flight frames dropped after stop), 5 (demo recalibrate after a break). 3 was already fixed. 6–9 listed in Known issues |
| 11 | spec-review | Sonnet (general-purpose, `mattpocock-skills:code-review`) | Read-only spec + standards review since `4d0edee` vs prompt.md + DECISIONS.md | Done: no high findings, no guardrail breaks. Fixed: 1, 2, 3, 5 (fixer) and 4 (architect). 7 recorded as a setting in DECISIONS. 6 and the Standards judgement calls left as is |
| 12 | fixer | Sonnet (general-purpose) | Apply 10 confirmed view-level fixes (contrast, Reduce Motion, Esc, labels) | Done: all 10. Drift-chip tint 0.06 (not 0.10) to reach 4.5:1 on paper. Build passed |
| 13 | ship | Sonnet (general-purpose, `mattpocock-skills:wizard`, `mattpocock-skills:writing-for-agents`) | README, `scripts/first-run-wizard.sh`, `CLAUDE.md`, then Release build + `dist/Unturtle.zip` after the gate | Done: README (measured 5.97 ms, 10 known issues), 6-stage wizard (`bash -n` OK), CLAUDE.md, Release zip 14.7 MB. Architect re-verified the zip's signature and entitlements, and corrected one line in CLAUDE.md (Session takes Features) |
## Cuts

None. Every item on the cut list (extras, launch at login, edge glow, dark variants, sparkline, skeleton) shipped. Automatic meeting mode from the mic was not chosen in the grill (decision 6), so it isn't a cut.

## Notes

- **xcodebuild hang (diagnosed, Opus).** In place inside `~/Documents`, `xcodebuild` blocked forever in `NSFileCoordinator coordinateReadingItemAtURL` → `_blockOnAccessClaim` (sampled stack). A copy of the project outside `~/Documents` got past that point at once, so the cause is coordinated reads on the iCloud-managed Documents path from this agent environment. `scripts/build.sh` builds from a mirror in `$TMPDIR` and copies the `.app` back to `build/Build/Products/<Config>/`. `UNTURTLE_BUILD_IN_PLACE=1` builds in place.
- **Panel crash (diagnosed, Opus).** Overriding `FloatingPanel.setFrame` to keep the top-right corner fixed re-entered Auto Layout during a SwiftUI render, and the stack overflowed in `NSISEngine`. Fix: no override, no auto-sizing. `fit()` sizes the panel from `fittingSize`, deferred to the next main-queue turn.
- **Asset symbol clash.** `turtle-up-color` collided with the generated `turtleUp` symbol, so the colour glyphs are now `mascot-up` / `mascot-down`.
- **Deviation, logged (defaulted).** After a break or wake, the fresh `DriftDetector` keeps the False-alert-raised Alert line. The JS resets it to 0.12. Recalibrating resets it.
- **Deviation, logged (defaulted).** Consent copy "Pause or quit any time from the top bar." becomes "from the menu bar."
- **Screensaver during the build (15:25).** The display sat behind a full-screen idle screensaver (console not locked) with a stale crash dialog from the 15:18 crash. Full-screen `screencapture` showed only that. `scripts/window-shots.sh` captures each Unturtle window by id (`screencapture -l`), which works while covered. The camera preview stays black in those captures because the occluded window correctly empties the preview slot (guardrail 1). The architect verified the preview path with a throwaway forced-preview build, then reverted it (`[DEBUG-prev1]`, removed).
- **Autopilot vs live typing (15:38).** One autopilot run failed waiting for "away": the user was back at the Mac (HID idle 0 s, Safari frontmost). The Break panel becomes key when a break starts, as the spec says, so a real Return key press confirmed the break early. Not a logic bug. Run the autopilot hands-off. Listed in the README's Known issues.
- **Light mode and edge glow** were checked by the architect in a forced-preview, `-NSRequiresAquaSystemAppearance YES -edgeGlow 1` run. Panels, main window and Inside column render correctly. Edge glow shows a full-screen click-through window at levels 1–2.
- **Panels off-screen (found 16:08, once the screen was visible).** A window-bounds probe showed the nudge at x=1450, 420 pt wide, on a 1470 pt screen: `fittingSize` was 0 before the first layout, so the panel hung off the right edge. Every earlier per-window capture looked fine because `screencapture -l` ignores position. Fixed with `sizeThatFits`, a re-anchor after self-resize, and delayed re-fits. A second symptom: re-fits interrupted the window fade/slide animations, which left a card at partial alpha and a Break panel that was never ordered out. Letting `NSHostingController` drive the size (`preferredContentSize`) crashed in `NSISEngine` again, so it was reverted. Panels now show and hide instantly, and the spec's 200 ms fade + 8 pt slide is listed as a known issue. Re-probed: nudge 420×143 at x=1030, card with Why 440×285, Break panel 440×334, toast after confirm, all on screen with the right edge 20 pt in.
- **Focus check (Acceptance C) — PASS** at 16:08 (`scripts/focus-check.sh`): TextEdit stayed frontmost at level 1, level 2, level 3 and with Why open.
- **Skipped optional steps.** `simplify` (Phase 5 step 4) was skipped: fixing the panel bug took the slack, and less than 8 minutes remained before T+110. The optional `run` agent was replaced by the architect's own window-bounds probes and screenshots.
- **Installed and verified live (16:30–16:44).** Installed from `dist/Unturtle.zip` to `/Applications/Unturtle.app`. `codesign --verify --deep --strict` OK. Entitlements app-sandbox + device.camera only. The network grep returns nothing. Opened with `open`. Driven through macOS UI scripting (AXPress), with a CoreMediaIO probe (`kCMIODevicePropertyDeviceIsRunningSomewhere`) standing in for the camera light:
  - The real webcam streams while monitoring (`MacBook Air Camera: running=1`).
  - **Pause** → "Paused · camera not read", preview black, camera `running=0`. **Resume** → `running=1`.
  - **Recalibrate** → the Calibration window ran 20 s on the live webcam, then "Baseline set from … steady samples".
  - Live drift readings (−10%, −12%, chip "fine") once both shoulders were in frame. With only the head in frame Vision reports confidence 0 and the app stays at "not sure · no alert", as designed.
- **Accessibility gap found live.** System Events showed the main window's custom-styled buttons as role only (no AXTitle/AXDescription). Every custom-styled button now restates its visible title (`a11yTitle`, 30 buttons). System Events still can't read a description for them, so whether VoiceOver speaks the title is **unverified** and left to the wizard's VoiceOver pass.
- **Demo history.** Demo mode writes its event summaries to the same `events.json` (sim-clock buckets). "Delete my history" clears them.

### Final autopilot run (16:25, HEAD aaf5183)

```
AUTOPILOT start demo=true speed=30.0 calSpeed=4.0
MARK consent 1.8
MARK calibrated 6.8
MARK level1 15.6
MARK level2 19.7
MARK dismissed 21.1
MARK level3 27.1
MARK why 28.5
REASON You dismissed the nudge at 10:47. Repeating it won't help, so this time it's a break instead of another reminder.
MARK break 32.1
MARK away 33.9
MARK back 36.5
SIGNALS stood=true away=true back=true title=Welcome back. Take one?
MARK confirmed 38.2
MARK meeting-on 40.6
HELD true level=0 shown=0
MARK meeting-off 43.0
MARK today 43.9
MARK end 48.6
STATS prompts=3 breaks=1 dismissed=1 snoozed=0 wrong=0
INFERENCE_MS_AVG 5.97
INFERENCE_MS_ROLLING 5.98
FRAMES_READ 697
AUTOPILOT pass
```

### Phase 4 autopilot run (15:41)

```
MARK consent 1.8
MARK calibrated 6.8
MARK level1 15.8
MARK level2 19.8
MARK dismissed 21.2
MARK level3 27.2
MARK why 28.6
REASON You dismissed the nudge at 10:47. Repeating it won't help, so this time it's a break instead of another reminder.
MARK break 32.2
MARK away 33.9
MARK back 36.6
SIGNALS stood=true away=true back=true title=Welcome back. Take one?
MARK confirmed 38.2
MARK meeting-on 40.6
HELD true level=0 shown=0
MARK meeting-off 43.0
MARK today 44.0
MARK end 48.6
STATS prompts=3 breaks=1 dismissed=1 snoozed=0 wrong=0
INFERENCE_MS_AVG 9.77
INFERENCE_MS_ROLLING 10.36
FRAMES_READ 700
AUTOPILOT pass
```

### Phase 3 autopilot run (15:20)

```
MARK consent 1.8
MARK calibrated 6.8
MARK level1 15.7
MARK level2 19.7
MARK dismissed 21.1
MARK level3 27.2
MARK why 28.5
MARK break 32.1
MARK away 33.9
MARK back 36.9
MARK confirmed 38.6
MARK meeting-on 41.0
MARK meeting-off 43.4
MARK today 44.4
MARK end 49.1
INFERENCE_MS_AVG 11.71
FRAMES_READ 638
AUTOPILOT pass
```

# Phase 2: a better detector (Mon 2 Nov 2026, 17:00–20:16 IST)

Grilled with the user as multiple-choice questions (DECISIONS 13–33), then written up and built in one session. Opus did the grill, the Core rewrite, the app integration and triage; Sonnet agents did research, the capture side, the architecture sheet and the review.

## Agents

| Agent | Model | Task | Outcome |
|---|---|---|---|
| Vision facts | Sonnet | Measure 3D pose, face angles, eyes, identity APIs and registration cost on the stock clip | Done. 3D pose rejected (51 ms, template skeleton, +7 mm vs 9 mm spread); face rectangles kept. `docs/spike-vision-2.md`, `spike/vision_spike_2.swift` |
| Architecture sheet | Sonnet | Rewrite `../architecture.pdf` (Typst) for Phase 2 | Done, 2 pages. Nudge wording and two flagged claims corrected afterwards from the real copy |
| Capture side | Sonnet (worktree) | Every person + face per frame, 10 Hz, `drain()`, masked background registration, 15/30 fps | Done; gate passed in its worktree; copied into main, worktree removed |
| Review | Sonnet | Review the whole uncommitted Phase 2 diff | 10 findings, all fixed, each with a regression test (`RegressionTests.swift`); see Notes |

## Deviations

- **Slouch-derived Line rule.** The spec said a slouch must move a Posture ≥ 2× its floor before the Line moves halfway to it. On the stock clip the slouch moved Head drop 12% against a 7% floor, so the Line stayed at the 12% default, and the user's own slouch would only touch it. Now ≥ 1.25× the floor (DECISIONS sub-decisions).
- **Compute.** DECISIONS 21 expected about 8% of a core. Measured: about 12 ms per combined request in `unturtle-replay`, 18 ms in the app, so 12–18% at 10 Hz, about Phase 1's spend. Recorded in DECISIONS 21 and the spike doc.
- **Usual slouch → 5 s.** With Lines halfway to the calibration slouch, slouching that far again is "twice past the Line", so it nudges after 5 s, not 20. That follows from DECISIONS 23 + 29 as chosen; noted in the README.
- **Stock clip names Side lean.** In the clip's leaning-in section the head rolls 17° and the shoulder line tilts, more than the head drops (12%), so the demo's first nudge says "Leaning to one side". Left as measured.

## Gate (Debug, 19:52)

```
MARK consent 1.8
MARK calibrated 10.1
MARK level1 10.6
MARK level2 11.7
MARK dismissed 13.1
MARK level1-again 13.1
MARK dismissed-again 13.7
MARK level3 13.8
MARK why 15.1
REASON You've dismissed two nudges since 10:42. Another reminder won't help, so here's a break instead.
MARK break 18.7
MARK away 21.0
MARK back 23.6
SIGNALS stood=true away=true back=true title=Welcome back. Take one?
MARK confirmed 25.2
MARK meeting-on 27.7
MARK meeting-off 30.1
MARK today 31.0
MARK end 35.6
STATS prompts=4 breaks=1 dismissed=2 snoozed=0 wrong=0
AUTOPILOT pass
```

Release: same marks, `INFERENCE_MS_AVG 18.47`, `AUTOPILOT pass`.

## Replay (Release, 19:57)

```
scene                                       caught   detect   false  /hour   notes
Upright 30 min: glances, drinks, stretches  0/0      —        0      0.0
Head drop                                   1/1      4.0 s    0      0.0     named: Head drop
Leaning in                                  1/1      3.8 s    0      0.0     named: Leaning in
Sinking                                     1/1      3.8 s    0      0.0     named: Sinking
Side lean                                   1/1      14.3 s   0      0.0     named: Side lean
Far past the line                           1/1      3.7 s    0      0.0     back ×1; named: Head drop
Mild drift under the line                   0/0      —        0      0.0
Slouch, sit up, repeat                      2/2      4.1 s    0      0.0     back ×2; named: Head drop, Leaning in
Colleague beside you                        1/1      5.1 s    0      0.0     someone near; back ×1; named: Head drop
Camera moved                                0/0      —        0      0.0     scene: moved
Someone else in the seat                    0/0      —        0      0.0     someone else
Vision per frame (p50, warm-up dropped): 11.8 ms at 1366×720, 12.0 ms at 640×480
clip: leaning in caught after 10.5 s (Side lean); false prompts while seated: 0
REPLAY pass
```

## Notes

- `#expect` can't take a mutating call or an untyped arithmetic literal against an `Optional<Double>`; tests hoist them (`do { let ok = …; #expect(ok) }`).
- Review findings, all fixed:
  - (high) a Good moment with face-only samples force-unwrapped a nil shoulder height;
  - (medium) after a dismissal, the old drift's lead Posture could be prompted again while under its Line, so only Postures past their Line now open a prompt, and "Not slouching" ends the drift as Phase 1 did;
  - (medium) clearing a drift needed only *some* Posture calm, so shoulders leaving the frame read as "sat back up", and now the lead Posture must be seen and calm;
  - (medium) the camera-moved check went dead after any camera stop, so Pause-resume and wake now re-run the launch check, which takes a fresh reference and catches a lid moved while the camera was off;
  - (low) waking with a Nudge up counted a self-correction;
  - (low) recalibrating kept the after-break learning window and the tracker's state;
  - (low) a failed calibration said "Done";
  - (low) the camera prompt couldn't be answered while paused;
  - (low) Meeting mode didn't hold the camera prompt;
  - (low) a frame rate asked for before the camera's first start was lost.
- Found by screenshots, fixed:
  - The main window's Today strip paired five values with the six labels, so every count after "prompts" was misnamed, for VoiceOver too. Both Today views now read `AppModel.todayValues`.
  - The "yours"/"now" ghost labels overlapped at the preview's top edge.
- Not verified here, needs a person: the real webcam (frame-rate switching, background check on a real desk, launch check), the spoken calibration steps, VoiceOver on the new panels and Settings lines.

# Phase 3: guided breaks and a useful app

Started Mon 2 Nov 2026. Grill as MCQs (21 answered decisions, the rest defaulted: `DECISIONS.md` 34–54), then design (`docs/phase3-design.md`), interface stubs in Core and `AppModel`, and four parallel build tracks, each in its own git worktree off branch `phase3` (commit `b12d049`). Opus architects and integrates; every track, research task and document is a Sonnet agent.

| Time (IST) | Event |
|---|---|
| ~20:05 | Grill starts. Research agents dispatched. |
| 20:43 | Decisions locked. Design written. |
| 20:48 | Stubs compile (`swift build`, `./scripts/build.sh Debug` green). Branch `phase3`, commit `b12d049`. |
| 20:50 | Tracks A1, A2, B, C and the PDF dispatched. |

## Agents

| Agent | Model | Task | Outcome |
|---|---|---|---|
| research: break psychology | Sonnet | Compliance levers, music, desk moves, camera checkability, safe claims → `docs/research/break-psychology.md` | Done. Little direct evidence on compliance; reminder fatigue is the firm finding; 14 moves mapped to camera signals. |
| research: utility features | Sonnet | Features that make break/posture apps worth keeping; macOS feasibility → `docs/research/utility-features.md` | Done. Sitting-time prompts have the best evidence; wrong-moment interruptions are the top uninstall reason; mic-in-use works sandboxed with no entitlement. |
| doc: unturtle_final.pdf | Sonnet | Full product and architecture reference in Typst, PDF/UA-1 | Done: 23 pages, compiles under ua-1. Opus checked the 8 pages it hadn't viewed. Flagged the routine-length contradiction (fixed: at most 5 moves). |
| A1 moves | Sonnet | Move library, MoveCheck, Ghost, Routines, GuidedBreak (TDD) | Done: +40 tests, 147 green in its worktree. Roll/yaw signs are assumptions (`MoveCheck.rollSignLeft`, `yawSignLeft`). |
| A2 session | Sonnet | SittingClock, DayLog, WorkHours, SetupHint, budget and call holds, Session wiring, today-only history (TDD) | Done: 161 green, 8 break-flow tests disabled until A1 merged. Opus enabled them; one had a batch-timing assumption, fixed. Replay pass. |
| B break room | Sonnet | Break room, mirror with segmentation, Ghost overlay, BreakMusic, InvitePanel | Done: builds. Opus integrated; the first screenshots showed a crude wireframe Ghost and an empty room in Demo mode (the clip played her leaving), so a polish agent followed and the demo director was changed. |
| C shell | Sonnet | Native look, Today dashboard, Settings tabs, menu bar, CallMonitor, camera picker | Done: builds, demo autopilot passed. Looked at the dashboard only (dark). |
| polish: Ghost + HUD | Sonnet | Filled Ghost figure, user skeleton, HUD layout, hold-complete moment, keyboard focus | Done: builds, Ghost/Move tests green. Not seen running: the user asked that the app not be launched, so the visual check is still to do. |
| review: Phase 3 diff | Sonnet | code-review medium + spec + privacy + concurrency over `8f1d463..10a15fa` | Done: privacy invariants hold; 15 bugs (1 high: setup hint never visible) and 5 spec gaps. All fixed. |
| fix: app-side findings | Sonnet | 14 app-side items (setup hint, demo history, per-process call detection, announcements, work hours at launch, camera unplug, mirror pool, music RT safety, menu bar, popover, Re-baseline) | Done: builds, nothing launched. |

## Phase 3 integration (Opus)

- Merged C, B, A1 and A2 in that order; no conflicts (disjoint files).
- `AppModel` wired to the new Session API:
  - effects: invite, break events, persist day;
  - sitting and day state;
  - calls through CallMonitor;
  - pause for 30 min / 1 h / until tomorrow;
  - work hours;
  - the camera picker, which re-baselines;
  - the new-day rollover;
  - VoiceOver announcements for each move, hold, moved-on, Keep going and summary.
- Demo mode keeps history in memory only.
- `CameraPreviewView` and the preview slot were deleted, so the camera image reaches the screen only through the Break room mirror.
- Gates at commit `10a15fa`:
  - `swift test`: 201 tests passed.
  - `unturtle-replay`: pass. Clip: leaning in caught after 10.5 s, 0 false prompts while seated.
  - Autopilot `-demo 1 -speed 30 -calSpeed 4 -autopilot 1`: `AUTOPILOT pass`, exit 0, `INFERENCE_MS_AVG 14.89`.

## Phase 3 review fixes

- **Core (Opus, TDD).** 9 new tests in `SessionPauseAndDayTests`. Five older tests changed because the behaviour changed on purpose: a new day keeps the sit; Later replaces the budget; the first `watch(0)` comes from the first tick.
- **App.** A Sonnet agent fixed the app-side items. Opus then wired `.clearToday` and `idle(seconds:away:)`, and booked the whole sleep gap as away on wake.
- **Gates at commit `72eb8ea`:**
  - `swift test`: 211 tests passed.
  - `unturtle-replay`: pass. Clip: leaning in caught after 10.5 s, 0 false prompts while seated.
  - App compiles (`./scripts/build.sh` into `$TMPDIR`).
- **Not run.** The autopilot gate and the Break room screenshots, because both launch the app and the user asked to launch it themselves first.

## Phase 3 visual check (user approved the demo runs)

- **Autopilot at `-speed 6` after all fixes:** `AUTOPILOT pass`, inference 14.79 ms average.
- **Break room screenshots.**
  - The Ghost reads as a figure anchored on the seated actor, and the bottom bar is clear of the torso.
  - The rim turns green on a match.
  - "Watch the guide" shows a 3-2-1 ring.
  - The summary card reads "1 of 5 moves · On your feet 10 s" with Done and Close.
- **Found and fixed:** the body was one merged outline, so an arm across the chest vanished into the torso. Each arm is now its own outline drawn over the body.
- **Not captured:** the Keep going card (on screen for about 1 s at 6×).

## Installed

- **Release build** (`./scripts/build.sh Release`) installed to `/Applications/Unturtle.app` on Mon 2 Nov 2026, about 21:53 IST. It replaces the Phase 1 build from 15:57.
- **Copy method:** `ditto --norsrc --noextattr --noqtn`. A plain `ditto` carried `com.apple.FinderInfo` across, which made `codesign --verify --strict` fail.
- **Checks:**
  - Entitlements are exactly `app-sandbox` and `device.camera`.
  - The signature is valid, with team `UKGCS25ZFJ`.
  - Registered with Launch Services.
- **Not launched:** the user launches it first.

# Phase 4: coached calibration and a clearer Break room

Mon 2 Nov 2026, after the user's first real-camera run. Calibration often showed "0 steady samples" while they sat straight, and the Break room was unclear. Reach overhead and shrugs/rolls weren't picked up. Grill as MCQs (`DECISIONS.md` 55–65). Branch `phase4-coaching` off `phase3`.

| Agent | Task | Outcome |
|---|---|---|
| Opus | Core: framing check, counted calibration, issues, cues, slouch check, give-up; lenient move checks, fix hints, `MoveJudge`, Up next, countdown (TDD) | 247 tests green. |
| stock clips | Vision on six free Pexels stretching clips (keypoints only) → `docs/research/stock-clips-vision.md` | Found the yaw sign backwards since Phase 3. Raised or crossed arms dim the shoulders. Cross-body labels swap. No exercise-shrug footage. |
| App: calibration | Calibration window, "what I see" diagram, `CalibrationVoice` speech queue, buttons | Merged clean. Corrected "tilt the screen back" to "toward you". |
| App: Break room | Steps card, fix hint, big count, Watch panel, Up next card, cue tones, 20 Hz analysis | Merged clean. Opus then exposed `counting`/`phaseTime` in Core so the room stops rebuilding them. |

- **Move checks tuned on the clip CSVs:** `unturtle-replay --moves Fixtures/moves` passes all 44 labelled spans: tilts, turns, overhead, hands behind head and cross-body each match, and nothing matches while seated. The first run failed 12 spans; the fixes are listed in `DECISIONS.md` Phase 4 sub-decisions.
- **Gates:**
  - `swift test`: 247 passed.
  - `unturtle-replay --clip`: pass.
  - Release build: no Swift warnings.
  - Autopilot `-demo 1 -speed 30 -calSpeed 4 -autopilot 1` (Release): `AUTOPILOT pass`, `INFERENCE_MS_AVG 18.76`. User approved this run.
- **Installed:** Release to `/Applications/Unturtle.app` with `ditto --norsrc --noextattr --noqtn`. `codesign --verify --strict` valid, team `UKGCS25ZFJ`, entitlements exactly sandbox + camera, registered with Launch Services. Not launched.
- **Not verified, needs a person:**
  - a real-camera calibration;
  - real shrugs and rolls (the thresholds are estimates);
  - the Break room layout and tone levels;
  - VoiceOver on the new calibration window and HUD.

# Fix: false "camera moved" prompts while slouching

Tue 3 Nov 2026. The user reported that slouching often raised the camera prompt with the camera untouched.

- **Cause, reproduced** by replaying the background check on the stock clip (fixed camera):
  - `VNTranslationalImageRegistrationRequest` on the masked thumbnails returned shifts of 59–73% of the width while the user sat still. During the lean-in it returned 4.0–4.8%, so three checks in a row raised a false prompt.
  - When Vision found no body, nobody was masked out and the shift was meaningless.
  - The launch check, re-run after every wake, unlock and resume, judged the first 5 s of landmarks. A slouch at that moment read as "Things look different from last time".
- **Fix:**
  - **Search:** the pipeline searches for the best shift with a masked correlation search (vDSP; about 10 ms per check, 27 ms in Debug), replacing Vision's registration.
  - **Check values:** `BackgroundCheck` carries `dx`, `dy`, `match` and `still`.
  - **What counts as moved:** `SceneCheck` counts a check as moved only if the shift is ≥ 4%, the background lines up at ≥ 0.85, and it lines up better than with no shift. Three such checks in a row must land within 3% of each other.
  - **Body required:** references and checks wait for a frame where a body is found.
  - **Launch check:** it says "different" only after 30 s of being seen without one matching 5-second stretch.
- **Deviates from:** DECISIONS 24 (adds the line-up and same-place conditions) and the Launch check row (30 s instead of the first 5 s). ADR 0006 and the glossary are updated.
- **Checked on the stock clip** with the app's own code: a fixed camera gave no moved checks wherever the reference was taken. Simulated 4–18% pans and tilts, and pan plus closer, all raised the prompt.
- **Gates:**
  - `swift test`: 253 passed, including the new `SceneCheckTests`.
  - `unturtle-replay --clip`: pass.
  - Debug app build: no warnings. Not launched.
- **Not verified, needs a person:** the real webcam: a long slouch, a real lid tilt, and a dim room.

# Phase 5: timing controls and smart routines

Tue 3 Nov 2026. Grilled as multiple-choice questions (DECISIONS 66–80), then built test-first.

- **Timing (`PromptTiming`):**
  - Gentle, Balanced and Persistent presets plus eight Customize values. Balanced is the earlier timing.
  - `InterventionPolicy` reads every Ladder time from it. The invite is timed from the Nudge, and the Chime and the invite may be Never.
  - `PostureDetector.window` and `farWindow` are now per-instance; the Session sets them from the Nudge delay.
  - The Endurance invite can be switched off.
- **Routine planner (`RoutinePlanner`, `RoutineContext`, `BreakPrefs`, `MoveGroup`):**
  - Replaces the fixed table in `Routines.make`, which now plans with nothing else known and so gives the Phase 3 routines. The one change: a long-sit invite gets a sixth move.
  - The Session feeds it today's drift per Posture, the moves reached in today's breaks, the current sit, the sit limit and whether you were off the seat in the last 10 minutes. Its reasons go to the Policy log.
- **Today's record:** gains optional `driftToday` and `breakMoves`, so older files still load.
- **App:**
  - Settings → Prompts gains How often, Customize (pop-up menus) and the Endurance toggle.
  - A new Breaks tab has the sit limit (moved from General), break length, hold length, Seated moves only and one toggle per stretch.
  - The Later button and the long-sit invite title follow Settings.
  - Demo mode keeps Balanced and the default breaks.
- **Deviates from the grill summary:** the variety penalties are −1 and −0.5, not −2 and −1. At −2, a second head-drop break dropped every neck move (DECISIONS, Scores row).
- **Gates:**
  - `swift test`: 295 passed, including the new `PromptTimingTests`, `RoutinePlannerTests` and `SessionPhase5Tests`.
  - `unturtle-replay --clip`: pass (the same numbers as before; Balanced keeps the 20 s and 5 s windows).
  - Debug app build: no Swift warnings.
  - Autopilot `-demo 1 -speed 30 -calSpeed 4 -autopilot 1` (Debug): `AUTOPILOT pass`, every MARK in order, end at 46.5 s. The user approved this run.
- **Not verified, needs a person:**
  - the new Settings tabs with VoiceOver;
  - a real day's routines changing as the drift mix and breaks build up.

## Menu bar item (decision 81)

- **AppKit status item.** `MenuBarExtra` is gone. Its custom label didn't reliably pass on the accessibility label or the monospaced digits. `MenuBarController` owns an `NSStatusItem`: the image from `MenuBarGlyph`, the title `menuBarText`, and `menuBarSpoken` as the VoiceOver label and tooltip. It redraws on Observation changes. `todaySittingMinutes` keeps that to once a minute.
- **Glyph in code.** `MenuBarGlyph` draws the mascot SVG as a template image with the shell filled to `menuBarShellFill`. The `turtle-up/down/off` assets and `MenuBarLabel` are deleted.
- **Popover.** `MenuBarContent` sits in an `NSPopover` (transient). A click activates the app and gives the popover key, so VoiceOver lands in it. Take a break now, Open Unturtle and Settings… close it first.
- **Settings.** `SettingsLink` doesn't work outside a scene, so the window bridge now passes on the scene's `openSettings` action, and `model.openSettings()` uses it.
- **Launch.** `AppDelegate` owns the model and builds the item in `applicationDidFinishLaunching`, so the item exists before any window opens. `model.start()` still runs from the first window's bridge.
- **Gates:** Debug build succeeds. Glyph poses and fills rendered to PNG and looked at, on light and dark strips. Nothing launched.
- **Installed:** Release to `/Applications/Unturtle.app` on Tue 3 Nov 2026, about 03:15 IST, with `ditto --norsrc --noextattr --noqtn`. `codesign --verify --strict` valid, team `UKGCS25ZFJ`, entitlements exactly sandbox + camera, registered with Launch Services. Not launched. It includes the uncommitted Phase 5 work.
- **Not verified, needs a person:** the item in the real menu bar and the popover, in light and dark mode; VoiceOver on the item and in the popover; Settings… opening from the popover.

# Code review fixes (Tue 3 Nov 2026)

`/code-review` on the last commit covered the browser prototype. Four Sonnet reviewers then read the Swift app: the posture pipeline, the Break room, the App layer, and Capture with a privacy sweep (clean: entitlements, no network, one file writer, no microphone, mirror and thumbnail cleared).

- **Swift app:**
  - Sleep is booked as away again. The tick gap used `CACurrentMediaTime()`, which stops while the Mac sleeps, so an overnight sleep added about 0 s: the sit didn't end, sim time fell hours behind the wall clock, and `.newDay` didn't fire. `AppModel` measures the gap on `CLOCK_MONOTONIC`, which counts sleep.
  - `driftToday` counts only `.drift` ticks. `drifting` stays latched while the user is away, unsure, frozen or replaced, so a lunch away added to the slouch mix the Routine planner reads.
  - `Session.idle` advances `sinceFrame`, so the first ticks after a pause or sleep don't reuse the pre-pause geometry.
  - Turning on hold-when-someone-near while someone is near hides a prompt that's up, as their arrival would have.
  - A failed Vision request skips the frame (`PoseEstimator.analyse` returns nil) instead of passing on a frame with nobody in it.
  - Unplugging the only camera and plugging it back in recovers, and the chosen camera is used again when it reconnects. A fallback no longer overwrites the chosen id; dead inputs are dropped before the replacement is added.
  - The edge glow is rebuilt when displays change.
- **Prototype (`4_Prototype`):**
  - Ladder timers freeze while unsure or away, and an ignored level-3 card times out when not drifting (as the Swift port).
  - Shoulder width and tilt use aspect-corrected x (as `GeometryReader`), which also puts the ghost lines at the ears.
  - Quit, Pause and Recalibrate during a break or a pause no longer leave a live break card or calibrate on a frozen frame; a feed that stops makes no posture claim after 1 s.
  - Ending a break keeps a raised Alert line (the JS deviation in Notes no longer applies) and runs once; Enter confirms only when no control has focus.
  - History is read back on load; a camera error or "Not now" can be retried; the network counter starts after the model loads and isn't capped at 250 entries.
  - Prompt copy resets each time; the tracker reset works more than once (`setOptions({})` rebuilds the graph from the loaded model, so no spare tracker); prompts and toasts go to a live region; the chime's audio context is made in the consent click; the demo cursor's press shows.
- **Build:** `scripts/build.sh` leaves `.claude/` out of the mirror.
- **Left as is:**
  - A shrug or roll held over 3 s counts its rep before the shoulders drop, because the rest level slides. The count is right, and freezing the level could leave a false match stuck with no timeout.
  - `model.start()` runs only from a window's bridge. If macOS restores no window at launch (Close windows when quitting turned off), nothing starts. Unverified.
  - The Break room's observation fires every tick (performance only).
- **Gates:**
  - `swift test`: 296 passed (one new test, and new checks in the someone-near test).
  - `unturtle-replay --clip`: pass, every scene as before.
  - Release app build: no Swift warnings.
  - Prototype demo (`?src=assets/demo-camera.mp4&speed=30&calspeed=4&demo=1`) in headless Chrome: every MARK from start to end, including back after the tracker reset.
  - Not run: the autopilot gate (needs the user's go-ahead) and `--moves` (MoveCheck untouched).
- **Installed:** Release to `/Applications/Unturtle.app` on Tue 3 Nov 2026, about 05:47 IST, with `ditto --norsrc --noextattr --noqtn`. `codesign --verify --strict` valid, team `UKGCS25ZFJ`, entitlements exactly sandbox + camera, registered with Launch Services. Not launched.
- **Not verified, needs a person:** sleep overnight, then check the Day strip and that the sit ended; unplug and replug the only camera; plug in a display while the edge glow is up; VoiceOver on the prototype's prompts.

# Close to the menu bar (decision 82)

- **Activation policy follows the windows.** `LSUIElement` stays NO, so the app launches in the Dock with its main window. `AppDelegate.syncDockIcon()` sets `.regular` while any titled, non-panel window is visible or minimized, else `.accessory`. It runs on the pass after each `NSWindow.willCloseNotification` (so the closing window is off screen) and on each `didBecomeKeyNotification`. The window bridge's `openWindow` sets `.regular` before opening, so the icon is back before `NSApp.activate()`.
- Panels (nudges, invite, toasts, the Break room), the popover and the status item don't count, so a nudge or a break with every window closed adds no Dock icon.
- **Gates:** Release app build: no Swift warnings. Core untouched, so `swift test` and the replay weren't rerun. Not run: the autopilot gate (needs the user's go-ahead).
- **Installed:** Release to `/Applications/Unturtle.app` on Tue 3 Nov 2026, about 06:52 IST, with `ditto --norsrc --noextattr --noqtn`. `codesign --verify --strict` valid, team `UKGCS25ZFJ`, entitlements exactly sandbox + camera, registered with Launch Services. Not launched.
- **Not verified, needs a person:** the X on the main window removes the Dock icon and VoiceOver lands in the next app; Open Unturtle from the popover brings both back; a minimized window keeps the icon.
