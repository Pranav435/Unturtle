// Unturtle for macOS: the complete reference document.
// Build (from 5_Mac_App/docs):
//   typst compile --pdf-standard ua-1 --ignore-system-fonts --font-path ../../2_Pitch_Deck/fonts unturtle_final.typ ../../unturtle_final.pdf

#let paper = rgb("#F4EFE5")
#let paper2 = rgb("#EAE3D4")
#let ink = rgb("#1B241F")
#let muted = rgb("#6B6E64")
#let rule = rgb("#D8CFBE")
#let green = rgb("#1F5C43")
#let coral-ink = rgb("#B8411F")

#set document(
  title: "Unturtle for macOS: the complete reference",
  author: ("Team Unturtled", "Pranav Bhaven Savla", "Nivedita Pallai", "Akepati Gunavathi"),
  description: "What Unturtle is, why it exists, how it behaves, how it is built and every decision behind it.",
  keywords: ("Unturtle", "macOS", "Apple Vision", "posture", "movement break", "privacy", "accessibility", "INDUX 5.0"),
)
#set page(
  paper: "a4",
  margin: (x: 20mm, top: 20mm, bottom: 22mm),
  fill: paper,
  footer: context {
    let n = counter(page).get().first()
    if n > 1 {
      set text(size: 8pt, fill: muted)
      grid(columns: (1fr, auto), [Unturtle for macOS · complete reference · 2 Nov 2026], [Page #n])
    }
  },
)
#set text(font: "Bricolage Grotesque", size: 9.6pt, fill: ink, lang: "en", region: "GB")
#set par(leading: 0.55em, spacing: 0.8em, justify: false)
#set list(indent: 0pt, body-indent: 6pt, spacing: 0.6em, marker: text(fill: green)[•])
#set enum(indent: 0pt, body-indent: 6pt, spacing: 0.6em)
#set figure(gap: 8pt)
#set table.cell(breakable: false)

#set heading(numbering: (..n) => if n.pos().len() >= 2 { numbering("1.1", ..n.pos().slice(1)) })
#show heading.where(level: 1): set text(size: 28pt, weight: 800)
#show heading.where(level: 1): set block(above: 0pt, below: 0pt)
#show heading.where(level: 2): set text(size: 16pt, weight: 800, fill: green)
#show heading.where(level: 2): set block(above: 1.8em, below: 0.7em)
#show heading.where(level: 3): set text(size: 11pt, weight: 800, fill: ink)
#show heading.where(level: 3): set block(above: 1.3em, below: 0.5em)
#show heading.where(level: 4): set text(size: 9.8pt, weight: 800, fill: green)
#show heading.where(level: 4): set block(above: 1em, below: 0.4em)
#show strong: set text(weight: 700)
#show raw: set text(font: "Bricolage Grotesque", size: 1.02em, weight: 500, fill: green)
#show link: set text(fill: green)

// ── helpers ──────────────────────────────────────────────
#let T(cols, head, ..cells, sz: 8.5pt) = {
  set text(size: sz)
  set par(leading: 0.42em, spacing: 0.5em)
  table(
    columns: cols,
    stroke: none,
    inset: (x: 5pt, y: 4.2pt),
    fill: (_, y) => if y == 0 { green } else if calc.odd(y) { white } else { paper2.lighten(45%) },
    table.header(..head.map(h => text(fill: white, weight: 700, h))),
    ..cells.pos(),
  )
}
#let note(title, body, fill: paper2) = block(
  width: 100%, fill: fill, radius: 6pt, inset: (x: 10pt, y: 8pt), breakable: false,
)[
  #text(weight: 800, fill: green)[#title]
  #v(2pt)
  #body
]
#let tag(label, fill: green) = box(fill: fill, radius: 3pt, inset: (x: 4pt, y: 1.5pt), baseline: 1.5pt, text(fill: white, size: 7.6pt, weight: 700, label))
#let built = tag("Built")
#let needs = tag("Needs a person", fill: coral-ink)

// Diagram pieces. Boxes are decorative copies of the text equivalent beside them.
#let box-node(title, body, fill: white, fg: ink, dashed: false) = block(
  width: 100%, fill: fill, radius: 6pt, inset: (x: 6pt, y: 6pt), breakable: false,
  stroke: if dashed { (paint: coral-ink, thickness: 1pt, dash: "dashed") } else if fill == white { 0.6pt + rule } else { none },
)[
  #set text(size: 8pt, fill: fg)
  #show raw: set text(fill: fg, size: 1.02em)
  #set par(leading: 0.4em, spacing: 0.35em)
  #text(weight: 800, size: 8.6pt)[#title] \
  #body
]
#let arrow = pdf.artifact(align(center + horizon, text(size: 13pt, weight: 700, fill: green)[›]))

// ── Cover ────────────────────────────────────────────────
#grid(
  columns: (auto, 1fr),
  column-gutter: 14pt,
  align: horizon,
  pdf.artifact(image("architecture-turtle.svg", height: 64pt)),
  [
    #heading(level: 1, outlined: false)[Unturtle for macOS]
    #v(8pt)
    #text(size: 15pt, weight: 700, fill: green)[The complete reference]
  ],
)
#v(14pt)
#text(size: 12pt)[Unturtle is a native Mac app that uses the Mac's own camera to notice four ways of slouching: Head drop, Leaning in, Sinking and Side lean. It measures each against your own comfortable Baseline, not an ideal. It nudges gently, becomes rarer and not louder when you push back, and ends in a short guided movement break that you confirm. It never locks, dims or blurs the screen outside that break. Camera frames never leave the Mac. It is a work-habit aid, not a medical device.]

#v(14pt)
#table(
  columns: (32mm, 1fr),
  stroke: (_, y) => (top: if y > 0 { 0.5pt + rule }),
  inset: (x: 5pt, y: 5pt),
  fill: none,
  [*Event*], [INDUX 5.0 finale, Theme 10: Environment, Health & Safety (worker ergonomics)],
  [*Team Unturtled*], [Pranav Bhaven Savla (Team Lead), Nivedita Pallai, Akepati Gunavathi],
  [*Date*], [2 November 2026],
  [*Platform*], [macOS 14 Sonoma or later, Apple silicon. Swift 6, SwiftUI and AppKit, AVFoundation and Apple Vision. No third-party packages, no network.],
  [*Status*], [Phases 1, 2 and 3 are built and compile. The Core suite passes 211 tests and the replay passes. The autopilot gate passed after all the polish and review fixes. The Break room has been seen on screen in a Demo mode run. Some things still need a real person: move checks on a real body, a real call, a camera switch, VoiceOver in the Break room and the music levels (section 12).],
)

#v(10pt)
#heading(level: 2, numbering: none, outlined: false)[At a glance]
- Four postures: Head drop, Leaning in, Sinking, Side lean. Each has its own Line, set from your own comfortable posture and your own usual slouch.
- Calibration takes 33 seconds, spoken. A nudge comes after 20 seconds past a Line, or 5 seconds when well past.
- The Ladder is nudge, one chime, then a break suggestion. It stops there. Prompts get rarer after you dismiss them.
- Phase 3 turns the suggestion into a Break invite and a guided full-screen Break room with a Ghost guide, and adds a Sitting clock, call holds, work hours, a camera picker and a Today dashboard.
- Privacy: sandboxed with exactly two entitlements, no network code. Frames are never written.
- 54 recorded decisions, 6 architecture decision records, 211 Core tests.

#v(12pt)
#note("Who this is for")[
  Hackathon judges who want to know what Unturtle does, why it behaves as it does, and how far it has got. Engineers new to the project, who need to find their way around the code. Section 1 says exactly what is built and what is not. Section 5 has the code map. Every diagram has a text version next to it, and the document is tagged for screen readers.
]

#pagebreak()

// ── Contents ─────────────────────────────────────────────
#heading(level: 2, numbering: none, outlined: false)[Contents]
#outline(title: none, depth: 2, indent: 0pt)

#v(10pt)
#heading(level: 3, numbering: none, outlined: false)[How to read this document]
Sections 2 to 4 are for everyone: the problem, the experience and the principles. Sections 5 to 7 explain the engine and are the ones to read before touching code. Sections 8 and 9 describe Phase 3, which is built, tested in the Core and seen in Demo mode, but not yet tried by a real person. Section 10 on privacy and section 11 on accessibility each stand alone. Section 13 lists all 54 decisions. Terms in capitals, such as Baseline or Line, are defined in the glossary in section 15.

Plain wording is deliberate. Where a number is a starting value and not a measured result, the text says so.

// ═══ 1 ═══════════════════════════════════════════════════
== Where the project stands

Unturtle was built in three phases on 2 Nov 2026. Phase 1 ported the browser prototype to a native Mac app. Phase 2 rebuilt the detector. Phase 3 turns the app from a demo into a day-long utility with a guided break.

#T((1fr, 28mm, 2fr), ("Area", "Status", "What exists"),
  [Camera capture, Apple Vision pose and face, the seam], built, [`CapturePipeline`, `PoseEstimator`, 10 Hz analysis, 15 or 30 fps camera.],
  [Four-posture detector, smoothing, tracking, calibration], built, [Phase 2. Tested by the Core suite and the replay tool.],
  [The Ladder and policy, Endurance, Loosening, Good moments], built, [Phase 2. Plain rules with a logged reason for each step.],
  [Camera-moved check, launch check, Someone near, Someone else], built, [Phase 2. Replay scenes cover each.],
  [Break invite with the tiny first ask, one shared budget, `Later`], built, [Phase 3. Rules in `InterventionPolicy`, covered by Core tests.],
  [Move checks, routines, `GuidedBreak` state machine, Ghost data], built, [Phase 3. Core tests pass. The roll and yaw signs for "your left" are assumptions until tried on a real camera.],
  [Sitting clock, Day strip, work hours, setup hint, pause, call-hold logic], built, [Phase 3. `SittingClock`, `DayLog`, `WorkHours`, `SetupHint` and `Session` wiring, covered by Core tests.],
  [Break room: mirror with the room softened, filled Ghost figure, HUD, Keep going, summary], built, [Seen on screen in a Demo mode run with the stock clip. Move checks, music levels and VoiceOver in the room still need a real person. The Keep going card was not captured.],
  [Generated break music and cue tones], needs, [Built (`BreakMusic.swift`). Levels not yet judged by ear.],
  [Call monitor, camera picker], needs, [Built. A real call and a camera switch have not been tried.],
  [Today dashboard, native tabbed Settings, new menu bar label], built, [Built and compiling. An agent looked at the dashboard in dark mode only.],
  [Core suite and replay], built, [211 tests pass and the replay passes (leaning in caught after 10.5 s, 0 false prompts while seated), at commit `72eb8ea`.],
  [Autopilot gate], built, [Passed end to end at `-speed 6` after all the polish and review fixes (invite, Break room, Keep going, summary, Done; `INFERENCE_MS_AVG` 14.79). It also passed at the first Phase 3 integration, commit `10a15fa`.],
  [Installed Release build], built, [A Release build is installed in `/Applications`. Its entitlements are exactly `app-sandbox` and `device.camera`, and `codesign --verify --deep --strict` passes. It has not been launched.],
  [Demo mode, sandbox with two entitlements, no network code], built, [Stock clip, compressed clock. Checked by `codesign` and `grep` (section 10).],
)

#v(6pt)
#note("What the numbers mean")[
  *211* is the count of Swift Testing cases in the Core package (`grep -c "@Test"` over the test files, listed in section 12). `swift test` takes about two to four minutes because the replay suite runs every scene. The 107 of Phase 2 grew by the Phase 3 tests and by the review fixes. The synthetic-scene replay table in section 12 is from the Phase 2 Release run. Where the code and `phase3-design.md` differ, the code wins, and the file's "As built" section lists the differences.
]

#v(4pt)
*Still needs a person.* Move checks on a real body (the roll and yaw sign assumptions). A real call holding prompts. A camera switch, including Continuity Camera. VoiceOver in the Break room. Music levels. The Break room has been seen in Demo mode, but not with a real person. Section 12.5 has the full list.

=== Claims this document does not make

`SOURCES.md` lists claims the team must not use. This document follows that list.

- Unturtle is not described as the first or only webcam posture app, the only private or on-device one, the only calibrated one, or the only one with breaks.
- No health outcome is claimed. There is no posture score.
- "69% have neck or back pain" is not said. The 69% counts any work-related musculoskeletal disorder (section 2).
- "WHO says posture causes back pain" is not said. The WHO page does not name posture as a risk factor.

// ═══ 2 ═══════════════════════════════════════════════════
== The problem and who it is for

