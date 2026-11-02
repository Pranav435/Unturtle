// Unturtle for macOS: architecture brief, Phase 2 design.
// Build (from 5_Mac_App/docs): typst compile --pdf-standard ua-1 --ignore-system-fonts --font-path ../../2_Pitch_Deck/fonts architecture.typ ../../architecture.pdf

#let paper = rgb("#F4EFE5")
#let paper2 = rgb("#EAE3D4")
#let ink = rgb("#1B241F")
#let muted = rgb("#6B6E64")
#let rule = rgb("#D8CFBE")
#let green = rgb("#1F5C43")
#let coral-ink = rgb("#B8411F")

#set document(
  title: "Unturtle for macOS: architecture and principles",
  author: ("Team Unturtled", "Pranav Bhaven Savla", "Nivedita Pallai", "Akepati Gunavathi"),
  description: "An explanation of how the native Unturtle Mac app works and the principles behind it.",
  keywords: ("Unturtle", "macOS", "Apple Vision", "posture", "privacy", "accessibility", "INDUX 5.0"),
)
#set page(paper: "a4", margin: (x: 13mm, top: 11mm, bottom: 10mm), fill: paper)
#set text(font: "Bricolage Grotesque", size: 9pt, fill: ink, lang: "en", region: "GB")
#set par(leading: 0.48em, spacing: 0.62em)
#set list(indent: 0pt, body-indent: 5pt, spacing: 0.62em, marker: text(fill: green)[•])

#show heading.where(level: 1): set text(size: 25pt, weight: 800, fill: ink)
#show heading.where(level: 1): set block(above: 0pt, below: 0pt)
#show heading.where(level: 2): set text(size: 11pt, weight: 800, fill: green)
#show heading.where(level: 2): set block(above: 0.95em, below: 0.5em)
#show strong: set text(weight: 700)

// ── Header ───────────────────────────────────────────────
#grid(
  columns: (auto, 1fr),
  column-gutter: 9pt,
  align: horizon,
  pdf.artifact(image("architecture-turtle.svg", height: 34pt)),
  [
    = Unturtle for macOS
    #v(6pt)
    #text(size: 11.5pt, weight: 700, fill: green)[Architecture and principles]
  ],
)

#v(5pt)
#text(size: 10.5pt)[Unturtle is a menu bar app that uses the Mac's own camera to notice four ways of slouching: Head drop, Leaning in, Sinking and Side lean. Each is measured against your own comfortable Baseline, not an ideal. It nudges gently, changes approach when you push back, and ends in a movement break that you confirm. It never locks the screen, and camera frames never leave the Mac.]

#text(size: 8.5pt, fill: muted)[Phase 2 design · 2 Nov 2026 · Team Unturtled · INDUX 5.0 finale · Theme 10, Environment, Health & Safety]

// ── Pipeline ─────────────────────────────────────────────
== From camera frame to nudge

#let step(n, name, body, fill: white, fg: ink, height: auto) = block(
  width: 100%, height: height, fill: fill, radius: 7pt, inset: (x: 5pt, y: 6pt),
  stroke: if fill == white { 0.6pt + rule } else { none },
)[
  #set text(size: 8.3pt, fill: fg)
  #set par(leading: 0.42em)
  #text(weight: 800, size: 9.2pt)[#n. #name] \
  #body
]
#let arrow = pdf.artifact(align(center + horizon, text(size: 13pt, weight: 700, fill: green)[›]))
#let band(body, fill: paper2, fg: ink) = block(
  width: 100%, fill: fill, radius: 4pt, inset: (x: 6pt, y: 3.5pt),
  text(size: 8pt, weight: 700, fill: fg, body),
)
#let steps = (
  ("1", "Camera", [Built-in camera: 15 fps while hidden, 30 fps with the preview.]),
  ("2", "Vision", [Body pose and face rectangles, 10 times a second, 12 to 18 ms each.]),
  ("3", "Seam", [A PoseFrame: every person's joints, and faces with roll, yaw and pitch. The frame is dropped.]),
  ("4", "Track, smooth", [Follows you; after a gap, only at your seat spot. Median of 5, One Euro. Freeze on hand, turn, stretch.]),
  ("5", "Postures", [Four readings, each against its own Line.]),
  ("6", "Trigger window", [Past a Line for 70% of 20 s, or of 5 s when twice past.]),
  ("7", "Ladder", [Plain rules pick the next prompt and write down why.]),
)

#layout(size => {
  let gap = 8pt
  let w = (size.width - 6 * gap) / 7
  let h = calc.max(..steps.map(s => measure(step(..s), width: w).height))
  let cells = ()
  for (i, s) in steps.enumerate() {
    if i > 0 { cells.push(arrow) }
    cells.push(if i == 2 { step(..s, height: h, fill: green, fg: white) } else { step(..s, height: h) })
  }
  grid(
    columns: (1fr, gap) * 6 + (1fr,),
    row-gutter: 4pt,
    ..cells,
    grid.cell(colspan: 3, band[Steps 1 and 2: the app target]),
    [],
    band(fill: green, fg: white)[Step 3: the seam],
    [],
    grid.cell(colspan: 7, band[Steps 4 to 7: UnturtleCore, pure Swift, fully tested]),
  )
})

