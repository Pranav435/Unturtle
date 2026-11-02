# Track the user by seat spot, not by face

Phase 1 took whoever had the widest shoulders in each frame. A colleague leaning over to look at the screen became "you", and during a Break anyone in the background could tick "Back in your seat". Vision has no persistent person ID (`docs/spike-vision-2.md`), so Unturtle keeps its own track: the person it followed last frame, accepted only within ¾ of a shoulder width and 0.67–1.5× the size; after a loss of more than 2 seconds, only someone near the calibrated Seat spot.

We rejected face recognition and image feature prints. They would identify the user more reliably, but they are biometric data, and "no face data" is a promise on the Consent screen.

## Consequences

- The "Someone else" check is a heuristic: the face-height-to-shoulder-width ratio of a returning person, ±25%. Two people with similar proportions in the same chair look like one user.
- Someone near (≥ 15 s, at least half the user's size) holds prompts like a short Meeting mode, and it is a Settings toggle because open-plan offices may trigger it often.
