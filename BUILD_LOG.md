# Unturtle for macOS: build log

## Clock

| Mark | Time (IST) | Note |
|---|---|---|
| T+0 | 14:42:01 | Start. Freeze T+95 = 16:17, hard stop T+120 = 16:42 |
| T+1 | 14:43 | Phase 0 done: sources read, repo initialised, research agent running |
| T+7 | 14:49 | Phase 1 done: 12 decisions locked (11 answered, 1 defaulted) |
| T+14 | 14:56 | Phase 2 done: glossary, 3 ADRs, Core interface stubs (Session as the deep module), spike decision (gates 0.4 / 0.3, single-ear fallback) |
| T+38 | 15:20 | Phase 3 done: Core 66 tests green, app builds, autopilot exits 0 with all 15 MARKs on the real Core + Vision |

## Agents

| # | Name | Model | Task | Outcome |
|---|---|---|---|---|
| 1 | research-macos-apis | Sonnet (general-purpose, `mattpocock-skills:research`) | Verify 10 Apple API facts for the macOS 27.2 SDK → `docs/research/macos-apis.md` | Done. Key gotchas: `AVPlayerItemVideoOutput` copy API deprecated in 27 (use old API at 14 target, gate new); `.priority` takes `NSAccessibilityPriorityLevel.high.rawValue`; no public popover-dismiss API; screen-lock notification names and `SMAppService` under sandbox UNVERIFIED |
| 2 | env-facts | Sonnet (Explore) | Signing identities, Mac model, cameras, tool versions for the grill | Done. One Apple Development cert, team UKGCS25ZFJ; MacBook Air M4 16 GB; macOS 27.2; xcodegen 2.46.0; node 25.5 |
| 3 | vision-spike | Sonnet (general-purpose, `mattpocock-skills:prototype`) | `spike/vision_spike.swift` + raw rows in `docs/spike-vision.md` | Done in ~1 min. Vision finds a pose on every seated frame, about 7.1 ms/frame. rightEar always 0, so the single-ear fallback is needed; stood signal transient but present |
| 4 | scaffold | Sonnet (general-purpose) | `project.yml`, `Unturtle/Resources/**`, `Theme.swift`, placeholder app | Files done; could not finish the gate because `xcodebuild` hung in its sandbox (see Notes). Architect ran the build |
| 5 | core-tdd | Sonnet (general-purpose, `mattpocock-skills:tdd`) | `Packages/UnturtleCore/**`, `tools/js`, `tools/gen-golden.mjs`, 4 golden fixtures | Done: 66 tests in 9 suites incl. 4 JS parity, re-run green by the architect. No public API changes |

## Cuts

## Notes

- **xcodebuild hang (diagnosed, Opus).** In place inside `~/Documents`, `xcodebuild` blocked forever in `NSFileCoordinator coordinateReadingItemAtURL` → `_blockOnAccessClaim` (sampled stack). A copy of the project outside `~/Documents` got past that point at once, so the cause is coordinated reads on the iCloud-managed Documents path from this agent environment. `scripts/build.sh` builds from a mirror in `$TMPDIR` and copies the `.app` back to `build/Build/Products/<Config>/`. `UNTURTLE_BUILD_IN_PLACE=1` builds in place.
- **Panel crash (diagnosed, Opus).** Overriding `FloatingPanel.setFrame` to keep the top-right corner fixed re-entered Auto Layout during a SwiftUI render, and the stack overflowed in `NSISEngine`. Fix: no override, no auto-sizing. `fit()` sizes the panel from `fittingSize`, deferred to the next main-queue turn.
- **Asset symbol clash.** `turtle-up-color` collided with the generated `turtleUp` symbol, so the colour glyphs are now `mascot-up` / `mascot-down`.
- **Deviation, logged (defaulted).** After a break or wake, the fresh `DriftDetector` keeps the False-alert-raised Alert line. The JS resets it to 0.12. Recalibrating resets it.
- **Deviation, logged (defaulted).** Consent copy "Pause or quit any time from the top bar." becomes "from the menu bar."
- **Demo history.** Demo mode writes its event summaries to the same `events.json` (sim-clock buckets). "Delete my history" clears them.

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
