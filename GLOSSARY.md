# Unturtle

A Mac app that notices when the user slouches (head dropping, leaning in, sinking or leaning to one side) compared with their own comfortable posture, and responds with a ladder of gentle prompts that ends in a movement break the user confirms.

## Measuring

**Baseline**:
The user's own comfortable seated posture: where they sit (the Seat spot), how big they look, and a reference value for each Posture, plus each Posture's Line. Never an "ideal" posture.
_Avoid_: target posture, correct posture, ideal

**Calibration**:
Two spoken steps: 20 seconds sitting as the user does when comfortable, then 10 seconds of their usual slouch. The first sets the Baseline; the second places each Posture's Line.
_Avoid_: setup, training

**Re-baseline**:
A 10-second comfortable-only Calibration after the camera or seat moved. Lines and Loosening carry over.
_Avoid_: reset, recalibration (Recalibrate runs both steps)

**Steady sample**:
A moment during Calibration when the user is tracked, nothing is Frozen and the shoulders are seen clearly enough to count.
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
The background shifted on three checks in a row, or the first seconds after launch don't match the saved Baseline. Unturtle offers a Re-baseline.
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