Students and developers spend hours leaning toward laptop screens. People call the head-forward hunch "turtle neck", which is where the name comes from. The original working name, SlouchLock, promised a screen lock that the competition spec rules out ("Never use an unavoidable system lock"), and "slouch" scolds the user. Unturtle names the fix and not the fault.

=== What the verified sources say

#T((1fr, 2.2fr), ("Fact", "Source and limits"),
  [69% of 500 Chennai software professionals reported a work-related musculoskeletal disorder in the previous 12 months.], [Saleem M et al., IJCMPH 2015;2(4):367-372. The figure counts any such disorder, not neck or back pain alone.],
  [The neck was the most affected region: 29.56% of those with a disorder. Lower back was next at 22.89%.], [Same study.],
  [34.4% (172 of 500) took breaks at regular intervals. Taking fewer breaks was significantly associated with a disorder.], [Same study. An association, not proof of cause.],
  [Low back pain affected 619 million people in 2020 and is the single leading cause of disability worldwide.], [WHO fact sheet, 19 June 2023. Its listed risk factors include low physical activity. Posture is not named.],
  [In a study of clinical reminders, the likelihood of acceptance dropped by 30% for each additional reminder per encounter.], [Ancker JS et al., BMC Med Inform Decis Mak 2017;17:36. Clinicians and electronic health record reminders, so an analogy for Unturtle and not a measurement of it.],
)

#v(4pt)
The design follows from two of these facts. Fewer breaks go with more disorders, so the product is built around getting a real break taken. Extra reminders lower acceptance in the one study we have, so the product is built to prompt less after you push back.

=== Who it is for

Two groups, from the sources: about 6 million direct tech employees in India (NASSCOM Strategic Review 2026, financial year 2026 estimate), and 4.50 crore higher-education students (AISHE 2023-24, via a PIB release of 8 July 2026). The first group does most of its work seated at a laptop. So does a student on an assignment. Neither group is a measured user base for Unturtle. The pilot described below would be the first measurement.

=== Other apps, and what we do and do not claim

All entries come from each product's official page, checked on 14 Oct 2026. The comparison was last checked against official pages on that date.

#T((32mm, 1fr), ("App", "What its official page says"),
  [SlouchSniper], [macOS, webcam, on-device. Dims the screen. User-set modes.],
  [Dorso / Posturr], [macOS, webcam or AirPods, local. Blurs the screen. Fixed sensitivity.],
  [SitApp], [Mac, webcam, local, personal model. Break reminders and guided movement. No confirmation or response-based adaptation stated.],
  [Nekoze], [macOS, camera. Last update 2022.],
  [Posture Pal], [AirPods motion. No camera.],
  [Upright GO 2], [A wearable.],
  [Stretchly, Workrave, BreakTimer], [Timers with no camera. Optional fullscreen or blocking breaks.],
)

#v(4pt)
The claims we may make are narrow. No product we checked says it adapts reminder intensity or timing to how the user responds. None pairs camera posture sensing with a movement break the user confirms. Every camera-based app we verified is macOS-only. On-device processing and personal calibration already exist in other apps, so we do not claim them as new. What we claim as new is reminders that adapt to how you respond, plus a break you confirm, with no lock.

=== The planned pilot

A one-week pilot with 15 to 30 volunteers would compare fixed reminders with adaptive ones. It would measure alert acceptance, confirmed breaks, false alerts per hour, 7-day retention and annoyance, and the results would be published even if they are poor. A later step is a college-sponsored pilot with opt-in, aggregate numbers only, and no person-level reports to teachers or employers. None of this has been run.

// ═══ 3 ═══════════════════════════════════════════════════
== What using Unturtle is like

This section follows one person through a day. Sections 3.1 to 3.5 describe the detector and the Ladder (Phase 2). Section 3.6 is the Phase 2 break, which Phase 3 replaces. From section 3.7 on, the guided break and the day features are Phase 3, built but not yet seen running on a real person.

=== Consent

On first launch a small Consent window explains what Unturtle does before macOS asks for camera access. It says that frames are processed on the Mac and dropped, and that nothing is uploaded. "Not now" leaves the app usable with the camera off. Turning the camera on sets a `consented` flag, so later launches skip the window while access stays granted.

=== Calibration

Calibration has two spoken steps, 33 seconds in all.

+ *20 seconds sitting as you do when comfortable.* This sets your Baseline: where you sit, how big you look, and a reference value for each posture. It also records each posture's Wobble, the natural spread while you sit comfortably.
+ *3 seconds to get ready, then 10 seconds of your usual slouch.* Each Line is placed halfway between comfortable and your slouch, for any posture your slouch moved clearly. Other postures keep a default Line.

The steps are spoken: as a VoiceOver announcement when VoiceOver is running, otherwise by the system speech voice. If fewer than 10 steady samples are collected, the app says "Couldn't see you clearly" and starts again. A saved Baseline lets later launches skip calibration. Recalibrate runs both steps. Re-baseline runs only the 10-second comfortable step and keeps your Lines.

In Phase 3, the last calibration screen adds a Setup hint when one applies (section 9.6).

=== Monitoring: four postures

While monitoring, Unturtle reads four postures every frame it analyses.

#T((24mm, 1fr, 30mm), ("Posture", "What it means", "Default Line"),
  [*Head drop*], [Your head sits lower over your shoulders than in the Baseline. Chin down adds weight but never triggers alone.], [12% lower],
  [*Leaning in*], [You are closer to the screen than in the Baseline, read mostly from face size.], [15% closer],
  [*Sinking*], [Your shoulders sit lower in the chair while your distance stays the same.], [0.40 face heights],
  [*Side lean*], [Shoulders and head tilt to one side compared with the Baseline.], [9 degrees],
)

#v(4pt)
There is no single score. When a posture has stayed past its Line, the one furthest past names the nudge. Section 6 has the measurements.

=== The Ladder

When a posture has stayed past its Line for 20 seconds (5 seconds if it is twice past), the Ladder starts.

+ *Nudge.* A small corner panel names the posture and the fix, for example "You've moved in close". It never takes keyboard focus.
+ *Chime.* If you ignore the nudge for 30 seconds, the panel gets a coral outline and one soft two-tone chime plays.
+ *Break suggestion.* A minute after the chime, a card offers a break. In Phase 3 this becomes the Break invite.

Sit back up and the nudge clears by itself. A two-second note, "Back to your baseline", follows and is counted as a self-correction. You can press Dismiss, or "Not slouching" if the nudge was wrong. The Ladder never goes beyond a break suggestion. It does not lock, dim or blur the screen.

=== How it adapts to you

- Dismissing a nudge quiets that posture for 5 minutes. A second dismissal within an hour turns the next prompt into a break suggestion, with the reason shown.
- "Not slouching" loosens that posture's Line by a quarter of its calibrated size, up to double. Settings has Undo and Reset.
- After a break suggestion is dismissed, Unturtle is quiet for 15 minutes, then 45 from the second time.
- After three observed holds, Unturtle can suggest a break before you slouch (Endurance, section 7.3).
- Hands near your face, a head turned away, or arms raised are not measured at all (a Freeze).
- Someone else sitting in your chair pauses measuring. A colleague beside you holds prompts.

=== The break in Phase 2

In Phase 2 the break is a two-minute panel. The camera ticks off coarse signals: stood up, away from the desk, back in your seat. The break counts only when you press "I took a break". The camera supports your answer and never replaces it.

=== The Break invite and the Break room

In Phase 3 the Break suggestion becomes a Break invite that asks for one 20-second move. Titles depend on the reason: "Try one 20-second stretch?" for a posture, "You've been sitting for 52 min. Stand up for 20 seconds?" for a long sit, "A quick stretch before your usual slouch?" for Endurance and "Ready for a short stretch?" for a break you ask for. Buttons are Start, Later (20 min) and Dismiss, with a one-line "Why". Later means 20 minutes: it replaces the 30-minute invite budget.

Start opens the Break room, a borderless window that covers the whole screen you are working on, menu bar included. It shows your mirrored camera image with the room behind you softened. A translucent Ghost guide, a filled figure anchored to your shoulders, performs each move. Your own skeleton is drawn on top, and joints glow green as you match the move. A hold ring fills only while you are in the pose. Each move starts with a 3-2-1 watch. Music generated on the Mac follows the moves. After the first move the room asks "Keep going?". Space skips a move, Return takes the main button, Esc leaves and M mutes. The room ends on a summary, such as "4 of 5 moves" and "On your feet 1 min 10 s". You tap Done to count the break. Section 8 has the detail.

=== The Sitting clock, calls, pause and work hours

The menu bar shows the turtle glyph and your current sit, for example "42m". If you sit past your limit (20 to 90 minutes, default 50), the same invite appears, asking you to stand for 20 seconds. Two minutes away from the seat in a row resets the sit. Time with the Mac locked, asleep or switched to another user counts as away. While any other app is using a microphone for 10 seconds or more, prompts are held and the menu bar reads "on a call". Pause offers 30 minutes, 1 hour or until tomorrow, hides any prompt, ends a break in progress (counted as skipped) and turns the camera off. Optional work hours keep the camera off outside them ("off hours"), including at launch.

=== Today and the menu bar

The main window is a Today dashboard. At the top are your current sit and Take a break now. Below are sitting today, longest sit, breaks, times you sat back up and nudges, then a Day strip: one bar of the day coloured for sitting, away, break, call and off. It shows today only. The camera view, the policy log and the ladder diagram are gone from the main window. The menu bar popover repeats the status, the current prompt (including Keep going), Take a break now, Pause, Settings and Quit.

// ═══ 4 ═══════════════════════════════════════════════════
== Principles

#T((38mm, 1fr, 40mm), ("Principle", "What it means in practice", "Where it shows"),
  [*Your baseline, not an ideal*], [Every reading is a difference from how you sit when comfortable. There is no textbook posture and no score. The glossary bans "ideal", "correct posture" and "score" in user copy.], [Calibration, Lines, Good moments],
  [*Gentle and adaptive*], [Prompts get rarer, not louder. Dismissing quiets a posture. Ignoring everything ends at a suggestion, then silence. The Ladder has no level beyond a break suggestion.], [Policy rules, cooldowns, one shared budget],
  [*The camera supports, you confirm*], [A coarse camera signal can show you stood up or matched a move. A break counts when you say so.], [Done button, "I took a break"],
  [*Privacy the OS enforces*], [The sandbox has no network entitlement, so macOS blocks any upload. Nothing is recorded. The claim can be checked with two commands.], [Section 10],
  [*Rules you can read*], [A rule-based policy, not a learned model. Every change writes a plain sentence with its time. The sentence is the answer to "Why am I seeing this?".], [ADR 0002, `InterventionPolicy`],
  [*Stay in control*], [Pause, snooze, meeting mode and quit are one click away. Levels 1 to 3 never take focus. Only a break you chose does.], [Panels, menu bar],
  [*Accessible from the start*], [VoiceOver hears every prompt. The popover repeats each panel button. Reduce Motion and contrast are respected. The hotkey avoids the VoiceOver modifier.], [Section 11],
  [*Honest claims*], [A work-habit aid, not a medical device. No health-outcome claim. Thresholds are starting points, said as such.], [Copy, this document],
)

// ═══ 5 ═══════════════════════════════════════════════════
== Architecture overview

=== The seam

The code is two parts with one narrow join.

- *The app target* (`Unturtle/`) holds the camera, Apple Vision, windows, panels, sound and system integration. It is Swift 6, SwiftUI and AppKit.
- *UnturtleCore* (`Packages/UnturtleCore/`) is a pure Swift package. It has no AppKit, SwiftUI, AVFoundation or Vision. Every rule can be tested with no camera.

Only `Sendable` values cross between them. `PoseFrame` carries every person's `Landmarks` (nine joints with confidence) and every `FaceBox` (with roll, yaw and pitch in degrees). `BackgroundCheck` carries one number, the background shift. Pixel buffers stay on the capture queue and are used only for Vision. This is checked by what the Core package does not import.

=== The deep module

`Session` is the deep module. The app feeds it analysed frames and time through `tick(frames:background:dtReal:)`. It feeds it user choices through `perform(_:)`. Both return a list of `SessionEffect` values in order, and the app renders them. Inside, the order for each frame is fixed:

`SubjectTracker` → `PoseSmoother` → `GeometryReader` → `PostureDetector` (with `PostureMeter` per frame) → `InterventionPolicy`.

`Session` also owns calibration, the guided break, the Sitting clock and Day log, meeting mode, pause, call holds, scene checks, counts and event summaries. Time is a Sim clock that runs faster than real time in Demo mode, so every rule's timing reads that clock. `AppModel` adapts `Session` to the app and is the only API views use. Views read `AppModel`, never Core internals.

