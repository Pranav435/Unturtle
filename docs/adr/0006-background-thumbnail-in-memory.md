# A 160×120 grey thumbnail stays in memory to notice a moved camera

A baseline compares the user with how the camera saw them during Calibration. Tilt the lid or move to another desk and every comparison is wrong, yet the landmarks alone can't tell a moved camera from a lean. The background can: if it shifts while the user hasn't, the camera moved.

So the capture queue keeps one reference thumbnail: 160×120, grey, with everyone's body masked out, taken at the end of Calibration. Every 5 seconds the current frame is reduced the same way and compared with it: a correlation search (half size over ±30% of the frame, then ±2 pixels at full size, about 10 ms) that skips masked pixels finds where the background lines up best. Only numbers cross into UnturtleCore: that shift, how well it lines up, and how well the background lines up unshifted. Core counts a check as moved only when the shift is ≥ 4% of the width, lines up at 0.85 or better, and lines up better than no shift. Three such checks in a row, each within 3% of the last, raise the prompt. Checks and references wait for a frame where a body was found, since nobody can be masked out without one.

The first version aligned with `VNTranslationalImageRegistrationRequest`, with masked pixels painted grey. On a still camera it returned shifts of half the frame width, and it reached 4% while the user leaned in, so slouching raised false "Did the camera move?" prompts. Replaying the stock clip through both: the old check asked during the lean-in, and the new one never did, wherever the reference was taken. It still caught simulated 4–18% pans and tilts.

## Consequences

- This amends the privacy invariant "frames never leave the capture queue": they still don't. The thumbnail lives in that queue's memory, is never written, never shown, and is dropped on stop, Pause and quit. The privacy meter's "frames saved" stays 0.
- A launch can't use it (nothing is saved to disk), so a saved Baseline is checked against landmarks instead. Since a slouch looks like a moved camera there, the check asks only after 30 s of being seen without one 5-second stretch that matches. A slouching user is nudged and sits up first.
- Demo mode turns the check off; the stock clip is a fixed camera.