#v(1pt)
The app target holds the camera, Vision and the interface. Pixel buffers stay on its capture queue and are used only for Vision; only the PoseFrame crosses the seam. UnturtleCore never sees a pixel and has no camera or interface code, so every rule can be tested without a camera. Head measures are divided by face height, which barely changes when your body turns, so sitting closer or further away doesn't move the numbers.

// ── Postures ─────────────────────────────────────────────
== Four postures, four Lines

A Line is how far past your Baseline a posture must go to count. The one furthest past its Line starts the Ladder and names the nudge.

#v(2pt)
#block(radius: 7pt, clip: true, stroke: 0.6pt + rule, width: 100%)[
  #set text(size: 8.3pt)
  #set par(leading: 0.42em)
  #table(
    columns: (21mm, 1fr, 31mm, 40mm),
    stroke: none,
    inset: (x: 5pt, y: 4pt),
    fill: (_, y) => if y == 0 { green } else if calc.odd(y) { white } else { paper },
    table.header(
      text(fill: white, weight: 700)[Posture],
      text(fill: white, weight: 700)[Read from],
      text(fill: white, weight: 700)[Default Line],
      text(fill: white, weight: 700)[Example nudge],
    ),
    [*Head drop*], [Head lower over the shoulders. Chin down (face pitch) adds weight but never triggers alone.], [12% lower], ["Your head's dropping"],
    [*Leaning in*], [Face size, with shoulder width counted half as much.], [15% closer], ["You've moved in close"],
    [*Sinking*], [Shoulders lower in the chair, in face heights, while distance stays the same.], [0.40 face heights], ["You're sinking into your chair"],
    [*Side lean*], [Shoulder tilt plus half the head roll.], [9 degrees], ["Leaning to one side"],
  )
]

// ── Two columns ──
#v(5pt)
#grid(
  columns: (1fr, 1fr),
  column-gutter: 8mm,
  [
    == The ladder: gentle first, then quieter

    Each level waits for the one before it. Sit back at level 1 or 2 and the nudge clears on its own.

    #v(2pt)
    #block(radius: 7pt, clip: true, stroke: 0.6pt + rule)[
      #set text(size: 8.3pt)
      #set par(leading: 0.42em)
      #table(
        columns: (24mm, 1fr, 22mm),
        stroke: none,
        inset: (x: 5pt, y: 4pt),
        fill: (_, y) => if y == 0 { green } else if calc.odd(y) { white } else { paper },
        table.header(
          text(fill: white, weight: 700)[Level],
          text(fill: white, weight: 700)[What you see],
          text(fill: white, weight: 700)[Moves on],
        ),
        [*0* Observe], [Nothing. Unturtle only measures.], [20 s past a Line, or 5 s when twice past],
        [*1* Corner nudge], [A small corner panel naming the posture and the fix], [After 30 s],
        [*2* Soft chime], [The same panel with a coral outline, and one chime], [After 1 min (90 s after the nudge with sound off)],
        [*3* Suggest a break], [A card offering a two-minute movement break, with "Why am I seeing this?"], [Hides after 6 min, then 10 quiet min],
        [*4* Confirm the break], [A two-minute break panel. You say whether you took it.], [When you answer],
      )
    ]

    == Calibration

    Two spoken steps. First 20 s sitting as you do when comfortable, which sets your Baseline and each posture's Wobble. Then 10 s of your usual slouch. Each Line sits halfway between the two where your slouch moved that posture clearly, and at the default elsewhere. A Line is never tighter than 3 times your Wobble. Steps are read by VoiceOver, or by the system voice when it is off.

  ],
  [
    == How it adapts

    - *Back to your baseline.* Sit back up and the nudge clears after 3 s under half of every Line. A 2 s "Back to your baseline" note follows, counted in Today.
    - *Dismiss quiets that posture.* It can't prompt for 5 min. A second dismissal within an hour turns the next prompt into a break suggestion, with the reason.
    - *"Not slouching"* loosens that posture only: its Line grows by a quarter, up to double. Undo and Reset are in Settings.
    - *Endurance.* After 3 holds, Unturtle suggests a break 3 min before your usual hold time, never before 10 min. It uses the median of your last 7.
    - *Snooze.* "Remind me in 20 min" pauses prompts. Dismissing a break card gives 15 quiet minutes, then 45 from the second time on.
    - *Holds.* Freeze, unsure and away hold the Ladder. Meeting mode holds it too and hides every prompt.
    - *Other people.* Someone near for 15 s holds prompts. Someone else in your seat pauses measuring.
    - *Camera moved.* A background shift three checks in a row offers a 10 s Re-baseline.
    - *Good moments.* Sitting back up after a nudge, or a confirmed break, nudges your Baseline 10% toward you, never more than half a Line from what you calibrated.

  ],
)

