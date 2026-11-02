# Unturtle

A Mac app that notices when the user slouches (head dropping, leaning in, sinking or leaning to one side) compared with their own comfortable posture, and responds with a ladder of gentle prompts that ends in a movement break the user confirms.

## Measuring

**Baseline**:
The user's own comfortable seated posture: where they sit (the Seat spot), how big they look, and a reference value for each Posture, plus each Posture's Line. Never an "ideal" posture.
_Avoid_: target posture, correct posture, ideal

**Calibration**:
A Framing check, then two spoken steps: 20 seconds sitting as the user does when comfortable, then 10 seconds of their usual slouch, each counted only while Unturtle can see them. The first sets the Baseline; the second places each Posture's Line. After a minute without counting it stops and says why.
_Avoid_: setup, training

**Framing check**:
The first Calibration step: it waits until it has seen the user's head and both shoulders for a second, then says "Got you".
_Avoid_: preview, positioning

**Framing issue**:
The one thing stopping Calibration's count, said out loud and shown: not seen, hands up, off to one side, too close, shoulders below the picture, or not clear.
_Avoid_: error, warning

**Re-baseline**:
A 10-second comfortable-only Calibration after the camera or seat moved. Lines and Loosening carry over.
_Avoid_: reset, recalibration (Recalibrate runs both steps)

**Steady sample**:
A moment during Calibration when the user is tracked, the hands are down and both shoulders are seen clearly enough to count. Only steady time advances the comfortable step.
_Avoid_: good frame, valid sample

**Posture**:
One way of slouching Unturtle measures against the Baseline: Head drop, Leaning in, Sinking or Side lean. Each has its own Line.
_Avoid_: channel (in UI copy), metric, score

**Head drop**:
The head sitting lower over the shoulders than in the Baseline, as a fraction (0.16 means 16% lower). Chin down strengthens it but never triggers alone.
_Avoid_: neck angle, forward head posture (a clinical term)

**Leaning in**:
Being closer to the screen than in the Baseline, read mostly from face size.
_Avoid_: proximity

**Sinking**:
The shoulders sitting lower in the chair while the distance to the screen stays the same, in face heights.
_Avoid_: slumping (in code)

**Side lean**:
Shoulders and head tilted to one side compared with the Baseline, in degrees.
_Avoid_: tilt (that is the raw shoulder angle)

**Wobble**:
How much a Posture naturally moves while the user sits comfortably, measured during Calibration. A Line is never tighter than 3× the Wobble.
_Avoid_: noise, variance (in UI copy)

**Line**:
How far past the Baseline a Posture must go to count. Set from the user's slouch where it moved that Posture clearly, otherwise a default. Shown as 100% in "% of your line".
_Avoid_: threshold, trigger, alert line

**All-clear line**:
Half of every Line. The user is back once every Posture is under it for 3 seconds.
_Avoid_: recovery threshold, reset line

**Trigger window**:
The 20 seconds (5 seconds when a Posture is twice past its Line) in which a Posture must be past its Line at least 70% of the time before the user counts as Drifting.
_Avoid_: persistence window, delay, grace period

**Drifting**:
Some Posture has filled its Trigger window and the user hasn't yet been back under the All-clear line for 3 seconds.
_Avoid_: slouching (in UI copy), bad posture

