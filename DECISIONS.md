# Decisions

Settled in the Phase 1 grill (Mon 2 Nov 2026, 14:44–14:50 IST). The source of truth for scope. `answered` means the user picked it; `defaulted` means it took the recommended option without being asked.

| # | Topic | Decision | Consequence | How |
|---|---|---|---|---|
| 1 | App shape | **Dock app with a main window, plus a menu bar item** | `LSUIElement` is NO. A `Window` scene titled "Unturtle" is the main surface, and the `MenuBarExtra` popover carries the same status, current prompt and controls. +10 min. | answered (not the recommended option) |
| 2 | Prompts | **Unturtle's own floating corner panels**, plus a VoiceOver announcement | Non-activating `NSPanel`s for levels 1–3; the break panel (level 4) may become key because the user chose it. No Notification Center. | answered |
| 3 | Min macOS | **macOS 14 Sonoma** | `@Observable`, `MenuBarExtra`, `SMAppService`, `NSApp.activate()` are all available. Newer APIs go behind `#available`. | defaulted |
| 4 | Internals | **Inside Unturtle built into the main window**, two columns like the prototype | Left column: status, drift, current prompt, controls, today's numbers, privacy line. Right column: camera preview with skeleton and baseline ghost, big drift number and chip, sparkline, confidence, ladder, policy log, privacy bar, avg inference ms, camera label. Always visible while the main window is open, so the preview slot fills only while the main window is visible (guardrail 1). "Inside Unturtle" in the popover opens and focuses the main window. +5 min. | answered (not the recommended option) |
| 5 | Baseline | **Save the 4 baseline numbers and the false-alert trigger** in `UserDefaults`; offer Recalibrate | A saved baseline skips calibration on the next real-camera launch. Demo mode always calibrates fresh and never reads or writes the saved baseline. +3 min. | answered |
| 6 | Meetings | **Manual toggle only** | No CoreAudio microphone watcher. `MicActivity.swift` is not built. | answered |
| 7 | Look | **Brand palette, light and dark** | Dark: background `#1B241F`, text `#F4EFE5`, accent `#9DC48A`, coral unchanged, every text pair ≥ 4.5:1. On the cut list (item 4). +5 min. | answered |
| 8 | Edge glow | **Settings toggle, off by default** | A click-through, borderless overlay window per screen showing a 6 pt coral edge at levels 1–2. On the cut list (item 3). +5 min. | answered |
| 9 | Proto bugs | **Fix F1 and F2, with tests** | F1: the level-3 six-minute timeout also fires after drift clears. F2: ladder timers are truly frozen while `unsure`/`away` (`shownAt += dtSim`). The 4 JS parity scenarios avoid both paths. +3 min. | answered |
| 10 | Signing | **Apple Development certificate, team `UKGCS25ZFJ`** | `DEVELOPMENT_TEAM = UKGCS25ZFJ`, `CODE_SIGN_IDENTITY = "Apple Development"`, manual style with no provisioning profile (sandbox and camera entitlements don't need one). Camera grant survives rebuilds. Not notarised (no Developer ID on this Mac). Fallback if signing fails: ad-hoc, logged in `BUILD_LOG.md`. +5 min. | answered (not the recommended option) |
| 11 | Login | **Settings toggle, off by default** | `SMAppService.mainApp` register/unregister. On the cut list (item 2). +5 min. | answered |
| 12 | Extras | **App icon** and **Global hotkey** | App icon: the turtle glyph on paper, all `AppIcon` sizes. Global hotkey: Carbon `RegisterEventHotKey`, no extra permission or entitlement. Both on the cut list (item 1). +15 min. History CSV export not chosen. | answered |

## Sub-decisions taken while building

| Topic | Decision | How |
|---|---|---|
| Hotkey combo and action | **⌃⇧U** (changed from ⌃⌥U at the user's request at 15:41: ⌃⌥ is the VoiceOver modifier and would interfere). With a prompt up, it runs that prompt's primary action: level 1–2 **Dismiss**, level 3 **Start break**, level 4 **I took a break**. With no prompt, it opens and focuses the main window. | answered (user correction) |
| Consent and Calibration | Their own small windows, as the spec's Surfaces section says, centred and brought to front. | defaulted |
| "Inside Unturtle" button | Opens and focuses the main window (decision 4 puts Inside there). | defaulted |
| Consent memory | A `consented` flag in `UserDefaults` (a setting, guardrail 3), set when the user turns the camera on, so later launches skip the Consent window while camera access stays granted. | defaulted |

# Phase 2: a better detector

Settled in the Phase 2 grill (Mon 2 Nov 2026, 17:00–18:58 IST), asked as multiple-choice questions. This section overrides Phase 1 where they disagree. Measurements behind it: `docs/spike-vision-2.md`.

| # | Topic | Decision | Consequence | How |
|---|---|---|---|---|
| 13 | Scope | **Rebuild the detector; the Ladder may change too** | JS parity is retired: `GoldenParityTests`, its fixtures and `tools/gen-golden.mjs` go. The prototype is no longer the spec. | answered (not the recommended option) |
| 14 | Postures | **Head drop, Leaning in, Sinking, Side lean** can each start the Ladder | Chin down (face pitch) only strengthens Head drop, never triggers alone. | answered |
| 15 | Scoring | **Per posture, against your own wobble** | Calibration records each posture's natural spread. Each posture has its own line; the one furthest out triggers and names the Reason. | answered |
| 16 | People | **Track you by seat spot; pause if someone else sits; hold prompts if someone's near** | No face recognition, no identity data. Someone else in your seat → measuring pauses ("Someone else is here"). Someone beside or behind you for ≥ 15 s, at least half your size → prompts held (Settings toggle, on by default). | answered |
| 17 | Smoothing | **Full chain** | Each frame counted once by timestamp → median of 5 per value → One Euro filter → a sliding-window decision. Replaces the EMA on drift and the leaky counter. | answered |
| 18 | Skipped frames | **Freeze on hand, turn, stretch; per-posture confidence; sticky ear** | Freeze = count nothing, reset nothing: wrist near the face, head turned > 30° from your baseline yaw, arms raised. Each posture needs only its own joints. The ear source changes only after 0.5 s. Chin-on-hand slouching goes undetected (accepted). | answered |
| 19 | Baseline life | **Learn from good moments + camera-moved check + launch check** | Sitting back up after a nudge and a confirmed Break nudge the baseline 10% toward you, never more than half a line from what you calibrated. | answered |
| 20 | Measuring | **Replay tool only** | Synthetic scenes plus the stock clip; no recorder, no recorded sessions. Thresholds fit you through calibration (25). | answered (not the recommended option) |
| 21 | Compute | **10 Hz analysis** | Body pose + face rectangles at most 10 times a second. Camera 15 fps while the main window is hidden, 30 fps while the preview shows. Measured after the build: one combined request is ~12 ms (replay tool) and ~18 ms in the app, so 12–18% of a core, about the same as Phase 1 (10–12 ms at 15 Hz). The face request used up the saving; running it every other frame is the next lever. | answered |
| 22 | Guardrails | **Every privacy rule stays; bundled on-device models allowed later** | None added now: Apple Vision covers every signal (spike 2). | answered (not the recommended option) |
| 23 | Calibration | **20 s comfortable + 10 s of your usual slouch, spoken steps** | Lines sit halfway between comfortable and your slouch where the slouch moved a posture clearly; elsewhere a default line. Steps are spoken (VoiceOver announcement, or the system voice when VoiceOver is off). | answered |
| 24 | Camera moved | **Background check in memory** | Every 5 s a 160×120 grey frame, people masked out, is aligned with one taken at calibration. Kept on the capture queue, never saved or shown. A shift ≥ 4% of the width on 3 checks in a row asks "Camera moved. Re-baseline?" (10 s). | answered |
| 25 | Ladder changes | **Name the posture; sooner when far off; much faster nudges** | No ambient cue, no typing-pause wait. | answered (custom) |
| 26 | Breaks | **Learn your endurance** | After 3 observed holds, a Break suggestion comes 3 min before your usual hold time (never before 10 min), alongside the reactive path. | answered |
| 27 | Sit-up | **"Back to your baseline" for 2 s** | Polite VoiceOver announcement; counted as a self-correction in Today. | answered |
| 28 | Not slouching | **Loosen that posture only** | +25% of its calibrated line per tap, up to 2×. Undo and Reset in Settings. Replaces the global +2-point ratchet. | answered |
| 29 | Nudge speed | **20 s past the line, 5 s when twice past** | ≥ 70% of the last 20 s (or 5 s) of counted time. | answered |
| 30 | Clear speed | **3 s** | Under half the line for ≥ 80% of the last 3 s. | answered |
| 31 | Escalation | **Chime after 30 s, Break suggestion 1 min later** | Sound off: Break suggestion 90 s after the nudge. Level 3 timeout (6 min, then 10 quiet) unchanged. | answered (not the recommended option) |
| 32 | Inside view | **The posture furthest out only** | One number, "% of your line", with the posture's name. Sparkline shows the furthest-out posture in line units. | answered (not the recommended option) |
| 33 | Dismiss | **Second dismissal → Break suggestion** | Dismiss quiets that posture for 5 min. Two dismissals within 60 min turn the next prompt into a Break suggestion. | answered |

## Phase 2 sub-decisions (defaulted)

| Topic | Decision |
|---|---|
| Lines (default / min / max) | Head drop 12% / 7% / 30%. Leaning in 15% / 8% / 40%. Sinking 0.40 / 0.20 / 1.0 face heights. Side lean 9° / 5° / 20°. A wobble-based floor of 3× the calibration spread applies. |
| Slouch-derived line | Used when the slouch moved a posture by ≥ 1.25× its floor; the line is half that movement, never tighter than the floor and never looser than the max. So the user's own slouch always crosses the line, and a slouch at least twice the line counts as far past it (5 s). |
| Scale | Head features are divided by face height (robust to the body turning), falling back to shoulder width converted by your calibrated face/shoulder ratio. Coordinates are aspect-corrected. |
| Leaning in | Face height vs baseline, weighted 2:1 with shoulder width when both are seen. |
| Sinking | Shoulder drop in face heights, faded out while Leaning in is above 5% (gone at 15%). |
| Side lean | \|Δ shoulder tilt\| + ½ \|Δ head roll\|, degrees. |
| Chin down | Face pitch ≥ 5° below baseline scales Head drop up, to ×1.5 at 15°. |
| Seat spot | After a loss of > 2 s, a person is re-acquired only within one shoulder width of your calibrated seat and at 0.6–1.7× your size. |
| Someone else | After you've been gone ≥ 10 s, the returning person's face/shoulder ratio is checked over 3 s; > 25% off → "Someone else is here" until it matches again. |
| Launch check | With a saved baseline, the first 5 s of steady samples are compared with it (seat moved > 0.15, shoulders > 0.12, size outside 0.75–1.33×) → "Looks different from last time. Re-baseline?" |
| Re-baseline | 10 s comfortable only; posture lines and loosening carry over. |
| Endurance | Holds are timed from monitoring start and each confirmed Break to the next drift; last 7 kept in `UserDefaults`; median used. |
| Saved format | New `UserDefaults` keys; a Phase 1 baseline is ignored and calibration runs once. |
| Demo mode | Camera-moved checks are off (the clip is a fixed camera). The slouch step of calibration plays the clip's leaning-in section. |