=== The Phase 3 session API

Phase 3 added to the same two calls and did not add a third.

- *Actions:* `startBreak` (from the invite), `takeBreakNow`, `skipMove`, `keepGoing`, `enough`, `leaveBreak`, `endBreak(took:)`, `later`, `setOnCall`, `setSitLimit`, `newDay`, `clearToday`.
- *Effects:* `showInvite(reason)` for the Break invite, `breakEvent` for each step of a guided break, and `persistDay(record)` to save today.
- *Time:* `SessionConfig.breakSpeed` sets the Break room's sim speed. Demo mode runs the room in real time so people can follow it, and the autopilot keeps the fast clock. `idle(seconds:away:)` books real time that passed with no tick, such as a pause, as an off segment, and a lock or sleep as away.
- *Standing:* `PostureDetector.stood` is latched, so `Session` keeps its own `standing` flag. It is set when the shoulders rise above seated height and cleared when they are seen back down. It feeds both presence for the Sitting clock and the Move checks.

=== Threads and rates

#T((40mm, 28mm, 1fr), ("Part", "Rate", "Notes"),
  [Camera capture], [15 or 30 fps], [15 fps normally. 30 fps while the Break room mirror is wanted. (Phase 2 also ran 30 fps for a main-window preview; that preview is gone.) Runs on a serial capture queue.],
  [Vision analysis], [at most 10 Hz], [One request handler performs body pose and face rectangles together. Cap enforced as 0.097 s between analysed frames.],
  [`Session.tick`], [30 Hz], [A main-actor timer of 1/30 s. `dtReal` is capped at 0.1 s. It drains the pipeline's queued frames each tick.],
  [Background check], [every 5 s], [A 160 × 120 grey thumbnail with people masked out, aligned to a reference. Only the shift crosses the seam.],
  [Mirror (Phase 3)], [30 fps], [Only while the Break room is open. Person segmentation and Core Image on the capture queue, into a small pool of buffers. Analysis stays at 10 Hz.],
)

#v(4pt)
The pipeline queues at most 20 analysed frames. The oldest is dropped past that. One Vision call costs about 12 ms in the replay tool and about 18 ms in the running Release app (`INFERENCE_MS_AVG`). At 10 Hz that is 12 to 18% of one core on a MacBook Air M4.

=== Module diagram

#figure(
  alt: "Block diagram, left to right. Camera and Vision in the app target produce PoseFrame and BackgroundCheck values. They cross the seam into UnturtleCore, where Session holds the tracker, smoother, detector and policy, plus Phase 3 guided break, sitting clock and day log. Session returns SessionEffects to AppModel, which drives views, panels, the Break room, sound and system services. Pixel buffers never cross the seam.",
  caption: [The pipeline. Dashed outlines are new in Phase 3. Green is the seam.],
  {
    layout(size => {
      let gap = 6pt
      let w = (size.width - 4 * gap) / 5
      grid(
        columns: (1fr, gap, 1fr, gap, 1fr, gap, 1fr, gap, 1fr),
        align: horizon,
        box-node("1. Camera and Vision", [`CameraFrameSource` or the demo clip. `PoseEstimator`: body pose and face rectangles. Pixels stay on the capture queue.]),
        arrow,
        box-node("2. The seam", [`PoseFrame` and `BackgroundCheck`: values only.], fill: green, fg: white),
        arrow,
        box-node("3. Session in UnturtleCore", [Tracker, smoother, geometry, detector, policy, calibration. Phase 3: guided break, sitting clock, day log.], dashed: false),
        arrow,
        box-node("4. SessionEffect", [An ordered list: show prompt, chime, toast, event, persist, break events.]),
        arrow,
        box-node("5. AppModel and views", [`PanelController`, windows, menu bar, sound, history. Phase 3: Break room, mirror, music.], dashed: true),
      )
    })
  },
)

*Text equivalent of the diagram.*

+ The camera (or in Demo mode a stock video clip) delivers frames to `CapturePipeline` on the capture queue.
+ `PoseEstimator` runs Apple Vision and returns joints and faces. The pipeline wraps them into a `PoseFrame` at most 10 times a second. Every 5 seconds it may also produce a `BackgroundCheck`. The pixel buffer is then dropped.
+ `PoseFrame` and `BackgroundCheck` are the seam. They are the only things that cross into UnturtleCore.
+ `Session` picks the user, smooths, measures, decides, and returns `SessionEffect` values.
+ `AppModel` turns effects into panels, sounds, stored events and saved settings. In Phase 3 it also starts and stops the Break room mirror and the music, and passes `CallMonitor` and work hours into `Session`.

=== Code map

Paths are under `5_Mac_App/`. Core is `Packages/UnturtleCore/Sources/UnturtleCore/`.

#T((56mm, 1fr), ("File", "What it holds"),
  [Core: `Session.swift`], [The deep module. `tick`, `perform`, `SessionAction`, `SessionEffect`, calibration hand-off, break flow.],
  [Core: `InterventionPolicy.swift`], [The Ladder rules, cooldowns, snooze, the Policy log and the Reason text.],
  [Core: `PostureDetector.swift`, `Posture.swift`], [Sliding-window decision, Loosening, Good moments. `PostureMeter` formulas, Lines, Baseline, Freeze.],
  [Core: `Geometry.swift`, `Smoothing.swift`], [Confidence gates, sticky ear, Freeze inputs. Median, One Euro, `PoseSmoother`.],
  [Core: `SubjectTracker.swift`], [Seat spot tracking, Someone else, Someone near.],
  [Core: `BaselineCalibrator.swift`, `SceneCheck.swift`], [Calibration steps and Line formula. Camera-moved and launch checks.],
  [Core: `Endurance.swift`, `EventSummary.swift`, `HistoryStore.swift`], [Learned hold time. What history keeps. The only file writer.],
  [Core: `PoseFrame.swift`, `Landmarks.swift`], [The seam types.],
  [Core: `SimClock.swift`, `DemoDirector.swift`, `Autopilot.swift`], [Sim time. Demo timing. The autopilot script as data.],
  [Core, Phase 3: `Move.swift`, `MoveCheck.swift`, `Ghost.swift`, `Routine.swift`, `GuidedBreak.swift`], [The 14-move library with its wording. Per-move checks and the sign assumptions. Ghost keyframes. Routines per reason. The Break room state machine and `BreakEvent`.],
  [Core, Phase 3: `SittingClock.swift`, `DayLog.swift`, `WorkHours.swift`, `SetupHint.swift`], [Current sit, today and longest. Day strip segments. Work hours with overnight spans. The one-time setup hint.],
  [Replay: `UnturtleReplay/`, `unturtle-replay/`], [Synthetic person, scenes, replay driver and CLI. Not linked by the app.],
  [App: `App/AppModel.swift`], [Observable view API, timer, effect rendering, settings, announcements.],
  [App: `App/PanelController.swift`], [Non-activating floating panels for the Nudge, the Break invite, the camera-moved prompt, toast and edge glow. It also owns the Break room controller.],
  [App: `Capture/FrameSource.swift`], [`FrameSource` protocol and `CapturePipeline`: analysis rate, background check, and the mirror slot, which is the only path from a frame to the screen.],
  [App: `Capture/PoseEstimator.swift`], [Vision body pose and face rectangles to Core values.],
  [App: `System/*`], [`Chime`, `GlobalHotkey`, `LaunchAtLogin`, `PrivacyMeter`, `SystemEvents` (sleep and lock), `CallMonitor` (per-process input detection), `BreakMusic` (generated music and cue tones).],
  [App: `Capture/MirrorRenderer.swift`, `CameraList.swift`, `CameraFrameSource.swift`], [Segmentation and the softened mirror. The camera list and picker. The real camera source.],
  [App: `UI/BreakRoom/*`], [`BreakRoomController` (the key-taking panel and its keys), `BreakRoomView`, `GhostOverlay`, `BreakRoomHUD`, `KeepGoingCard`, `SummaryCard`, `MirrorView`.],
  [App: `UI/Panels/InvitePanel.swift`, `UI/MenuBar/*`, `UI/Windows/*`], [The Break invite. The menu bar label and popover. Main (Today), Settings, Consent and Calibration windows.],
  [App: `UI/*`, `App/Copy.swift`, `App/Copy+Break.swift`], [All user-facing wording, including the Break room copy.],
)

// ═══ 6 ═══════════════════════════════════════════════════
== Detection in depth

This section covers Phases 1 and 2, which are built. Numbers come from `PostureDetector.swift`, `Posture.swift`, `Geometry.swift`, `Smoothing.swift`, `SubjectTracker.swift`, `BaselineCalibrator.swift` and `SceneCheck.swift`.

=== Why Apple Vision

The browser prototype used MediaPipe Pose. The Mac app uses Apple's `VNDetectHumanBodyPoseRequest` and `VNDetectFaceRectanglesRequest` (ADR 0001). They ship with macOS, so there is no model download, no third-party code and nothing that could touch the network. The two models differ, so the prototype's 15 ms (measured on an M4 in Chrome) and the Mac's 12 to 18 ms are not comparable. Windows is untested.

=== The four postures and how each is measured

Head features are divided by *face height*, which barely changes when your body turns. If no face is seen, shoulder width times your calibrated face-to-shoulder ratio is used. Coordinates are corrected for the frame's aspect ratio, so distances and angles are true. All values are positive toward slouching.

#T((22mm, 1fr, 40mm), ("Posture", "How it is measured", "Line: default, tightest, loosest"),
  [*Head drop*], [How far the nose and the chosen ear sit above the shoulder midpoint, in face heights, compared with the Baseline. The two ratios are averaged and the result is 1 minus that mean. If your chin is 5 degrees or more below the Baseline pitch, the value is scaled up, to 1.5 times at 15 degrees. Pitch alone never triggers.], [12%, 7%, 30%],
  [*Leaning in*], [Face height against the Baseline, weighted 2 to 1 with shoulder width when both are seen. Face alone or shoulders alone when only one is.], [15%, 8%, 40%],
  [*Sinking*], [Shoulder midpoint drop in face heights. Leaning in also lowers the shoulders in frame, so Sinking fades out as Leaning in grows from 5% to 15%.], [0.40, 0.20, 1.0 face heights],
  [*Side lean*], [The change in shoulder-line tilt, plus half the change in head roll, in degrees.], [9°, 5°, 20°],
)

#v(4pt)
The spike measurements back these choices (`spike-vision-2.md`, on the stock clip, macOS 27.2, M4). Shoulder width grew 14% as the person turned, while face height grew only 5%, so dividing by shoulder width inflated Phase 1's single drift number. Face-height division is the fix. Three signals were rejected: 3D body pose (51 ms per frame, a fixed template skeleton, head-forward change of 7 mm against a 9 mm spread), face height divided by shoulder width as a posture (it moved the wrong way), and eye distance over shoulder width (flat). Face pitch (3.6 ms) is used for Head drop only. ADR 0004 records the choice of four postures over one combined distance.

=== Confidence gates

Vision's confidence runs lower than MediaPipe's visibility. In the first spike, at gate 0.4, 104 of 104 calibration frames and 80 of 84 leaning frames passed, while at 0.6 only 94 and 43 did. The right ear returned confidence 0 on every seated frame of the clip, so Unturtle reads the one confident ear when only one is found. Phase 2 made the gates per posture: a joint counts at confidence 0.35 or higher and an ear at 0.4 or higher. Each posture needs only its own joints. The ear source changes only after 0.5 seconds of wanting a different one (the sticky ear).

=== Subject tracking by Seat spot

Vision gives no persistent person ID. `SubjectTracker` follows its own subject (ADR 0005). It never uses face recognition.

- While tracking, it accepts a candidate within 0.75 shoulder widths of the last position and 0.67 to 1.5 times the size.
- After a loss of more than 2 seconds, it picks someone up again only within one shoulder width of the calibrated Seat spot and at 0.6 to 1.7 times the size.
- A face with no body (you leaned in close) still counts, so only Leaning in can be read.
- *Someone else.* After you have been gone 10 seconds or more, the returning person's face-to-shoulder ratio is checked over 3 seconds. If it is more than 25% off yours, measuring pauses ("Someone else is here") until the ratio is back within 15%. Two people of similar build look like one user. That limit is accepted.
- *Someone near.* Anyone else at least half your size and not on top of you, for 15 seconds, holds prompts until they have gone for 5 seconds. It is a Settings toggle, on by default.

=== The smoothing chain

Each value passes through two filters, once per analysed frame, by timestamp.