**Freeze**:
A moment Unturtle doesn't measure: a hand near the face, the head turned more than 30° from the Baseline, or arms raised. Frozen time counts nothing and resets nothing.
_Avoid_: pause (that is the user's Pause), ignore

**Seat spot**:
Where the user sat during Calibration. Unturtle follows whoever it is tracking from frame to frame, and picks someone up again only near the Seat spot.
_Avoid_: identity, face ID

**Someone else**:
A person in the Seat spot whose proportions don't match the Baseline. Measuring pauses until the user is back.
_Avoid_: intruder, stranger

**Someone near**:
Another person beside or behind the user for 15 seconds or more, at least half their size. Prompts are held while they stay (Settings toggle).
_Avoid_: audience, shoulder surfer

**Camera moved**:
The background shifted to the same place on three checks in a row, or after launch the user hasn't matched the saved Baseline for 5 seconds within 30 seconds of being seen. Unturtle offers a Re-baseline.
_Avoid_: lid angle (it is one cause, not the term)

**Good moment**:
A moment known to be comfortable posture: just after sitting back up from a Nudge, or after a confirmed Break. The Baseline learns 10% from it, never more than half a Line from what was calibrated.
_Avoid_: positive sample, reward

**Loosening**:
What "Not slouching" does: that Posture's Line grows by a quarter of its calibrated size, up to double. Undo and Reset live in Settings.
_Avoid_: false-positive correction, sensitivity

## Responding

**Ladder**:
The fixed sequence of responses to Drifting, from quietest to strongest, that never goes beyond a Break suggestion.
_Avoid_: escalation chain, alert levels

**Level**:
A rung on the Ladder: 0 Observe, 1 Nudge, 2 Chime, 3 Break suggestion, 4 Break.
_Avoid_: stage, severity

**Nudge**:
The small corner panel naming the Posture and the fix, for example "Your head's dropping" (Level 1, and Level 2 with its Chime).
_Avoid_: alert, notification, warning

**Chime**:
The single soft two-tone sound at Level 2. Played once, never repeated.
_Avoid_: alarm, beep

**Break suggestion**:
The Level 3 card offering a two-minute movement break, with its Reason one click away.
_Avoid_: break prompt, break alert

**Break**:
The two minutes the user chose to move (Level 4). It only counts once the user confirms it.
_Avoid_: exercise, rest period

**Movement signal**:
A coarse camera cue during a Break (stood up, away from the desk, back in your seat) that supports the user's answer and never replaces it.
_Avoid_: proof, verification, detection

**Meeting mode**:
A user-chosen hold in which every prompt is hidden and the Ladder doesn't move.
_Avoid_: do not disturb, silent mode

**Snooze**:
The 20 quiet minutes after "Remind me in 20 min".
_Avoid_: later, postpone

**Cooldown**:
A quiet period after a response or a timeout during which the Ladder won't start again.
_Avoid_: backoff, timeout

**Quiet posture**:
A Posture the user dismissed a Nudge for. It can't start a prompt for 5 minutes; other Postures still can. Two dismissals within an hour turn the next prompt into a Break suggestion.
_Avoid_: muted, snoozed (Snooze is the 20-minute "Remind me")

**Back to your baseline**:
The two-second note a Nudge turns into when the user sits back up. Counted in Today as a self-correction.
_Avoid_: success, well done

**Endurance**:
How long the user's posture usually holds after a Break (or after starting), learned from their last 7 holds. After 3, a Break suggestion comes 3 minutes before it.
_Avoid_: stamina, score

**False alert**:
A Nudge the user marked "Not slouching". It Loosens that Posture's Line.
_Avoid_: false positive (in UI copy), mistake

## Explaining and remembering

**Policy log**:
The plain-language record of every Ladder decision, each with its time.
_Avoid_: debug log, trace

**Reason**:
The one-sentence explanation shown under "Why am I seeing this?" for the current Break suggestion.
_Avoid_: explanation, rationale

**Event summary**:
What history keeps about one prompt: its 5-minute bucket, its Level and what the user did. Never an exact time, an image or a pose.
_Avoid_: event log, record, history entry

## Demonstrating

**Sim clock**:
Unturtle's own clock, which runs faster than real time in Demo mode. Every rule's timing reads this clock.
_Avoid_: game time, fake time

**Demo mode**:
Running with a labelled stock clip instead of the camera, at compressed timing, so the whole Ladder plays out in minutes.
_Avoid_: test mode, simulation

**Autopilot**:
A scripted Demo mode run that performs the user's responses itself and checks every step arrives in order.
_Avoid_: bot, e2e test

## Phase 3: guided breaks and the day

**Break invite**:
Level 3 of the Ladder, and the one invite the Sitting clock and Endurance also use. It asks for one 20-second move (the tiny first ask) and names why it came (`InviteReason`). At most one every 30 minutes.
_Avoid_: break suggestion (the Phase 2 name)

**Break room**:
The full-screen window a Break runs in, on the display you're working on. Your mirrored camera image with the room behind you softened, the Ghost guide over you, the HUD, generated music. The only place the camera image is ever shown.

**Ghost guide**:
A translucent figure anchored to your shoulders and scaled to you that performs each Move over the mirror. Your joints turn green as they reach its pose.

**Move**:
One camera-checkable stretch (neck tilt, head turn, shrugs, rolls, hands behind head, cross-body reach, reach overhead, side bend, stand up, stand and reach), held for seconds or done for reps.

**Move check**:
Whether one frame matches a Move, judged against your own Baseline and, for reps, where your shoulders rest now. Lenient: 70% of the Ghost's full move matches. A hold counts while it matches and through dropouts under a second.

**Fix hint**:
The one thing to change while a Move isn't matching ("Arms higher", "Other way"), shown once the same problem has lasted 1.5 seconds.
_Avoid_: error, correction

**Up next**:
The 2-second card between Moves that names the next one.

**Routine**:
The Moves a Break is made of, chosen by the Routine planner. Seated Moves first, the standing Move last, except after a long sit.

**Keep going**:
The question after the first Move. Continue runs the rest of the Routine; That's enough goes to the summary.

**Moved on**:
A Move with no match for 30 seconds ends by itself. The camera never traps you.

**Summary**:
The end of a Break: Moves matched and time on your feet. Done counts the Break; Close counts it as skipped.

**Sitting clock**:
How long you've sat: the current sit, today's total and the longest sit. Two minutes off your seat in a row, or a confirmed Break, ends the current sit. After your sit limit (20–90 min, default 50) it sends the Break invite.

**Day strip**:
Today as a bar of sitting, away, break, call and off segments, on the dashboard. Kept for today only.

**Call hold**:
Prompts held while any app uses a microphone for 10 seconds or more. An invite that comes due waits until a minute after the call.

**Work hours**:
Optional days and times; outside them the camera is off.

**Setup hint**:
A one-time note after a full Calibration when your comfortable pose looks well down at the camera or very close to it.


## Phase 5: timing and smart routines

**How often**:
The Settings choice of when prompts come: Gentle, Balanced (the standard timing), Persistent, or Custom once any single timing is changed under Customize.
_Avoid_: frequency, sensitivity (that is Loosening)

**Nudge delay**:
How long a Posture must be past its Line before the Nudge: the Trigger window (Balanced 20 s; a quarter of it, at least 3 s, when twice past the Line).
_Avoid_: grace period

**Never**:
A Customize choice for the Chime and the slouch Break invite: the Ladder stops at the rung before. The Sitting clock still invites.

**Routine planner**:
The rules that pick a Break's Moves: each stretch scores from why the invite came, the Slouch mix and whether today's last breaks had it, then the best fill the Break length. The same day, sit and settings always give the same Routine; the Policy log says why.
_Avoid_: AI, recommender, model

**Slouch mix**:
How long each Posture drifted today. Counts once there's a minute of it.

**Break length**:
Quick, Standard or Long (3, 5 or 7 Moves). The planner adds one after the sit limit, two at 1.5× it, and drops one after being up recently.

**Hold length**:
Shorter, Standard or Longer holds (×0.7, ×1, ×1.5), for every Move but the first.

**Recently up**:
Off the seat for 2 minutes in a row within the last 10 minutes. The next Break is one Move shorter and all seated.

**Stretch**:
A Move, or a left and right pair, as Settings and the planner see it (`MoveGroup`). At least three stay on.
_Avoid_: exercise
