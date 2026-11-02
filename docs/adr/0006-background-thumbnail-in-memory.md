# A 160×120 grey thumbnail stays in memory to notice a moved camera

A baseline compares the user with how the camera saw them during Calibration. Tilt the lid or move to another desk and every comparison is wrong, yet the landmarks alone can't tell a moved camera from a lean. The background can: if it shifts while the user hasn't, the camera moved.

So the capture queue keeps one reference thumbnail: 160×120, grey, with everyone's body masked out, taken at the end of Calibration. Every 5 seconds the current frame is reduced the same way and aligned to it with `VNTranslationalImageRegistrationRequest` (under 1 ms). Only the shift, a number, crosses into UnturtleCore.

## Consequences

- This amends the privacy invariant "frames never leave the capture queue": they still don't. The thumbnail lives in that queue's memory, is never written, never shown, and is dropped on stop, Pause and quit. The privacy meter's "frames saved" stays 0.
- A launch can't use it (nothing is saved to disk), so a saved Baseline is checked against the first seconds of landmarks instead.
- Demo mode turns the check off; the stock clip is a fixed camera.