#pagebreak()
#text(size: 8.5pt, fill: muted)[Unturtle for macOS · Architecture and principles · page 2]
#v(2pt)
#grid(
  columns: (1fr, 1fr),
  column-gutter: 8mm,
  [
    == How we know it works

    - *Tests first.* The pure core is built red-green with Swift Testing: tracking, smoothing, postures, calibration, every ladder rule and response.
    - *A replay tool.* It runs synthetic scenes and the stock clip through the same core and reports missed slouches, false nudges per hour and time to detect.
    - *Demo mode and autopilot.* Demo mode plays a labelled stock clip (Pexels 7279471) instead of the camera, at compressed timing. Autopilot drives the whole flow and passes only if every step arrives in order.
    - *Honest limit.* The thresholds are starting points. No real recorded sessions back them yet, so calibration fits them to each person.

    == Last replay run

    Each synthetic scene runs through the real core at real speed: frames at 10 Hz, ticks at 30 Hz, nobody answering prompts.

    #v(2pt)
    #block(radius: 7pt, clip: true, stroke: 0.6pt + rule, width: 100%)[
      #set text(size: 8.3pt)
      #set par(leading: 0.42em)
      #table(
        columns: (1fr, 14mm, 14mm, 12mm),
        stroke: none,
        inset: (x: 5pt, y: 3.5pt),
        fill: (_, y) => if y == 0 { green } else if calc.odd(y) { white } else { paper },
        table.header(
          text(fill: white, weight: 700)[Scene],
          text(fill: white, weight: 700)[Caught],
          text(fill: white, weight: 700)[Detect],
          text(fill: white, weight: 700)[False],
        ),
        [Upright 30 min: glances, drinks, stretches], [—], [—], [0],
        [Head drop, 25%], [1/1], [4.0 s], [0],
        [Leaning in, 30% closer], [1/1], [3.8 s], [0],
        [Sinking, 0.9 face heights], [1/1], [3.8 s], [0],
        [Side lean, 14°], [1/1], [14.3 s], [0],
        [Mild drift under every Line, 5 min], [—], [—], [0],
        [Slouch, sit up, slouch again], [2/2], [4.1 s], [0],
        [Colleague beside you for a minute], [1/1], [5.1 s], [0],
        [Camera moved], [asked], [3 checks], [0],
        [Someone else in the seat], [paused], [3 s look], [0],
      )
    ]
    #v(2pt)
    #text(size: 8.3pt, fill: muted)[The calibration slouch in these scenes was a 25% head drop with a 15% lean, so its Lines sit halfway and a full slouch counts as twice past (5 s). On the stock clip the lean was caught after 10.5 s and named Side lean: the head rolls 17° there, more than it drops.]

    == Built with

    Swift 6, SwiftUI and AppKit, AVFoundation and Apple Vision. *Apple frameworks only today: no third-party packages, no model downloads, no network.* Bundled on-device models are allowed later; none is used.

  ],
  [
    == Principles

    - *Your baseline, not an ideal posture.* Every reading is measured against you.
    - *Frames never leave the Mac.* The app is sandboxed with only the sandbox and camera entitlements, and no network access, so macOS itself blocks any upload. Nothing is recorded. One in-memory 160 × 120 grey background thumbnail, with people masked out, is used to notice a moved camera. It is never saved or shown, and is dropped on stop. The privacy meter still reads frames saved: 0.
    - *No face recognition.* Unturtle follows you by seat spot and keeps no identity data.
    - *Rules you can read.* A rule-based policy, not a learned model. Every change writes a plain reason to the policy log, shown under "Why am I seeing this?"
    - *It keeps very little.* At most your baseline numbers and lines, your settings, your last seven endurance holds and, if you allow it, event summaries rounded to 5-minute blocks. "Delete my history" erases them.
    - *You stay in control.* Nudges and break suggestions float in a corner and never take keyboard focus; only the break you chose does. Nothing locks, dims or blurs the screen. Escalation stops at a suggestion.
    - *The camera supports, you decide.* During a break, coarse signals tick off: stood up, away from the desk, back in your seat. The break counts only when you say "I took a break".
    - *Accessible from the start.* VoiceOver announces every prompt, and the menu bar popover repeats its buttons. Reduce Motion and Increase Contrast are respected.
    - *Honest claims.* A work-habit aid, not a medical device. No posture score and no health-outcome claims.

  ],
)

#v(1fr)
#line(length: 100%, stroke: 0.6pt + rule)
#v(-3pt)
#text(size: 8.3pt, fill: muted)[*Team Unturtled:* Pranav Bhaven Savla (Team Lead), Nivedita Pallai and Akepati Gunavathi.]
