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
