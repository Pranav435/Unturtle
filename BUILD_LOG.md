# Unturtle for macOS: build log

## Clock

| Mark | Time (IST) | Note |
|---|---|---|
| T+0 | 14:42:01 | Start. Freeze T+95 = 16:17, hard stop T+120 = 16:42 |
| T+1 | 14:43 | Phase 0 done: sources read, repo initialised, research agent running |
| T+7 | 14:49 | Phase 1 done: 12 decisions locked (11 answered, 1 defaulted) |
| T+14 | 14:56 | Phase 2 done: glossary, 3 ADRs, Core interface stubs (Session as the deep module), spike decision (gates 0.4 / 0.3, single-ear fallback) |

## Agents

| # | Name | Model | Task | Outcome |
|---|---|---|---|---|
| 1 | research-macos-apis | Sonnet (general-purpose, `mattpocock-skills:research`) | Verify 10 Apple API facts for the macOS 27.2 SDK → `docs/research/macos-apis.md` | Done. Key gotchas: `AVPlayerItemVideoOutput` copy API deprecated in 27 (use old API at 14 target, gate new); `.priority` takes `NSAccessibilityPriorityLevel.high.rawValue`; no public popover-dismiss API; screen-lock notification names and `SMAppService` under sandbox UNVERIFIED |
| 2 | env-facts | Sonnet (Explore) | Signing identities, Mac model, cameras, tool versions for the grill | Done. One Apple Development cert, team UKGCS25ZFJ; MacBook Air M4 16 GB; macOS 27.2; xcodegen 2.46.0; node 25.5 |
| 3 | vision-spike | Sonnet (general-purpose, `mattpocock-skills:prototype`) | `spike/vision_spike.swift` + raw rows in `docs/spike-vision.md` | Done in ~1 min. Vision finds a pose on every seated frame, about 7.1 ms/frame. rightEar always 0, so the single-ear fallback is needed; stood signal transient but present |
| 4 | scaffold | Sonnet (general-purpose) | `project.yml`, `Unturtle/Resources/**`, `Theme.swift`, placeholder app | Running |

## Cuts

## Notes