+ *Median of the last 5.* This removes one-frame glitches.
+ *One Euro filter* (Casiez, Roussel and Vogel, CHI 2012). It smooths hard while a value is still and follows quickly while it moves. Positions use a minimum cutoff of 0.6 Hz and beta 4. Angles use 0.6 Hz and beta 0.05.

A gap of more than a second restarts a value's filters. A joint below 0.1 confidence is not fed in and keeps its last smoothed position. A new track resets all smoothing.

=== The sliding-window decision

The decision runs over counted time, which excludes Frozen time.

#T((1fr, 1fr), ("Rule", "Value"),
  [Posture triggers], [Past its Line for at least 70% of the last 20 s (14 s), or at least twice past it for 70% of the last 5 s (3.5 s).],
  [Several triggered], [Sorted by mean score over the last 5 s; the furthest names the nudge.],
  [Drifting clears], [Every posture under half its Line (the All-clear line) for at least 80% of the last 3 s, and the lead posture must be seen.],
  [Away], [Nothing measurable for more than 25 s.],
  [Stood (latched)], [Shoulders rise more than 0.08 frame heights above the Baseline. The break flow resets it.],
)

=== Freezes

A Freeze counts nothing and resets nothing. There are three.

- *Hand near face*: a wrist within 1.2 face heights of the head.
- *Head turned*: face yaw more than 30 degrees from your Baseline yaw.
- *Arms raised*: a wrist more than 1 face height above the shoulders, or an elbow more than 0.3 above.

Chin-on-hand slouching goes undetected (accepted, DECISIONS 18).

=== Lines from your own slouch

Calibration measures each posture while you are comfortable and while you slouch. The Line for a posture is:

- never tighter than 3 times the Wobble (1.4826 times the median absolute deviation, times 3), and never tighter than the posture's tightest value;
- half the slouch value, if the slouch moved the posture by at least 1.25 times that floor;
- otherwise the default, held between the floor and the loosest value.

So your own slouch always crosses its Line. A slouch at least twice a Line counts as far past it, which is why slouching that far again nudges after 5 seconds, not 20. The 1.25 factor replaced an earlier 2.0, which left the Line at the 12% default when the stock clip's slouch moved Head drop by 12% against a 7% floor.

=== Loosening and Good moments

*Loosening.* "Not slouching" adds a quarter of that posture's calibrated Line, four times at most (double). It also ends the current drift. Undo removes the latest. Reset removes all.

*Good moments.* Two events show you are comfortable: sitting back up after a nudge, and a confirmed break followed by easy sitting within 60 seconds. At each, the Baseline moves 10% toward the last 3 calm seconds, but never more than half a Line from what you calibrated. It needs at least 2 calm seconds.

=== Camera moved, launch check

A 160 × 120 grey thumbnail, with every person's region masked, is taken at the end of calibration and kept in memory (ADR 0006). Every 5 seconds the current frame is reduced the same way and aligned with `VNTranslationalImageRegistrationRequest` (under 1 ms). A shift of 4% of the width or more on three checks in a row asks "Did the camera move?" with a 10-second Re-baseline. A saved Baseline is checked at launch instead: the first 5 seconds of steady samples must match it (seat position within 0.15 across and 0.12 down, size within 0.75 to 1.33 times). If not, "Things look different from last time". After a camera stop, the launch check runs again. Demo mode turns both off.

=== Measured results

#T((1fr, 1fr), ("Measure", "Result and source"),
  [Vision time, Phase 1 body pose alone], [About 7 ms per frame (6.8 ms mean, 8.1 ms p95) in `spike-vision.md`.],
  [Vision time, Phase 2 body plus face], [About 12 ms in the replay tool, about 18 ms in the Release app. 12 to 18% of one core at 10 Hz.],
  [3D body pose], [51 ms. Rejected.],
  [Background registration], [0.8 ms.],
  [Hardware], [One MacBook Air M4. No other machine measured.],
)

// ═══ 7 ═══════════════════════════════════════════════════
== The Ladder and the policy

=== The rungs

#figure(
  alt: "Five boxes in a row, left to right: level 0 Observe, level 1 Nudge, level 2 Chime, level 3 Break suggestion, which becomes the Break invite in Phase 3, and level 4 Break, which becomes the Break room in Phase 3. Arrows between them carry the timing: 20 seconds past a Line, 30 seconds, 1 minute, and the user's choice to start.",
  caption: [The Ladder. Timings are in the table below.],
  {
    grid(
      columns: (1fr, 14pt, 1fr, 14pt, 1fr, 14pt, 1fr, 14pt, 1fr),
      align: horizon,
      box-node("0 Observe", [Measure only. Nothing shown.]),
      arrow,
      box-node("1 Nudge", [Corner panel names the posture.]),
      arrow,
      box-node("2 Chime", [Same panel, coral outline, one chime.]),
      arrow,
      box-node("3 Break suggestion", [Phase 3: Break invite, one 20 s move.], dashed: true),
      arrow,
      box-node("4 Break", [Phase 3: Break room, guided.], dashed: true),
    )
  },
)

#T((26mm, 1fr, 1fr), ("Level", "What you see", "Moves on"),
  [*0* Observe], [Nothing. Unturtle measures.], [A posture fills its Trigger window: 20 s past a Line, or 5 s when twice past.],
  [*1* Nudge], [A corner panel naming the posture and the fix. Non-activating.], [Chime 30 s after the nudge.],
  [*2* Chime], [The same panel with a coral outline and one two-tone chime (660 Hz, then 880 Hz at 0.18 s).], [Break suggestion 1 min after the chime (90 s after the nudge when the chime is off).],
  [*3* Break suggestion], [A card offering a break, with "Why am I seeing this?". In Phase 3, the Break invite.], [Hides after 6 min, then 10 quiet minutes. Or you answer.],
  [*4* Break], [Phase 2: a two-minute panel. Phase 3: the Break room.], [When you answer.],
)

#v(6pt)
Sit back up at level 1 or 2 and the nudge clears (all-clear line held for 3 seconds). At level 3 with no drift, the card still times out after 6 minutes. Seeing "Back to your baseline" counts as a self-correction in Today.

=== Timing and quiet rules

#T((1fr, 1fr), ("Event", "Rule"),
  [Nudge appears], [Posture past its Line for 70% of 20 s, or twice past for 70% of 5 s.],
  [Chime], [30 s after the nudge if ignored and the Chime setting is on.],
  [Break suggestion], [60 s after the chime; 90 s after the nudge with the chime off.],
  [Break suggestion ignored], [Hides after 6 min. Quiet for 10 min. No further escalation.],
  [Dismiss a nudge], [That posture is quiet for 5 min. Other postures can still prompt.],
  [Two nudge dismissals within 60 min], [The next prompt is a break suggestion, with the reason "You've dismissed two nudges since 10:42. Another reminder won't help, so here's a break instead."],
  [Remind me in 20 min], [Nothing for 20 min.],
  [Dismiss a break suggestion], [Quiet for 15 min; for 45 min from the second time.],
  [Break confirmed], [No prompt for 10 min. Dismissal history clears. Ladder restarts. The Baseline may learn.],
  [Break skipped], [Quiet for 10 min.],
  [Nudge marked "Not slouching"], [That Line loosens by a quarter. That posture is quiet for 5 min.],
  [Unsure, away, Frozen, someone else], [The Ladder's timers hold. They do not run and do not reset.],
  [Meeting mode, Someone near (if on), camera-moved prompt], [Every prompt is held and any shown one is hidden.],
)
=== Endurance

Endurance is the one learned number. A hold is the time from the start of monitoring, or from a confirmed break, to the next drift. The last 7 holds are kept. After 3, Unturtle offers a break suggestion 3 minutes before the median hold, never before 10 minutes, and once per fresh start. Its Reason is plain: "Your posture usually holds about 40 minutes after a break. It's been 37." (the numbers vary). Endurance holds are kept in `UserDefaults`.

=== The Policy log and Reasons

Every transition writes a sentence with its time to the Policy log, for example "Nudge ignored 30 s → level 2, one soft chime." The log is also spoken to VoiceOver after a user's response, so a choice is never silent. In Phase 3 the log leaves the interface (DECISIONS 45) but is still written to the Console. Prompts keep a one-line "Why".

=== Phase 3 changes to the policy

- Level 3 is the Break invite. An `inviteReason` names why it came: a posture from the Ladder, Endurance, a long sit from the Sitting clock, or a break you asked for.
- *One budget* (DECISIONS 52). No invite of any kind within 30 minutes of the last one, whichever kind it is. The exception is a Ladder escalation after two dismissals, which keeps decision 33. `lastInviteAt` is set whenever an invite shows. An invite that the budget blocks waits at its level and is not dropped. Endurance is tried before the long-sit invite. "Take a break now" does not touch the budget.
- *Later replaces the budget.* "Later (20 min)" means 20 minutes. It clears `lastInviteAt` so the snooze, not the 30-minute budget, decides when the next invite may show.
- *Call holds* (DECISIONS 50). "Held" covers meeting mode, Someone near, the camera prompt and being on a call. When a call ends, any invite waits a further 60 seconds.
- *Pause* hides any Nudge or invite. A pause during a break ends it, counted as skipped.
- Nudge, chime, dismiss and timeout rules from Phase 2 are unchanged.

// ═══ 8 ═══════════════════════════════════════════════════
== The guided break

This section describes the guided break as built (DECISIONS 34 to 48, the review sub-decisions, and the "As built" section of `phase3-design.md`). The Core logic has tests. The Break room has been seen on screen in a Demo mode run, and nothing here has been tried on a real person.

=== The flow

