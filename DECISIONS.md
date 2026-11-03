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

# Phase 3: guided breaks and a useful app

Settled in the Phase 3 grill (Mon 2 Nov 2026), asked as multiple-choice questions. This section overrides Phases 1 and 2 where they disagree. Research behind it: `docs/research/break-psychology.md`, `docs/research/utility-features.md`.

| # | Topic | Decision | Consequence | How |
|---|---|---|---|---|
| 34 | Sequencing | **One combined pass** | Break, redesign and utility features are designed together and built in parallel; the autopilot gate is updated once for the new flow. | answered (not the recommended option) |
| 35 | Break space | **Full-screen break room** | After Start break, a borderless window covers the display you're working on; other displays untouched. Esc or End break leaves at any time. Not a lock: you chose the break. | answered |
| 36 | Guide | **Live camera mirror with an overlay** | Changes a guardrail: the camera image now appears in the break room (and only there). Never recorded or saved. | answered (not the recommended option) |
| 37 | Verify | **Check where possible, never trap** | A move's hold timer counts only while your pose matches. After 20 s with no match it moves on and says so. Skip move is always there. | answered |
| 38 | Break sound | **Music bed and cue tones; no voice coach** | Music is generated on device with AVAudioEngine (no files, no licensing, no network). A cue tone marks each completed hold and each rep. | answered (voice coach not chosen) |
| 39 | Routine | **Matched to your slouch** | About 2 min, 4–5 moves chosen for the posture that triggered the break, always including one standing move. | answered |
| 40 | Look | **Native Mac with the brand accent** | SF Pro and SF Symbols, standard controls, a native tabbed Settings scene, translucent panels. Bricolage only for the wordmark; the green accent stays. Light, dark, high contrast. | answered |
| 41 | Main window | **A Today dashboard; no diagnostics, no logs** | The Inside Unturtle column (camera preview, skeleton, ladder, sparkline, policy log) leaves the main window. | answered (custom) |
| 42 | Mirror | **Mirrored, room softened** | Selfie-flipped. Vision person segmentation (on device) blurs and dims the room behind you. Runs only during a break. | answered |
| 43 | Demo | **Ghost guide on you** | A translucent figure anchored to your shoulders and scaled to you performs each move over the mirror; each joint turns green as yours reaches it. Keyframes per move. | answered |
| 44 | Finish | **Summary, then one tap** | End screen: moves matched ("4 of 5") and time on your feet. Done counts the break. The camera supports your answer; you confirm. | answered |
| 45 | Internals | **Remove the camera view entirely** | No preview anywhere except the break-room mirror. The policy log leaves the UI (still logged to the Console). Prompts keep a one-line "Why". | answered (not the recommended option) |
| 46 | Levers | **Tiny first ask and live progress feedback** | The invite asks for one 20-second move; after it the room offers "Keep going?". Joints turn green, a hold ring fills, "3 of 5" shows. No choice-of-two, no goals or streaks. | answered |
| 47 | Unseen moves | **Drop them** | Only camera-checkable moves: neck side tilts, head turns, shoulder shrugs and rolls, hands behind head, arms overhead, side bends, cross-body reach, standing up. No chin tuck, no far-look eye rest. | answered (not the recommended option) |
| 48 | Music | **Upbeat, follows the move** | About 120 BPM for transitions and active moves, thinning to a warm pad during holds, lifting for the standing finish. | answered |
| 49 | Habit tools | **Sitting clock with stand invites; setup hint at calibration** | Sitting time, current sit and longest unbroken sit, from the camera seeing you in your seat. A one-time setup hint after calibration. No week trends, no sit-stand mode. | answered |
| 50 | Control | **Auto-hold during calls; pause menu and work hours; camera picker** | Reverses decision 6: prompts hold automatically while any app uses the microphone (the manual toggle stays). No new entitlement. No Shortcuts actions. | answered |
| 51 | Long sit | **You set it in Settings** | Slider 20–90 min, default 50. | answered (not the recommended option) |
| 52 | Budget | **One shared break, one budget** | Stand invites, slouch break invites (ladder level 3) and Endurance invites send the same single invite, whichever is due first. At most one invite per 30 min. A confirmed break resets the sitting clock and the ladder. | answered |
| 53 | Menu bar | **Turtle and the current sit time** | e.g. the glyph and "42m". The head drops while drifting; "paused", "on a call" or "off hours" while held. | answered |
| 54 | Dashboard | **Sitting first** | Current sit timer and Take a break now on top; today's sitting total, longest sit, breaks; a day strip of sitting, away, breaks and calls; nudges and sat-back-up counts below. Today only. | answered |

