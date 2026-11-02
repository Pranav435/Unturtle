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