#figure(
  alt: "Flow of a guided break in seven boxes. One: Break invite, asks for one 20 second move. Two: Break room opens. Three: Watch, 3 seconds, the Ghost shows the move and nothing counts. Four: Move, holds or reps count only while matched, with a 20 second no-match timeout. Five: Keep going, after the first move only, with Continue or That's enough. Six: remaining moves. Seven: Summary, then you tap Done to count the break.",
  caption: [A guided break. Esc leaves the room from any step and goes to the summary.],
  {
    grid(
      columns: (1fr, 10pt, 1fr, 10pt, 1fr, 10pt, 1fr),
      row-gutter: 6pt,
      align: horizon,
      box-node("1. Invite", [One 20 s move.], dashed: true), arrow,
      box-node("2. Break room", [Mirror, Ghost, music.], dashed: true), arrow,
      box-node("3. Watch", [3 s. Nothing counts.], dashed: true), arrow,
      box-node("4. Move", [Counts only while matched.], dashed: true),
      box-node("5. Keep going?", [After move 1. Continue or That's enough.], dashed: true), arrow,
      box-node("6. More moves", [Next move: Watch, then Move.], dashed: true), arrow,
      box-node("7. Summary", [You tap Done.], fill: green, fg: white), [],
    )
  },
)

*Text equivalent.*

+ *Break invite.* A corner card asks for one 20-second move. Buttons: Start, Later (20 min), Dismiss, and a one-line "Why".
+ *Break room.* Start opens a borderless window covering the whole screen with the key window, or the one under the pointer. Other displays are untouched.
+ *Watch.* For 3 seconds the Ghost shows the move. Nothing counts.
+ *Move.* A hold counts only while your pose matches. A rep counts on each up-then-down cycle.
+ *Keep going.* After the first move for any reason, the room asks "Keep going?" with Continue (the rest of the routine) and That's enough (straight to the summary). The popover offers the same choice. With no answer for 60 seconds it goes to the summary.
+ *More moves.* Each further move repeats Watch and Move.
+ *Summary.* For example "4 of 5 moves" and "On your feet 1 min 10 s". Done counts the break. Closing the summary without Done counts as skipped. A one-move break still counts once you tap Done.

=== Why a tiny first ask

The invite asks for one 20-second move and not a two-minute routine. This is a design choice from the foot-in-the-door idea: a small request is easier to accept, and the room then offers more. The research file is clear that this has not been tested on break software (section 8.8). So it is a hypothesis for the pilot, not a result.

=== The Break room

From back to front, the room has these layers.

#T((30mm, 1fr), ("Layer", "Detail"),
  [*Mirror*], [Your camera image, flipped horizontally so your left is on the left of the screen. Vision person segmentation (`VNGeneratePersonSegmentationRequest`, balanced quality) runs on the capture queue, only during a break. Core Image keeps you sharp, blurs the room and dims it to 45%, then flips the result into a small pool of buffers. The latest buffer is the mirror slot. Each frame overwrites it, and it is emptied when the room closes. If segmentation fails, the mirror falls back to a uniform dim.],
  [*Ghost*], [A filled, translucent figure drawn with a SwiftUI `Canvas`: capsule limbs, a torso, a neck and a head. It is placed through your live, smoothed shoulder midpoint and width, so it is scaled to you. It has a soft rim that turns green while you match the move. Each arm is its own outline drawn over the body, so an arm across the chest stays visible. Under Reduce Motion it shows the move's target pose and does not animate.],
  [*Your skeleton*], [Your own joints and limbs are drawn over the mirror. Joints that are on target glow green.],
  [*Header*], [Top left: "Move 2 of 5" and the move name, on a light scrim so white text stays legible over a bright room. Top right: a mute button.],
  [*Bottom bar*], [A dark glass bar holds the hold ring or the rep dots, the instruction and the buttons (Skip move, End break). Above it, segment pills show progress: one pill per move, green when done, white for the current move, dim for those ahead.],
  [*Moments*], [Watch is a 3-2-1 countdown ring. When a hold completes, the ring turns green with a small spring and a "Held" label appears. On a rep it reads "Nice". Under Reduce Motion the spring is skipped.],
  [*Cards*], [Centred glass cards for Keep going (Continue, That's enough) and the summary (Done, Close).],
)

#v(4pt)
The window is a `RoomPanel` at level `.screenSaver − 1`, above full-screen apps and on all Spaces. It fades in over 0.25 s, or appears at once under Reduce Motion. Space, Return, Esc and M reach the room before any control, so they always mean the same thing: skip a move, take the main button, leave, mute. The room's buttons take no keyboard focus but stay labelled for VoiceOver. It is not a lock: you chose the break and you can leave at any time. In Demo mode the room runs in real time, and during a break the demo clip loops its seated section so the Ghost sits on the actor. A standing move plays the clip where she stands up and leaves. The stock clip never stretches, so seated moves time out after 20 seconds in Demo mode.

=== The moves and how each is checked

Each move is checked against your Baseline and scale (face height, or shoulder width times the face ratio). "Left" and "right" are always your own sides. The thresholds are starting values to be tuned with `unturtle-replay`. The Vision sign conventions for "your left" are assumptions, held in two constants (`rollSignLeft` and `yawSignLeft`, both −1) that flip if a real camera disagrees. `Geometry.tilt` and the image layout fix the side-bend sign. Rep moves also need `released`: the shoulders must come back down, not merely stop matching, before a rep counts.

#T((34mm, 22mm, 1fr), ("Move", "Kind", "Signal, relative to your Baseline"),
  [Neck tilt, left or right], [Hold 10 s], [Face roll at least 15° toward that side. Fallback: that ear at least 0.25 face heights lower than the other.],
  [Head turn, left or right], [Hold 10 s], [Face yaw at least 30° toward that side.],
  [Shoulder shrugs], [5 reps], [Shoulder midpoint rises at least 0.25 face heights, then returns under 0.1. One rep per up-then-down.],
  [Shoulder rolls], [5 reps], [The same up-then-down cycle, since rolls lift the shoulders.],
  [Hands behind head], [Hold 15 s], [Both wrists above the shoulders and within 0.6 face heights of ear height; elbows outside the shoulders.],
  [Cross-body reach, left or right], [Hold 15 s], [That wrist past the opposite shoulder's x, between ear and elbow height.],
  [Reach overhead], [Hold 10 s], [Both wrists at least 0.5 face heights above the nose.],
  [Side bend, left or right], [Hold 10 s], [Shoulder tilt at least 10° from the Baseline toward that side.],
  [Stand up], [Hold 10 s], [`Session`'s `standing` flag (shoulders rose more than 0.08 frame heights, cleared when seen back down), or `away`.],
  [Stand and reach], [Hold 10 s], [As Stand up, since the wrists usually leave the frame.],
)

#v(4pt)
Only moves the camera can check are in the library (DECISIONS 47). Chin tucks and far-look eye rests were dropped because the front camera cannot see them. The research file rates the chin tuck "not detectable from the front" and the 20-20-20 look "not detectable (timer only)". It rates shoulder rolls and cross-body reach only "plausible", so those two checks are the likeliest to need tuning.

=== Routines matched to the reason

Seated moves come first and the standing move comes last, because a laptop camera loses your head once you stand. The exception is a long sit, where the tiny ask is to stand.

#T((30mm, 1fr), ("Reason", "Moves, in order"),
  [Head drop], [Neck tilt left, neck tilt right, head turn left, head turn right, stand and reach],
  [Leaning in], [Hands behind head, cross-body left, cross-body right, shoulder rolls, stand and reach],
  [Sinking], [Reach overhead, shoulder shrugs, side bend left, side bend right, stand up],
  [Side lean], [Side bend left, side bend right, neck tilt left, neck tilt right, stand and reach],
  [Long sit, Endurance, manual], [Stand up, reach overhead, side bend left, side bend right, shoulder rolls],
)

A routine has at most five moves (DECISIONS 39). The first draft gave Head drop and Side lean six; the review cut each to five. Wording follows the Canadian Centre for Occupational Health and Safety (CCOHS) and NHS pages, and every instruction ends "Gently." The invite asks only for the first move.

=== The never-trap rule

The camera never holds you in the room.

- A hold's timer grows only while the pose matches. A match, then a loss, emits one event each, with no flapping: a loss needs 0.4 s unmatched.
- After 20 seconds with no match the move ends as timed out and the room moves on, and says so.
- Skip move is always there. So are End break and Esc.
- A pause, whether from the menu, a timed pause or Work hours, ends the break at once and counts it as skipped.
- Moves not reached are marked "not reached" in the summary.

=== Generated music

Music is generated on the Mac with `AVAudioEngine` and synth voices. There are no audio files, no licensing and no network (DECISIONS 38, 48). It plays at 120 BPM in D major on an I, vi, IV, V progression, one chord per bar. A warm pad always plays. Kick and sub-bass fade in as intensity rises from 0.35 to 0.7. A shaker and a plucked arpeggio fade in from 0.7 to 1. Intensity moves over one beat: low during holds, middle during watch and transitions, full for reps and the standing finish. A soft tick marks each rep, and a rising two-note chime marks each completed hold. Music starts on entering the room and fades out at the summary. The master level is about −18 dBFS, kept under the Chime, and the audio callback is real-time safe. It is silent if the Break music setting is off or the mute button (or M) is on. Cue tones follow Break music. There is no voice coach. Whether the levels are right has not yet been judged by ear.

=== What the research says, honestly

`break-psychology.md` (2 Nov 2026) says the literature is thin on what makes people do a stretch when software asks. The best trials measured symptoms or productivity, not compliance. The table says which design levers have evidence and which do not.

#T((30mm, 1fr, 40mm), ("Lever", "What the sources show", "In Unturtle"),
  [Prompting breaks at all], [A cluster trial of 268 computer workers with neck or upper-limb complaints (van den Heuvel et al., 2003): more of the break-prompt group reported recovery (55% against 34%). No significant difference in the change of symptom severity or frequency. Adding exercises gave no extra benefit.], [A plain break is as defensible as a routine. No health claim.],
  [Real-world stretching], [A NIOSH field study found workers stretched in 25% of conventional breaks and 39% of supplementary breaks (taken from an abstract extract; verify). A reminder trial (Monsey et al., 2003, n=26) was inconclusive.], [We do not assume prompts raise stretching.],
  [Reminder fatigue], [Ancker et al. 2017: acceptance fell 30% per extra reminder (clinicians).], [Fewer prompts after dismissal. One shared budget.],
  [Demonstration over text], [Small rehab trials favour video-guided over handbook exercise. Not desk workers.], [The Ghost guide is the best indirect support. UNVERIFIED for office breaks.],
  [Small first ask], [The foot-in-the-door effect is mixed and untested on break software (Burger 1999).], [A hypothesis for the pilot.],
  [Streaks, tiny habits, voice coaching], [No direct evidence found.], [Not built.],
  [Music], [Meta-analysis of 139 studies (Terry et al. 2020): small to moderate gains in mood and lower perceived exertion. Treadmill and cycling work favours medium to fast tempos. No study on 10 to 30 second stretches.], [120 BPM is a design choice and UNVERIFIED for stretching. A mute button and a setting.],
  [Autonomy], [Ng et al. 2012: autonomy support goes with better motivation, mostly in patients.], [Dismiss, Later, Skip and Esc always work.],
  [Passive over active prompts], [A 2023 pilot summary (n=46). Details UNVERIFIED.], [Not relied on.],
  [Stretching itself], [Cochrane (Aas et al. 2022): low-quality evidence of no difference in neck pain from workplace interventions.], [This is a break from sitting, not a treatment.],
)

#v(4pt)
*What the break screen may say.* "A short break from sitting." "Stretch gently. Stop if anything hurts." "Unturtle can see when you stand or turn." It must not say that it relieves pain, improves posture, boosts productivity, or checks that you did a move correctly.

// ═══ 9 ═══════════════════════════════════════════════════
== Habit and control features

These are Phase 3 features as built (DECISIONS 49 to 54 and the review sub-decisions). The research file `utility-features.md` ranked candidate features by impact and cost. Its main finding is that a timely nudge based on actual sitting time is the best-evidenced product pattern. Computer prompts to break up sitting cut measured sitting by about 12.5 minutes per workday (a meta-analysis of 18 studies and 1,164 office workers), and the effect is small and short-term.

=== The Sitting clock

#T((1fr, 1fr), ("Rule", "Value"),
  [Counts while], [You are seen in your seat: the detector is ok, drifting or unsure and you have not stood. Away or Someone else counts nothing. Nothing counts during a break, and the Day strip records break time instead.],
  [Presence], [`seated`, `offSeat` (away or stood) or `unknown` (someone else, paused, camera off, so no time is counted).],
  [Limit], [You set it, 20 to 90 min, default 50.],
  [Reset], [Off the seat for 2 min in a row, or a confirmed break. Time with the Mac locked, asleep or switched to another user counts as away. A pause does not, because you may still be sitting; it shows as an off segment.],
  [Midnight], [A new day restarts today's totals. A sit in progress carries on.],
  [During calls], [Continues, because you are still sitting.],
  [Stored], [Current sit, today's total and the longest sit.],
)

#v(4pt)
When the current sit reaches the limit, the invite is offered (section 7.5), at level 0 and only when nothing else is shown.

=== One shared break budget

Stand invites, slouch-path break invites and Endurance invites are one invite, whichever is due first (DECISIONS 52). At most one per 30 minutes, except the Ladder escalation after two dismissals. This is why the app cannot become three apps nagging separately.

=== Call holds

`CallMonitor` is a CoreAudio listener. On macOS 14.2 and later it reads, for each audio process, whether that process is running input (`kAudioProcessPropertyIsRunningInput`), and skips Unturtle's own process. So playback through a headset no longer counts as a call. Below 14.2 it falls back to `kAudioDevicePropertyDeviceIsRunningSomewhere` on each input device, which is device-wide and less precise. "On a call" turns on after 10 seconds of continuous input use, so brief dictation does not count, and off as soon as no input is in use. Prompts are held and measuring carries on silently. The call signal is combined with the "Hold prompts during calls" setting, so the Day strip shows calls only when they held prompts. The monitor does not run in Demo mode. The microphone is never opened, so there is no microphone prompt and no new entitlement. This reverses decision 6 (manual meeting toggle only), and the manual toggle stays. No live call has been tried with the built monitor.

=== Pause menu and work hours

- *Pause* for 30 minutes, 1 hour or until tomorrow, with Resume. The camera is off while paused. A pause hides any Nudge or invite, and a pause during a break ends it, counted as skipped.
- *Work hours* are off by default. When on, you pick days (Monday to Friday by default) and a start and end (9:00 to 18:00 by default). An end before the start spans midnight. Outside the hours the camera is off and the menu bar reads "off hours". If you launch outside the hours, the camera never starts, and monitoring begins when the hours do.
- The menu bar reads "paused" while paused, and "on a call" during a call.

=== Camera picker

Settings, Camera lists built-in, external and Continuity Camera devices through `AVCaptureDevice.DiscoverySession`, and watches them connect and disconnect. The choice is saved by device ID, falling back to the system default. An unplugged camera falls back to the system default. A camera change during calibration restarts it. During a break, it re-baselines afterwards. Settings, Camera also has a Re-baseline button. The existing camera entitlement covers all of them.

=== Setup hint

Shown once on the calibration Done step, and only when it applies. The Calibration window stays on that step with the hint and an OK button, and the hint is also announced. "Your screen may sit low" appears when your comfortable face pitch is 15° chin-down or more, or your nose sits in the bottom 40% of the frame. "You're sitting close to the screen" appears when your comfortable face height is 0.42 of the frame or more. If both apply, the first wins. The numbers are starting values. The research for specific heights is weak and conflicting, so there is no outcome claim and no continuous feature.

=== Today dashboard and menu bar

#T((30mm, 1fr), ("Part", "Content"),
  [Header], [Wordmark, a status pill, and a Pause menu.],
  [Hero], [Current sit in large tabular numerals, a progress bar toward the sit limit, and Take a break now.],
  [Grid], [Sitting today, longest sit, breaks, sat back up, nudges.],
  [Day strip], [A horizontal bar from the first segment to now, coloured sitting, away, break, call or off, with an hour axis. It has an accessible summary such as "Sitting 4 h 10 min, away 52 min, 3 breaks, 1 call". Segments have a 60-second resolution and neighbours of the same kind merge.],
  [Footer], [The privacy line ("On this Mac only, nothing uploaded") and "Not medical advice".],
  [Menu bar], [The turtle glyph and the current sit ("38m"). The head drops while drifting. Popover: status, current sit, the current prompt mirrored, Take a break now, Pause, Open Unturtle, Settings and Quit.],
)

=== Settings

A native `Settings` scene with tabs, opened with ⌘,.

#T((26mm, 1fr), ("Tab", "Contents"),
  [General], [Launch at login, Chime, Break music, sit limit slider (20 to 90 min), work hours.],
  [Camera], [Camera picker, Recalibrate, Re-baseline.],
  [Prompts], [Hold during calls, hold while someone is beside you, edge glow, your Lines with Undo and Reset loosening.],
  [Privacy], [Keep history, delete today's history, what is stored.],
  [About], [Team, "a work-habit aid, not a medical device".],
)

=== Look and feel

The look moves to system fonts (SF Pro, SF Mono only for timers), SF Symbols, translucent panel materials and standard controls (DECISIONS 40). The brand green stays as the accent, coral marks the Chime outline, and Bricolage Grotesque is used only for the "Unturtle" wordmark. It works in light, dark and high contrast.

=== Deliberately not built

#T((38mm, 1fr), ("Not built", "Why"),
  [Week trends and "when you slouch" charts], [DECISIONS 49 and 54: today only. Hour-of-day and 7-day views were ranked medium impact, and a trend invites a score.],
  [Goals and streaks], [No evidence in break software. They reward guilt and clash with "no posture score".],
  [Choice of two routines], [DECISIONS 46: no choice-of-two. The invite asks for one thing.],
  [Voice coach], [DECISIONS 38: not chosen. Announcements to VoiceOver stand in so the break works without sight.],
  [Shortcuts and App Intents], [DECISIONS 50: none. Not chosen.],
  [Sit-stand mode], [DECISIONS 49: no. It would need a second Baseline. The largest evidenced lever, but only for desk owners.],
  [End-of-day notification], [Rated over-engineering. It adds a permission prompt and a second surface; decision 2 chose no Notification Center.],
  [Screen-share detection], [No public signal exists. A Screen Recording permission would be invasive.],
  [History CSV export], [Would need a save-panel entitlement (ADR 0003).],
  [Windows or any non-Mac build], [Untested and out of scope.],
  [Notarisation], [No Developer ID on the build Mac. Gatekeeper warns on other Macs.],
)

// ═══ 10 ═══════════════════════════════════════════════════
== Privacy and security

=== What is promised, and how to check it

The promise is that camera frames never leave the Mac. It rests on the operating system and not on trust.

#T((1fr, 1fr), ("Claim", "How a reviewer checks it"),
  [The sandbox has exactly two entitlements: `app-sandbox` and `device.camera`.], [`codesign -d --entitlements - --xml build/Build/Products/Debug/Unturtle.app | plutil -p -`],
  [With no network entitlement, macOS blocks outgoing connections. No networking code exists.], [`grep -rEn "URLSession|import Network|NWConnection|CFNetwork|CFSocket" Unturtle Packages/UnturtleCore/Sources` prints nothing.],
  [The app shows its network state from its own signature.], [The privacy line reads "network: none (sandbox)", from `SecTaskCopyValueForEntitlement` at runtime. "Frames saved" is the constant 0.],
  [The Release build is signed with an Apple Development certificate and is not notarised.], [`codesign --verify --deep --strict`. On another Mac, right-click then Open the first time.],
)

