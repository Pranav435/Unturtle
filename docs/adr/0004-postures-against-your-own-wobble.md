# Four postures, each against your own wobble, not one drift number

Phase 1 squeezed everything into one number: how much lower the ears and nose sat over the shoulders, divided by shoulder width. That number could not tell a dropped head from a lean toward the screen or a glance at a second monitor, and most of its "drift" in the stock clip came from the denominator: shoulder width grew 14% as the body turned, while the face grew 5% (`docs/spike-vision-2.md`). So the Nudge could only ever say "Head's drifting forward", and Leaning in was caught by accident.

Unturtle now measures four Postures (Head drop, Leaning in, Sinking, Side lean). Each one is scored against its own Line, the furthest out decides, and its name becomes the Reason. Head features are divided by face height, which barely moves when the body turns. Calibration supplies two things per Posture: its Wobble (the natural spread while comfortable, which sets a floor of 3×) and how far the user's own slouch moved it (the Line sits halfway there when the slouch moved it clearly).

## Considered options

- **One combined distance (Mahalanobis).** It handles postures that move together, but 20 seconds of sitting still gives an almost singular covariance, and "you're 2.3 units from your cloud" is not a Reason a person can act on.
- **3D body pose.** It costs 51 ms per frame against 5 ms for 2D, and on a seated, upper-body view it returns a fixed-size template skeleton whose head-forward offset changed by 7 mm against a 9 mm spread.
- **Fixed percentage lines.** Simplest to explain, but one stock clip was the only evidence for any number.

## Consequences

- The Ladder still receives one yes/no (Drifting) plus the triggered Postures, so its rules only had to learn per-posture quiet and naming.
- Lines are relative to the Baseline, so a Re-baseline keeps them, and "Not slouching" can loosen one Posture without touching the others.