## Phase 3 sub-decisions (defaulted)

| Topic | Decision |
|---|---|
| Ladder | Levels 1–2 (nudge, chime) unchanged. Level 3 becomes the break invite with the tiny first ask. Level 4 becomes the break room. |
| Invite copy | Slouch: "Try one 20-second stretch?" naming the posture. Sitting clock: "You've been sitting for 52 min. Stand up for 20 seconds?". Buttons: Start, Later (20 min), Dismiss. Dismiss rules from decision 33 carry over. |
| Keep going | After the first move: "Keep going?" with Continue (the rest of the routine) and That's enough (straight to the summary). A one-move break still counts once you tap Done. |
| Leaving | Esc or End break goes to the summary. Closing the summary without Done counts as skipped. |
| Display | The break room opens on the display with the key window, falling back to the one under the pointer. |
| Routines | At most 5 moves; a left/right pair is two moves. Head drop: neck tilt L and R, head turn L and R, stand and reach. Leaning in: hands behind head, cross-body reach L and R, shoulder rolls, stand and reach. Sinking: reach overhead, shrugs, side bend L and R, stand up. Side lean: side bend L and R, neck tilt L and R, stand and reach. Sitting clock, Endurance, manual: stand up, reach overhead, side bend L and R, shoulder rolls. Seated moves come first and the standing move last (the camera loses your head once you stand), except after a long sit, where standing is the tiny ask. Copy follows CCOHS/NHS wording; every move says "gently, stop if it hurts". |
| Move check | Thresholds are relative to your calibrated baseline and scale. Head turns use face yaw, neck tilts face roll, overhead and behind-head the wrists vs the nose and ears, standing the existing stood signal. Tuned in the replay tool. |
| Reduce motion | The ghost shows each move's target pose without animating; the music still plays. |
| VoiceOver | No voice coach (decision 38), but each move's name and instruction, each completed hold and the summary are posted as polite announcements so the break works without sight. Space skips a move, Esc ends. |
| Sound settings | Two toggles: Chime (levels 2) and Break music. Cue tones follow Break music. A mute button sits in the break room. |
| Sitting clock | Counts while you're seen in your seat (any state except away or someone else). Away or standing for 2 min in a row resets the current sit. Continues during calls (you're still sitting). |
| Calls | On a call: the microphone is in use by any process for 10 s or more (so brief dictation doesn't count). Prompts are held and measuring carries on silently; a break invite that comes due waits until 1 min after the call ends. |
| Pause menu | Pause for 30 min, 1 h, until tomorrow; Resume. The camera turns off while paused. |
| Work hours | Off by default. When set (days and a start and end time), the camera is off outside them and the menu bar reads "off hours". |
| Camera picker | Settings → Camera lists built-in, external and Continuity Camera devices; the choice is remembered by device ID, falling back to the built-in. Changing camera asks for a re-baseline. |
| Setup hint | Shown once on the calibration Done step, only when it applies: your comfortable pose looks well down at the camera ("Your screen may sit low") or very close ("You're sitting close to the screen"). No outcome claims. |
| Main window | A single pane, no sidebar: Today is the only section. Settings opens with ⌘,. |
| Settings tabs | General (launch at login, sounds, work hours, sit length), Camera (picker, recalibrate, re-baseline), Prompts (hold during calls, hold while someone's near, edge glow, your lines and loosening), Privacy (keep history, delete, what's stored). |
| History | Today only: the day strip's segments and today's events, in `HistoryStore` (still the only file writer). Cleared at the first launch of a new day. |
| Guardrail | "The preview slot fills only while the main window is visible" becomes "The camera image appears only in the break room, during a break you started". `CLAUDE.md` and the Consent copy say so. |
| Demo mode | Keeps the labelled stock clip and the fast clock; the autopilot drives the new invite → break room → summary path. Internals are no longer shown to judges (decision 45). |

## Phase 3 sub-decisions from the review (defaulted)

| Topic | Decision |
|---|---|
| Pause | Pausing (from the menu, a timed pause or Work hours) hides any Nudge or invite. A pause during a Break ends it, counted as skipped. |
| Later | "Later (20 min)" means 20 minutes: the snooze replaces the 30-minute invite budget. |
| Lock and sleep | Time with the Mac locked, asleep or switched to another user counts as away. Two minutes of it end the current sit, and the Day strip shows it as away. A pause doesn't (you may still be sitting). |
| Midnight | A new day restarts today's totals; a sit in progress carries on. |
| Delete my history | Deletes the file and clears today in the Session (counts, events, Day strip); the sit in progress carries on. |
| Stale history | At launch, a history file from another day, or in an older format, is deleted, even with history off. With history off, nothing is restored. |
| Calls | On macOS 14.2+ a call is any other process running audio input (per-process CoreAudio), so playback through a headset no longer counts; device-level detection below 14.2. |
| Setup hint | The Calibration window stays on its Done step with the hint and an OK button; the hint is also announced. |
| Work hours at launch | Outside Work hours the camera never starts; monitoring begins when the hours do. |
| Camera | An unplugged camera falls back to the system default. A camera change during calibration restarts it; during a Break, it re-baselines after. Settings → Camera has Re-baseline. |
| Break room keys | Space, Return and Esc reach the room before any control; M mutes. Room buttons take no keyboard focus but stay labelled for VoiceOver. |
| Announcements | One announcement per batch of Break events, in order (e.g. "Hold complete. Move 2 of 5. …"). |

# Phase 4: coached calibration and a clearer Break room

Settled in the Phase 4 grill (Mon 2 Nov 2026), asked as multiple-choice questions, after the user's first real-camera run: calibration often said "0 steady samples" while they sat straight, the Break room was unclear (how to do a move, whether it was working, progress, what came next), and reach overhead, shrugs and rolls weren't picked up. The user ran it with VoiceOver off. This section overrides earlier phases where they disagree.

| # | Topic | Decision | Consequence | How |
|---|---|---|---|---|
| 55 | Calibration flow | **Framing check, count only while seen, coach out loud** | A framing step waits until it sees your head and both shoulders ("Got you"). The comfortable and slouch steps count only while it can see you; while it can't, it pauses and says the one problem (`FramingIssue`). "Halfway" and "3, 2, 1" are spoken. After a minute without counting it stops and says why, with Try again. | answered |
| 56 | Slouch check | **Verify, explain, one retry** | Before the slouch step it says what a slouch is (head drops, lean toward the screen, sink a little). After it, it says which postures your slouch moved. If none moved clearly: "Try again" or "Use standard lines", once. | answered |
| 57 | Try it | **No Try it step** | Monitoring starts straight after Done. | answered (not the recommended option) |
| 58 | Calibration visual | **A live "what I see" diagram** | Dots for head and shoulders in a frame outline, mirrored, green while counting. Drawn from joint positions, never the camera image (the camera-image guardrail holds). | answered |
| 59 | Break room sound | **Tones only, no voice coach** | A cue when a move starts, a rising tone on matching the pose and a falling one on losing it, ticks for the last 3 s of a hold, a chime when a move completes. No tone per rep. Decision 38's "a cue tone marks each rep" is replaced. VoiceOver announcements stay. | answered (voice coach not chosen) |
| 60 | Break room visuals | **Fix hint, numbered steps, big count, preview** | A pill naming the one thing to change ("↑ Arms higher"); 2–3 numbered steps per move; a large seconds-left or reps count; the Ghost demonstrating the move on its own during the Watch. | answered |
| 61 | Pacing | **6 s Watch, 2 s Up next** | Each move opens with a 6 s preview; between moves (after the first) a card names the next one. | answered |
| 62 | Strictness | **Lenient** | A move matches at 70% of the Ghost's full target. A hold keeps counting through dropouts under a second. | answered |
| 63 | Timeout | **30 s** | A move with no match for 30 s moves on (decision 37 said 20 s). Space still skips. | answered |
| 64 | Shoulder rolls | **Count the lift** | A roll counts each lift-and-drop, with a lower bar than a shrug. | answered |
| 65 | Tuning data | **No recording of the user; stock clips allowed** | Detection is fixed from the code, synthetic tests and free stock clips run through Vision in the dev tools. The app never sees the clips. | answered (no recording, not the recommended option) |

## Phase 4 sub-decisions (defaulted)

| Topic | Decision |
|---|---|
| Issues | Reported once one has lasted 1 s, said again every 8 s while it lasts, cleared after 0.5 s of counting ("Got it"). Order: not seen, hands up, off to one side, too close, shoulders below the picture, unclear. |
| Hand near face | Counts only with the wrist above the shoulder line, so a hand on the keyboard can't hold calibration or freeze monitoring. |
| Get ready | 6 s, long enough to hear what a slouch is. |
| Slouch step | Counts any frame with something to measure (a face without shoulders counts: leaning in can drop the shoulders out of the picture). |
| Giving up | After 60 s in a row without counting. Try again restarts the same kind of calibration. "Keep my old baseline" leaves a Recalibrate or Re-baseline when there is one to go back to. No silent restart loop. |
| Neck tilt and head turn | Face roll and yaw, with signs measured on stock footage (`docs/research/stock-clips-vision.md`): turning toward your own left raises yaw (Phase 3 had it backwards, so every turn read the wrong way) and tilting toward it lowers roll. The ear line stands in when there's no face. |
| Hands behind head | Read from the elbows (raised, wide); the wrists are usually hidden behind the head. |
| Cross-body | Read without trusting arm labels (Vision names a crossing hand by the side of the picture it's on): the named wrist most of the way to the opposite shoulder, either wrist well past it at chest height, or the named elbow at the middle. The midline comes from the face when the arm across dims the opposite shoulder. |
| Reach overhead | Per arm: wrist above the nose, elbow near or above the nose, or the arm last seen raised and gone out of the top of the picture (for up to 15 s, until it's seen low again). Raised arms dim the shoulders, so the shoulder line falls back to the nose's calibrated height; arm joints count from confidence 0.15. |
| Shrugs and rolls | Measured against where the shoulders rest over the last 3 s, not the calibrated Baseline, so a sunk or leaning user can still shrug. Both the shoulders' lift and the neck shortening must show (on stock footage either alone counted reps while someone sat still). Targets are estimates: no exercise-shrug footage was found. |
| Fix hints | Shown once the same problem has lasted 1.5 s; cleared on a match. Wrong direction says "other way". |
| Analysis rate | 20 Hz while the Break room is open, 10 Hz otherwise. |

# Phase 5: timing controls and smart routines

Settled in the Phase 5 grill (Tue 3 Nov 2026), asked as multiple-choice questions. The user asked for control over how often Unturtle prompts, and for breaks whose moves are picked for the moment instead of one fixed routine per reason. This section overrides earlier phases where they disagree.

| # | Topic | Decision | Consequence | How |
|---|---|---|---|---|
| 66 | Control style | **Presets plus Customize** | Settings → Prompts has How often: Gentle, Balanced, Persistent, Custom. Customize shows each timing as its own control; changing one makes it Custom. | answered |
| 67 | Timings | **Nudge delay, escalation pace, invite spacing, snooze and quiet times** | All eight times the Ladder used to hard-code come from `PromptTiming`. The Nudge delay is the Trigger window. | answered |
| 68 | Routine inputs | **Why the invite came, today's slouch mix, variety, sit length and time on your feet** | Not used: which moves you finish or skip. | answered (move history not chosen) |
| 69 | Break length | **A setting, and the planner adjusts it** | Quick, Standard or Long (3, 5 or 7 moves). Replaces decision 39's 5-move cap; the most is 9. | answered |
| 70 | Presets | **Gentle about half as often, Persistent about twice** | Gentle / Balanced / Persistent: nudge after 40 / 20 / 10 s (well past the Line: 10 / 5 / 3 s), chime 60 / 30 / 15 s after the nudge, invite 2 min / 1 min / 30 s after the chime, at most one invite every 45 / 30 / 20 min, quiet after a break 15 / 10 / 5 min, Later 30 / 20 / 10 min, quiet after dismissing a nudge 10 / 5 / 3 min and a break 20 / 15 / 10 min (×3 the second time). Balanced is Phases 2–4. | answered |
| 71 | Controls | **Pop-up menus** | Each Customize timing is a menu of four values, read by VoiceOver as "Nudge after slouching for, 20 seconds". | answered |
| 72 | Never | **The Chime and the slouch invite may each be Never** | With Never the Ladder stops at that rung. The sit limit (and Endurance) still send invites. | answered |
| 73 | Variety memory | **Today's breaks only** | Fits the today-only history (decision 54). The first break of a day has nothing to avoid. | answered |
| 74 | Planner | **Transparent scoring** | Each stretch scores from the invite's reason, today's slouch mix and recent use; the best fill the length under the Phase 3 ordering rules. Same context, same Routine (the Autopilot stays reproducible). | answered |
| 75 | Explaining the picks | **Policy log only** | Nothing new on screen. | answered (not the recommended option) |
| 76 | Move preferences | **Seated only, and moves you can turn off** | A new Breaks tab: Seated moves only, and one toggle per stretch (a left/right pair is one). The planner never picks a move that's off. | answered |
| 77 | Smart length | **Longer after a long sit, shorter after being up** | +1 move once the current sit passes the sit limit, +2 at 1.5×; −1 (and no standing move) when you were off your seat for 2 minutes in a row within the last 10. | answered (shortening chosen over the recommended option) |
| 78 | Endurance | **Can be turned off** | "Invite me before my usual slouch", on by default. Endurance keeps learning either way. | answered |
| 79 | Settings layout | **Prompts, plus a new Breaks tab** | Prompts: How often, Customize, the Endurance toggle, then the existing holds and Lines. Breaks: the sit limit (moved from General), break length, hold length, Seated moves only, the move list. | answered |
| 80 | Hold length | **Shorter, Standard, Longer** | Holds ×0.7 / ×1 / ×1.5, in whole seconds. Reps stay at 5. | answered |
| 81 | Menu bar glyph | **The shell fills toward the sit limit** | Overrides 53's glyph. The turtle's shell is an outline that fills from tail to head as the current sit nears the limit (whole minutes), beside "38m". The head still drops while drifting; faded while paused or off. VoiceOver reads "Unturtle. Sitting 38 of 50 minutes. 3 hours 12 minutes today. Monitoring on, fine." | answered |

## Phase 5 sub-decisions (defaulted)

| Topic | Decision |
|---|---|
| Invite timing | The invite is timed from the Nudge, not the Chime (Balanced: 30 + 60 = 90 s, which was also the sound-off timing). So a Chime set to Never, or sound off, doesn't change when the invite comes. A Chime due at or after the invite never plays. |
| Two dismissals | With slouch invites set to Never, two dismissed nudges bring another nudge, not an invite. |
| Fixed times | The 6-minute timeout of an ignored invite and the 10 quiet minutes after it, the 1-minute hold after a call and the hour two dismissals are remembered stay fixed. |
| Live changes | A timing change applies at the next tick, mid-Ladder too, and reaches the detector's Trigger windows. Each change is noted in the Policy log. |
| Demo mode | Always Balanced, Endurance on and default breaks, whatever Settings say, so the Autopilot gate is reproducible. Settings changed during a demo are saved for real use. |
| Scores | Seated stretch score = 3 × how well it answers the invite's Posture (or a general list for a long sit, Endurance or a manual break) + 2 × today's mix (each Posture's share of today's drift times how well it answers it; counted once there's a minute of drift) − 1 if it was in the last break, − 0.5 if in the one before. Ties go to the general list's order. The grill summary said −2 and −1; at those values a second head-drop break lost every neck move, so they were halved. |
| Affinities | Each Posture's list starts with its Phase 3 routine, so with nothing else known the planner gives Phase 3's routines (a long sit now gets one more move, decision 77). Head drop also: hands behind head, shoulder rolls, shrugs, reach overhead. Leaning in: reach overhead, shrugs, neck tilts. Sinking: hands behind head, shoulder rolls. Side lean: cross-body reach, reach overhead, head turns. |
| Standing | One standing move: stand and reach, or stand up for sinking, a long sit, Endurance and manual breaks; the other one if the preferred was in the last break. Two after a sit of 1.5× the limit (first and last). None after being up recently, or with Seated moves only. Standing comes first after a long sit, Endurance or a manual break, and whenever the current sit is past the limit. |
| First move | Hold length doesn't scale the first move, so "one 20-second stretch" stays true. |
| Floors | Never fewer than 2 moves. At least 3 stretches stay on (counting what Seated moves only leaves); the last ones can't be turned off. |
| Long-sit invite | With Seated moves only it reads "You've been sitting for 52 min. Try one 20-second stretch?". |
| Later button | Reads the setting: "Later (30 min)". |
| Today's record | Adds each Posture's drift seconds and the moves reached in each of today's breaks (optional fields, so older files load). Kept only with Keep history on, cleared with Delete my history and at a new day. Privacy → What's stored lists it. |
| Recently up | Off the seat (away or standing) for 2 minutes in a row, or a lock or sleep of 2 minutes, within the last 10 minutes. |
| Settings size | 540 × 520, six tabs. |

# After Phase 5

| # | Topic | Decision | Consequence | How |
|---|---|---|---|---|
| 82 | Closing the window | **The X sends Unturtle to the menu bar** | Overrides 1's Dock app. The Dock icon and the ⌘Tab entry are there only while a window (Unturtle, the consent window, Calibration, Settings) is open or minimized. Closing the last one, with the X or Esc, leaves only the menu bar item and monitoring carries on. Open Unturtle in the popover, or opening the app again, brings back the window and the icon. | asked (Tue 3 Nov 2026) |