#v(4pt)
At the Phase 2 gate, the Release entitlements were checked as `app-sandbox` and `device.camera` only, and the network `grep` printed nothing. The prototype's recorded run read 3,667 frames, saved 0 and made 0 network requests. That was the browser prototype, not this app.

=== The invariants after Phase 3

This is the list in `CLAUDE.md` as built. Each is a hard guardrail. The review confirmed that all of them hold.

+ Entitlements stay exactly `app-sandbox` and `device.camera`.
+ No network APIs anywhere in the tree.
+ `HistoryStore` remains the only writer of files, holding one `DayRecord` for today. Everything else uses `UserDefaults`. Demo mode never reads or writes your real day.
+ *The camera image appears only in the Break room, during a break you started, from a single overwritten slot. It is never written, recorded or kept.* Phase 2 allowed a preview in the main window. That preview and its slot are gone, so the mirror slot is the only path from a frame to the screen.
+ The background check's 160 × 120 grey thumbnail stays in memory only, is never shown, and is dropped on stop, Pause and quit (ADR 0006).
+ No face recognition and no identity data. You are tracked by Seat spot (ADR 0005).
+ The microphone is never opened. `CallMonitor` reads only whether some app is using an input device.
+ Levels 1 to 3 are non-activating panels. Only the Break room takes focus.
+ User-facing copy comes from `Copy.swift`, with no posture score and no health-outcome claim.

=== What is stored, and where

#T((46mm, 1fr), ("Data", "Where and for how long"),
  [Baseline numbers, Lines, Loosening], [`UserDefaults` (keys `baselineV2`, `loosening`). Demo mode never reads or writes them.],
  [Endurance holds (last 7)], [`UserDefaults` (`enduranceHolds`).],
  [Settings], [`UserDefaults`: chime, keep history, edge glow, hold when someone is near, consent. Phase 3 adds break music, sit limit, work hours, camera ID and hold during calls.],
  [Today's record], [`events.json` in `~/Library/Containers/com.unturtled.Unturtle/Data/Library/Application Support/Unturtle/`, written only while Keep history is on. It holds one `DayRecord`: today's event summaries (a 5-minute bucket, a level and what you did, never an exact time, an image or a pose), Day strip segments, counts and sitting totals. It is saved every 60 sim-seconds while live, at each break end and at midnight.],
  [Stale files], [At launch, a file from another day, or in an older format, is deleted, even with history off. With history off, nothing is restored.],
  [Delete my history], [Deletes the file and clears today in the session (counts, events, Day strip). The sit in progress carries on.],
  [Landmarks], [The last frame only, in memory. The privacy line says so.],
  [Camera frames], [Never stored. Pixel buffers stay on the capture queue. The Phase 3 mirror slot is overwritten each frame and emptied when the room closes.],
)

#v(4pt)
Demo mode uses a throwaway history file in the temporary directory with writes off and a day key of "demo", so it never touches your real day. A Phase 1 Baseline is ignored once, so calibration runs again.

=== Known privacy limits

- "Someone else" compares face and shoulder proportions to 25%. It is not an identity check.
- The `com.apple.screenIsLocked` notification used to stop the camera on lock is undocumented. Whether lock and unlock stop and resume the camera is not verified on a real Mac.

// ═══ 11 ═══════════════════════════════════════════════════
== Accessibility

The team lead is blind and uses VoiceOver, so accessibility is part of the product and not a pass at the end.

=== Announcements

Prompts are non-activating panels and do not move VoiceOver focus. So every prompt is also posted as an accessibility announcement through `NSAccessibility` with a priority.

#T((26mm, 1fr), ("Priority", "Used for"),
  [High], [Each prompt at its level (naming the posture), the camera-moved prompt, and calibration steps when VoiceOver is on.],
  [Medium], [Status changes (paused, resumed, meeting mode), toasts, a response's Policy log line (for example a Line loosened from 12% to 15%), history deleted, Someone near and Someone else, the break starting.],
  [Low], [The "Back to your baseline" note.],
)

#v(4pt)
Calibration steps are spoken by the system voice when VoiceOver is off (DECISIONS 23). 

*Phase 3.* There is no voice coach (decision 38). To keep the break usable without sight, Break events are announced: each move's name and instruction, each completed hold, a move moved on, Keep going and the summary. The app posts one announcement per batch of events, in order, for example "Hold complete. Move 2 of 5." followed by the next move. This stops a burst of events cutting each other off. The setup hint is also announced. The Day strip has an accessible text summary. The menu bar item's label reads "Unturtle, status, state".

=== Keyboard

- *⌃⇧U* acts on the current prompt: Dismiss at levels 1 and 2, and Start break on the Break invite. With no prompt it opens the main window. It is a Carbon hot key and needs no permission.
- The "Current prompt" section in the menu bar popover and main window repeats every panel button, so nothing depends on the floating panels.
- ⌘, opens Settings. In the Break room, Space skips a move, Return takes the main button, Esc leaves and M mutes. These keys reach the room before any control. The room's buttons take no keyboard focus but stay labelled for VoiceOver, and the popover mirrors Keep going.
- Level 1 to 3 panels never take focus, so they never interrupt typing. A focus check script (`scripts/focus-check.sh`) confirmed TextEdit stayed frontmost at levels 1 to 3, including with Why open.

=== Why ⌃⇧U and not ⌃⌥U

The hotkey started as ⌃⌥U. The team lead asked for a change at 15:41 on 2 Nov, because Control-Option is the VoiceOver modifier and would collide with it. The rule is now a standing one: no shortcut uses ⌃⌥.

=== Visual

- *Contrast.* Every text pair is at least 4.5:1 in light and dark. The drift chip tint was lowered to 0.06 to reach 4.5:1 on paper. The Break room text is white on a dimmed mirror, with a light scrim behind the header, designed for 4.5:1 or better. That has not been measured on screen.
- *Reduce Motion.* Button press animations and the break panel respect it. In Phase 3 the Ghost shows each move's target pose without animating, the Break room appears at once, the hold-complete spring is skipped, and the music still plays.
- Custom-styled buttons restate their visible title as an accessibility title (30 buttons), because System Events showed them as role only.

=== What has not been checked

Accessibility was audited by a review agent (15 findings, 7 fixed at once, 4 listed, 2 not issues). A VoiceOver pass by a person is still needed: the menu bar item label, Full Keyboard Access focus rings on custom buttons, and whether VoiceOver speaks the restated titles. `scripts/first-run-wizard.sh` walks a person through it. No claim is made that the Break room, in particular its reading order, has been tested with VoiceOver.

// ═══ 12 ═══════════════════════════════════════════════════
== Testing and verification

=== The Core test suite

The Core is built test-first (red, then green) with Swift Testing. `swift test` runs 211 tests in two to four minutes, because the replay suite runs every synthetic scene. Phase 2 had 107. Phase 3 added the move, break, sitting, day, pause, work-hours and setup-hint tests, and the review fixes added more.

#T((64mm, 14mm, 1fr), ("File", "Tests", "Covers"),
  [`SessionTests`], [29], [`tick` and `perform` end to end.],
  [`InterventionPolicyTests`], [26], [Every Ladder rule and response, the budget, call holds and Later.],
  [`GuidedBreakTests`], [15], [Watch, holds, debounce, 20 s moved on, reps, Keep going, summary, skip.],
  [`MoveCheckTests`], [13], [One signal per move, low-confidence joints, and no frame.],
  [`PostureDetectorTests`], [13], [Windows, Freeze, Loosening, Good moments.],
  [`PostureMeterTests`], [11], [The four formulas.],
  [`HistoryStoreTests`], [10], [The only file writer, `DayRecord`, other-day and old-format files.],
  [`RegressionTests`], [10], [One per Phase 2 review finding.],
  [`BaselineCalibratorTests`], [9], [Steps, Wobble floor, Line placement.],
  [`SessionPauseAndDayTests`], [9], [Pause, lock and sleep as away, new day, clear today.],
  [`GhostTests`], [8], [Neutral pose, easing, hold and rep clips, and every Ghost target passing its own check.],
  [`SessionBreakTests`], [8], [The break flow inside `Session`.],
  [`SittingClockTests`], [8], [Seated, off seat, reset after 2 min, break resets.],
  [`DemoDirectorTests`], [7], [Demo timing.],
  [`SubjectTrackerTests`], [7], [Seat spot, Someone else, Someone near.],
  [`ReplayTests`], [6], [Replay scenes as tests.],
  [`DayLogTests`], [5], [Coalescing, gaps up to a minute, round trip.],
  [`SetupHintTests`], [5], [Low screen by pitch or by nose position, close sitting, and which wins.],
  [`SmoothingTests`], [5], [Median and One Euro.],
  [`RoutineTests`], [4], [Moves per reason, short routines, wording.],
  [`WorkHoursTests`], [3], [Disabled, daytime span, overnight span.],
  [*Total*], [*211*], [Counted with `grep -c "@Test"` over the files.],
)

