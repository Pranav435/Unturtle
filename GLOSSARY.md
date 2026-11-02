# Unturtle

A Mac app that notices when the user's head drifts toward the screen, compared with their own comfortable posture, and responds with a ladder of gentle prompts that ends in a movement break the user confirms.

## Measuring

**Baseline**:
The user's own comfortable seated posture, as four numbers (head height, head–torso alignment, shoulder height, shoulder tilt). Never an "ideal" posture.
_Avoid_: target posture, correct posture, ideal

**Calibration**:
The 20 seconds in which the user sits as they do when comfortable and Unturtle sets their Baseline.
_Avoid_: setup, training

**Steady sample**:
A moment during Calibration when the pose is plausible and confident enough to count toward the Baseline.
_Avoid_: good frame, valid sample

**Features**:
The handful of geometric numbers taken from one pose, scaled by shoulder width, plus whether the pose is plausible and how confident it is.
_Avoid_: metrics, posture data, landmarks (landmarks are the joints the Features come from)

**Drift**:
How far the user's head sits below their Baseline, as a fraction (0.16 means 16% lower). Smoothed over time.
_Avoid_: slouch score, posture score, deviation

**Alert line**:
The Drift level above which time starts counting toward an alert. Starts at 12% and rises with each False alert.
_Avoid_: threshold, trigger (in UI copy)

**All-clear line**:
The lower Drift level (6%) the user must stay under for a while before Unturtle stops considering them drifting.
_Avoid_: recovery threshold, reset line

**Persistence window**:
The 90 seconds Drift must stay above the Alert line before the user counts as drifting.
_Avoid_: delay, grace period

## Responding

**Ladder**:
The fixed sequence of responses to sustained Drift, from quietest to strongest, that never goes beyond a Break suggestion.
_Avoid_: escalation chain, alert levels

**Level**:
A rung on the Ladder: 0 Observe, 1 Nudge, 2 Chime, 3 Break suggestion, 4 Break.
_Avoid_: stage, severity

**Nudge**:
The small corner panel saying "Head's drifting forward" (Level 1, and Level 2 with its Chime).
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

**False alert**:
A Nudge the user marked "Not slouching". It raises the Alert line by 2 points, up to 30%.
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