#v(4pt)
The Phase 1 browser-parity tests and their fixtures were retired in Phase 2 (DECISIONS 13), and `BreakTrackerTests` went with `BreakTracker` in Phase 3. The prototype is no longer the spec.

*Phase 3 review.* A review of the Phase 3 diff (code review, spec, privacy and concurrency) found 15 bugs and 5 spec gaps. One was high: the setup hint was never visible. All were fixed, and the privacy invariants held. The Core fixes came with 9 new tests in `SessionPauseAndDayTests`. Five older tests changed on purpose, because the behaviour changed: a new day keeps the sit, Later replaces the budget, and the first `watch(0)` comes from the first tick.

The Phase 2 review found ten issues, all fixed with a regression test. Examples: a Good moment with face-only samples unwrapped a missing shoulder height (high); after a dismissal an old drift's lead posture could prompt while under its Line; clearing a drift needed only some posture calm, so shoulders leaving the frame read as sitting up; the camera-moved check went dead after any camera stop.

=== The replay tool

`unturtle-replay` runs scripted scenes through the real `Session`. A synthetic person produces the frames at 10 Hz with ticks at 30 Hz and no one answering prompts. It reports, per scene, slouches caught, seconds to the first prompt, and any prompt shown while sitting fine. With `--clip` it then plays the stock clip's seated and leaning sections through Vision and the Core. Run it after changing any threshold.

#T((1fr, 17mm, 17mm, 14mm), ("Scene (Release run, 2 Nov 2026)", "Caught", "Detect", "False"),
  [Upright 30 min: glances, drinks, stretches], [none due], [n/a], [0],
  [Head drop, 25%], [1 of 1], [4.0 s], [0],
  [Leaning in, 30% closer], [1 of 1], [3.8 s], [0],
  [Sinking, 0.9 face heights], [1 of 1], [3.8 s], [0],
  [Side lean, 14°], [1 of 1], [14.3 s], [0],
  [Far past the line (Head drop 45%)], [1 of 1], [3.7 s], [0],
  [Mild drift under every Line, 5 min], [none due], [n/a], [0],
  [Slouch, sit up, slouch again], [2 of 2], [4.1 s], [0],
  [Colleague beside you for a minute], [1 of 1], [5.1 s], [0],
  [Camera moved], [asked], [3 checks], [0],
  [Someone else in the seat], [paused], [3 s look], [0],
)

#v(4pt)
On the stock clip, the lean was caught after 10.5 s and named Side lean, because the head rolls 17° there, more than it drops, with 0 false prompts while seated. The calibration slouch in these scenes was a 25% head drop with a 15% lean, so its Lines sit halfway and a full slouch counts as twice past. Vision cost was 11.8 ms at 1366 × 720 and 12.0 ms at 640 × 480. These are synthetic scenes and one stock clip. Recorded real-user sessions do not back the thresholds yet (DECISIONS 20). Calibration is what fits them to a person.

=== Demo mode and the autopilot gate

*Demo mode* replaces the camera with a labelled stock clip (Pexels 7279471) and a faster clock, so the whole Ladder plays out in minutes. The window says so on screen. Launch with:

`Unturtle.app/Contents/MacOS/Unturtle -demo 1 -speed 30 -calSpeed 4`

*Autopilot* (`-autopilot 1`) drives the whole story through `Session` actions, prints `MARK` lines, `INFERENCE_MS_AVG` and `AUTOPILOT pass`, and exits 0 on pass or 1 on fail. It fails on any wait over 60 seconds. The Phase 3 script has 18 ordered marks: consent, calibrated, level1, level2, dismissed, level1-again, dismissed-again, level3, why, break, first-move, keep-going, summary, confirmed, meeting-on, meeting-off, today, end. (Phase 2's script had `away` and `back` in place of `first-move`, `keep-going` and `summary`.) At commit `10a15fa`, the first Phase 3 integration, it passed with exit 0 and `INFERENCE_MS_AVG` 14.89. *After all the polish and review fixes it was rerun at `-speed 6` and printed `AUTOPILOT pass` with `INFERENCE_MS_AVG` 14.79.* The Phase 2 Release run measured 18.47. 

Run the autopilot hands-off. The Break room takes key focus by design, so a stray Space or Return acts in it. One Phase 2 run failed for that reason, with a person back at the Mac. In Demo mode without `-autopilot` the room runs in real time.

*Break room visual check.* The first screenshots showed that the body was one merged outline, so an arm held across the chest vanished into the torso. Each arm is now its own outline drawn over the body (commit `4107005`).

=== Other scripts

`scripts/build.sh` builds from a mirror in `$TMPDIR`, because `xcodebuild` blocked in `NSFileCoordinator` inside iCloud-managed `~/Documents`. `window-shots.sh` captures each window by id, and the Break room can be captured by running the gate at `-speed 6` and capturing the window named "Break room". `focus-check.sh` checks that prompts do not steal focus. `first-run-wizard.sh` leads a person through the checks only a human can do.

=== What still needs a person

- *Move checks on a real body.* The roll and yaw signs for "your left" are assumptions, and every threshold is a starting value.
- *The Break room with a real person.* In a Demo mode run with the stock clip the Ghost read as a figure anchored on the seated actor, the bottom bar stayed clear of the torso, the rim turned green on a match, the 3-2-1 ring and the summary card looked as designed ("1 of 5 moves, on your feet 10 s"), and one flaw was found and fixed (see below). The Keep going card and the hold-complete moment were not captured. Mirror segmentation cost on a real camera is unmeasured.
- *A real call.* Per-process detection has not been tried against a live call.
- *A camera switch,* including Continuity Camera and unplugging a camera.
- *VoiceOver in the Break room,* including its reading order, plus the menu bar label and Full Keyboard Access focus rings.
- *Music levels,* by ear.
- A real-webcam smoke test: frame-rate switching, the background check on a real desk, the launch check.
- Sleep and lock stopping and resuming the camera.
- The one-week pilot.

=== Known limits

- Thresholds are starting points from synthetic scenes and one stock clip.
- Prompt panels appear and disappear instantly. The planned 200 ms fade and 8 pt slide were removed after window animations, interrupted by re-fits, left panels half-transparent.
- If the camera disappears mid-session there is no "camera unavailable" message. Calibration keeps restarting with "Couldn't see you clearly".
- The app starts monitoring when its first window appears. If none opens, it waits until a window or the popover opens.
- Turning meeting mode off sets no cooldown.
- In Demo mode the stock clip never stretches, so seated moves time out after 20 s.
- Every figure comes from one MacBook Air M4. Windows is untested.

// ═══ 13 ═══════════════════════════════════════════════════
== Decision record

Decisions were made in three multiple-choice rounds on 2 Nov 2026: Phase 1 (decisions 1 to 12), Phase 2 (13 to 33) and Phase 3 (34 to 54). A later phase overrides an earlier one where they disagree. "Superseded" notes say by which decision.

#T((9mm, 24mm, 1fr), ("No.", "Topic", "Choice"),
  [1], [App shape], [Dock app with a main window plus a menu bar item. (Main window content changes in Phase 3.)],
  [2], [Prompts], [Unturtle's own floating corner panels, plus a VoiceOver announcement. No Notification Center.],
  [3], [Minimum macOS], [macOS 14 Sonoma.],
  [4], [Internals], [Inside Unturtle in the main window. Superseded by 41 and 45.],
  [5], [Baseline], [Save the baseline numbers in `UserDefaults`; offer Recalibrate.],
  [6], [Meetings], [Manual toggle only. Reversed by 50 (the toggle stays).],
  [7], [Look], [Brand palette, light and dark.],
  [8], [Edge glow], [Settings toggle, off by default.],
  [9], [Prototype bugs], [Fix F1 (level-3 timeout after drift clears) and F2 (frozen ladder timers while unsure), with tests.],
  [10], [Signing], [Apple Development certificate; not notarised.],
  [11], [Login], [Launch at login toggle, off by default.],
  [12], [Extras], [App icon and a global hotkey (⌃⇧U).],
  [13], [Phase 2 scope], [Rebuild the detector; the Ladder may change. Browser parity retired.],
  [14], [Postures], [Head drop, Leaning in, Sinking and Side lean can each start the Ladder. Chin down only strengthens.],
  [15], [Scoring], [Per posture, against your own Wobble.],
  [16], [People], [Track by Seat spot. Pause if someone else sits. Hold prompts if someone is near.],
  [17], [Smoothing], [Median of 5, One Euro, sliding-window decision.],
  [18], [Skipped frames], [Freeze on hand, turn, stretch. Per-posture confidence. Sticky ear.],
  [19], [Baseline life], [Learn from Good moments, camera-moved check, launch check.],
  [20], [Measuring], [Replay tool only. No recorder, no recorded sessions.],
  [21], [Compute], [10 Hz analysis; camera 15 or 30 fps.],
  [22], [Guardrails], [Every privacy rule stays. Bundled on-device models are allowed later; none is used.],
  [23], [Calibration], [20 s comfortable plus 10 s of your usual slouch, spoken.],
  [24], [Camera moved], [In-memory 160 × 120 grey background check; 4% on 3 checks.],
  [25], [Ladder changes], [Name the posture; sooner when far off; much faster nudges.],
  [26], [Breaks], [Learn your Endurance.],
  [27], [Sit-up], [Show "Back to your baseline" for 2 s.],
  [28], [Not slouching], [Loosen that posture only, by a quarter per tap, up to double.],
  [29], [Nudge speed], [20 s past the Line, 5 s when twice past.],
  [30], [Clear speed], [3 s under half the Line.],
  [31], [Escalation], [Chime after 30 s; break suggestion 1 min later.],
  [32], [Inside view], [Show the furthest posture only. Superseded by 41 and 45.],
  [33], [Dismiss], [A second dismissal turns the next prompt into a break suggestion.],
  [34], [Sequencing], [One combined pass for break, redesign and utility features.],
  [35], [Break space], [Full-screen Break room on the display you work on. Esc leaves at any time.],
  [36], [Guide], [Live camera mirror with an overlay. This changes a privacy guardrail.],
  [37], [Verify], [Check where possible, never trap. 20 s with no match moves on.],
  [38], [Break sound], [Music bed and cue tones, generated on device. No voice coach.],
  [39], [Routine], [Matched to your slouch; at most 5 moves; one standing move.],
  [40], [Look], [Native Mac with the brand accent.],
  [41], [Main window], [A Today dashboard; no diagnostics or logs.],
  [42], [Mirror], [Selfie-flipped; person segmentation softens the room; only during a break.],
  [43], [Demo], [Ghost guide on you; joints turn green as yours reach it.],
  [44], [Finish], [Summary, then one tap. You confirm.],
  [45], [Internals], [Remove the camera view entirely, except the Break room mirror.],
  [46], [Levers], [Tiny first ask and live progress feedback. No choice-of-two, goals or streaks.],
  [47], [Unseen moves], [Drop them. Only camera-checkable moves.],
  [48], [Music], [Upbeat, about 120 BPM, follows the move.],
  [49], [Habit tools], [Sitting clock with stand invites; setup hint. No trends, no sit-stand mode.],
  [50], [Control], [Auto-hold during calls; pause menu and work hours; camera picker. No Shortcuts.],
  [51], [Long sit], [You set it in Settings, 20 to 90 min, default 50.],
  [52], [Budget], [One shared break, one budget. At most one invite per 30 min.],
  [53], [Menu bar], [Turtle glyph and the current sit time.],
  [54], [Dashboard], [Sitting first. Today only.],
)

=== Phase 3 sub-decisions from the review

Defaulted after the Phase 3 review (`DECISIONS.md`, final section). They refine 34 to 54.

#T((30mm, 1fr), ("Topic", "Decision"),
  [Pause], [Pausing (menu, timed pause or Work hours) hides any Nudge or invite. A pause during a break ends it, counted as skipped.],
  [Later], ["Later (20 min)" means 20 minutes. The snooze replaces the 30-minute invite budget.],
  [Lock and sleep], [Time locked, asleep or on another user counts as away. Two minutes of it end the current sit and the Day strip shows it as away. A pause does not.],
  [Midnight], [A new day restarts today's totals. A sit in progress carries on.],
  [Delete my history], [Deletes the file and clears today in the session. The sit in progress carries on.],
  [Stale history], [At launch, a file from another day or in an older format is deleted, even with history off. With history off, nothing is restored.],
  [Calls], [On macOS 14.2 and later, a call is any other process running audio input. Below that, device-level detection.],
  [Setup hint], [The Calibration window stays on its Done step with the hint and an OK button. The hint is also announced.],
  [Work hours at launch], [Outside the hours the camera never starts. Monitoring begins when the hours do.],
  [Camera], [An unplugged camera falls back to the system default. A change during calibration restarts it. During a break, it re-baselines after. Settings, Camera has Re-baseline.],
  [Break room keys], [Space, Return and Esc reach the room before any control. M mutes. Room buttons take no keyboard focus but stay labelled for VoiceOver.],
  [Announcements], [One announcement per batch of break events, in order.],
)

=== Architecture decision records

#T((22mm, 1fr), ("ADR", "Decision"),
  [0001], [Apple Vision for body pose, not MediaPipe. No model download, no third-party code, about 7 ms per frame on an M4 in the first spike.],
  [0002], [A transparent, rule-based policy, not a learned one. No training data before the pilot, and every prompt must say why.],
  [0003], [App Sandbox with no network entitlement: privacy the OS enforces. New features that need an entitlement must argue for it.],
  [0004], [Four postures, each against your own Wobble, not one drift number.],
  [0005], [Track the user by Seat spot, not by face. Face recognition and feature prints rejected as biometric data.],
  [0006], [A 160 × 120 grey thumbnail stays in memory to notice a moved camera.],
)

=== Deviations and corrections recorded in the build log

- The slouch-derived Line rule moved from 2.0 to 1.25 times the floor.
- Compute was predicted at about 8% of a core and measured at 12 to 18%. The saving did not appear. Running the face request every other frame is the next lever.
- Slouching as far as your calibration slouch nudges after 5 s, not 20, by design.
- The stock clip's lean is named Side lean, not Leaning in. Left as measured.
- Panels no longer animate. See known limits.
- Phase 3 as built differs from `phase3-design.md` in: the room covers `screen.frame` and not only the visible frame; `breakSpeed` and `MoveFit.released` were added; `EventSummary` gained optional `matched` and `total` fields and not a new action case; `persistDay` fires every 60 sim-seconds, at each break end and at midnight; the old preview slot is gone.
- The first Phase 3 screenshots showed a crude wireframe Ghost, and an empty room in Demo mode because the clip played her leaving. A polish pass produced the filled figure, and the demo director now loops the seated section.
- A panel crashed when overridden `setFrame` re-entered Auto Layout. The fix sizes the panel from `fittingSize`, deferred.

// ═══ 14 ═══════════════════════════════════════════════════
== Evidence and sources

Sources used for claims in this document. `SOURCES.md` (checked 14 Oct 2026) is the authority for the problem statement. Research marked UNVERIFIED in `break-psychology.md` is not repeated as fact here.

#T((8mm, 1fr), ("#", "Source"),
  [1], [Saleem M et al. A cross sectional study on work related musculoskeletal disorders among software professionals. IJCMPH 2015;2(4):367-372. doi 10.18203/2394-6040.ijcmph20150941],
  [2], [WHO fact sheet, Low back pain, 19 June 2023. who.int/news-room/fact-sheets/detail/low-back-pain],
  [3], [Ancker JS et al. BMC Med Inform Decis Mak 2017;17:36. doi 10.1186/s12911-017-0430-8],
  [4], [NASSCOM Strategic Review 2026, Executive Summary (Feb 2026).],
  [5], [PIB, Ministry of Education, 8 Jul 2026 (AISHE 2023-24). pib.gov.in, PRID 2282525.],
  [6], [Competitor official pages: setapp.com/apps/slouchsniper; github.com/tldev/dorso; App Store ids 6768987893, 627505674, 1590316152; Upright GO 2; Stretchly, Workrave, BreakTimer.],
  [7], [van den Heuvel SG et al. Scand J Work Environ Health 2003;29(2):106-116. PMID 12718496.],
  [8], [Monsey M et al. Work 2003;21(2):107-111. NIOSH supplementary-breaks field study, stacks.cdc.gov/view/cdc/186286 (abstract extract only).],
  [9], [Aas RW et al. Cochrane CD008160 (workplace interventions for neck pain).],
  [10], [Burger JM. Pers Soc Psychol Rev 1999 (foot-in-the-door). Ng JYY et al. Perspect Psychol Sci 2012;7(4):325-340. doi 10.1177/1745691612447309.],
  [11], [Terry PC, Karageorghis CI et al. Psychol Bull 2020;146(2):91-117. Karageorghis et al. 2006 and 2011 on tempo preference.],
  [12], [CCOHS, Office ergonomics: stretching at the workstation. NHS, Sitting exercises. AAO, What is eye strain.],
  [13], [Computer prompts to reduce sitting: systematic review and meta-analysis, PMC12164069. Cochrane CD010912 (Shrestha et al. 2018), for the sit-stand desk lever noted in section 9.],
  [14], [Casiez G, Roussel N, Vogel D. 1 Euro filter. CHI 2012.],
  [15], [Apple Vision documentation and WWDC20 session 10653. `macos-apis.md` for the checks against the macOS 27.2 SDK.],
  [16], [Stock clip: Pexels 7279471, labelled on screen in Demo mode.],
)

#v(4pt)
*Honesty notes carried over from the README.* The demo runs the real app and the real pose model, but the webcam feed is a stock clip. Pose detection here is Apple Vision. The browser prototype used MediaPipe. The two are different models. The 69% figure counts any work-related musculoskeletal disorder. It is an association, not proof that posture causes pain. Every performance figure comes from one MacBook Air M4.

// ═══ 15 ═══════════════════════════════════════════════════
== Glossary

Terms in capitals elsewhere in this document are defined here. The first group is from `GLOSSARY.md`. The second group is new in Phase 3.

=== Measuring

#T((34mm, 1fr), ("Term", "Meaning"),
  [Baseline], [Your own comfortable seated posture: where you sit (the Seat spot), how big you look, and a reference value for each posture, plus each posture's Line. Never an "ideal" posture.],
  [Calibration], [Two spoken steps: 20 seconds sitting as you do when comfortable, then 10 seconds of your usual slouch.],
  [Re-baseline], [A 10-second comfortable-only Calibration after the camera or seat moved. Lines and Loosening carry over.],
  [Steady sample], [A moment in Calibration when you are tracked, nothing is Frozen and the shoulders are seen clearly enough to count.],
  [Posture], [One way of slouching Unturtle measures: Head drop, Leaning in, Sinking or Side lean. Each has its own Line.],
  [Head drop], [The head sitting lower over the shoulders than in the Baseline, as a fraction. Chin down strengthens it but never triggers alone.],
  [Leaning in], [Being closer to the screen than in the Baseline, read mostly from face size.],
  [Sinking], [The shoulders sitting lower in the chair while the distance stays the same, in face heights.],
  [Side lean], [Shoulders and head tilted to one side compared with the Baseline, in degrees.],
  [Wobble], [How much a posture naturally moves while you sit comfortably, measured in Calibration. A Line is never tighter than 3 times the Wobble.],
  [Line], [How far past the Baseline a posture must go to count. Set from your slouch where it moved that posture clearly, otherwise a default.],
  [All-clear line], [Half of every Line. You are back once every posture is under it for 3 seconds.],
  [Trigger window], [The 20 seconds (5 when a posture is twice past its Line) in which a posture must be past its Line at least 70% of the time.],
  [Drifting], [Some posture has filled its Trigger window and you have not yet been back under the All-clear line for 3 seconds.],
  [Freeze], [A moment Unturtle does not measure: a hand near the face, a head turned more than 30°, or arms raised.],
  [Seat spot], [Where you sat during Calibration. Unturtle follows whoever it is tracking and picks someone up again only near it.],
  [Someone else], [A person in the Seat spot whose proportions do not match the Baseline. Measuring pauses.],
  [Someone near], [Another person beside or behind you for 15 seconds or more, at least half your size. Prompts are held.],
  [Camera moved], [The background shifted on three checks in a row, or the first seconds after launch do not match the saved Baseline. A Re-baseline is offered.],
  [Good moment], [A moment known to be comfortable: just after sitting back up from a Nudge, or after a confirmed Break. The Baseline learns 10% from it.],
  [Loosening], [What "Not slouching" does: that posture's Line grows by a quarter of its calibrated size, up to double.],
)

=== Responding

#T((34mm, 1fr), ("Term", "Meaning"),
  [Ladder], [The fixed sequence of responses to Drifting, from quietest to strongest, that never goes beyond a break suggestion.],
  [Level], [A rung on the Ladder: 0 Observe, 1 Nudge, 2 Chime, 3 Break suggestion, 4 Break.],
  [Nudge], [The small corner panel naming the posture and the fix (Level 1, and Level 2 with its Chime).],
  [Chime], [The single soft two-tone sound at Level 2. Played once, never repeated.],
  [Break suggestion], [The Level 3 card offering a break, with its Reason one click away. In Phase 3 it is the Break invite.],
  [Break], [The time you chose to move (Level 4). It counts only once you confirm it.],
  [Movement signal], [A coarse camera cue during a Break (stood up, away from the desk, back in your seat) that supports your answer and never replaces it.],
  [Meeting mode], [A user-chosen hold in which every prompt is hidden and the Ladder does not move.],
  [Snooze], [The 20 quiet minutes after "Remind me in 20 min".],
  [Cooldown], [A quiet period after a response or a timeout during which the Ladder will not start again.],
  [Quiet posture], [A posture you dismissed a Nudge for. It cannot start a prompt for 5 minutes. Two dismissals within an hour turn the next prompt into a break suggestion.],
  [Back to your baseline], [The two-second note a Nudge turns into when you sit back up. Counted in Today as a self-correction.],
  [Endurance], [How long your posture usually holds after a Break (or after starting), learned from your last 7 holds. After 3, a suggestion comes 3 minutes before it.],
  [False alert], [A Nudge you marked "Not slouching". It Loosens that posture's Line.],
)

=== Explaining, remembering and demonstrating

#T((34mm, 1fr), ("Term", "Meaning"),
  [Policy log], [The plain-language record of every Ladder decision, each with its time.],
  [Reason], [The one-sentence explanation under "Why am I seeing this?".],
  [Event summary], [What history keeps about one prompt: its 5-minute bucket, its Level and what you did. Never an exact time, an image or a pose.],
  [Sim clock], [Unturtle's own clock, which runs faster than real time in Demo mode. Every rule's timing reads it.],
  [Demo mode], [Running with a labelled stock clip instead of the camera, at compressed timing.],
  [Autopilot], [A scripted Demo mode run that performs your responses itself and checks every step arrives in order.],
)

=== New in Phase 3

#T((34mm, 1fr), ("Term", "Meaning"),
  [Break invite], [The Level 3 card in Phase 3. It asks for one 20-second move. Titles depend on why it came: a posture, Endurance, or a long sit.],
  [Break room], [The full-screen window a break happens in, on the display you are working on. Your mirrored camera image with the room softened, the Ghost guide, your skeleton, a HUD and music. The only place the camera image is ever shown.],
  [Ghost guide], [A filled, translucent figure anchored to your shoulders and scaled to you that performs each move. Its rim turns green when you match. Your joints glow green as they reach its pose.],
  [Move], [One camera-checkable stretch, held for seconds or done for reps. There are 14 in the library.],
  [Move check], [The test of whether your pose matches a move, relative to your Baseline. It counts a hold only while you match.],
  [Routine], [The moves chosen for one reason, with seated moves first and the standing move last.],
  [Keep going], [The question after the first move: Continue the routine, or That's enough and go to the summary.],
  [Moved on], [A move with no match for 20 seconds ends by itself and the room says so. The camera never traps you.],
  [Summary], [The end of a break: moves matched and time on your feet. Done counts the break. Close counts it as skipped.],
  [Sitting clock], [Your current sit, today's sitting and the longest sit, counted while the camera sees you in your seat. Off-seat for 2 minutes resets it.],
  [Day strip], [A bar of today coloured by sitting, away, break, call and off.],
  [Call hold], [Prompts held while any app uses a microphone for 10 seconds or more, with a further minute before an invite.],
  [Work hours], [Optional days and times. Outside them the camera is off and the menu bar reads "off hours".],
  [Setup hint], [A one-time note on the last calibration screen if your comfortable pose looks well down at the camera or very close.],
)

#v(10pt)
#line(length: 100%, stroke: 0.6pt + rule)
#text(size: 8.5pt, fill: muted)[*Team Unturtled:* Pranav Bhaven Savla (Team Lead), Nivedita Pallai and Akepati Gunavathi. Unturtle is a work-habit aid, not a medical device.]
