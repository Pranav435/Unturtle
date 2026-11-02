# Vision spike 2: which signals survive a seated, upper-body view

Measured for the Phase 2 grill (DECISIONS 13–33) on the stock clip, every 2nd frame (309 frames). Segments as in `spike-vision.md`: calib 0.3–9.0 s (n=104), lean 11.2–18.2 s (n=84), away 18.2 s–end (n=90). macOS 27.2, Xcode 27.2, M4.

```
swiftc -O spike/vision_spike_2.swift -o /tmp/vs2 && /tmp/vs2 ../4_Prototype/assets/demo-camera.mp4 /tmp/frames.csv
```

## Results

| Signal | Cost (p50) | calib | lean | Verdict |
|---|---|---|---|---|
| 3D body pose, head-forward dz (centerHead − centerShoulder) | 51 ms | 0.079 m [IQR 0.078–0.080] | 0.086 m [0.082–0.091] | **Rejected.** +7 mm against a 9 mm IQR; a fixed-length template skeleton (head–shoulder always 0.121 m), height always the 1.8 m reference. |
| Face pitch | 3.6 ms | 3.5° [−0.9, 5.3] | 9.0° [3.9, 12.4] | **Used**, supporting Head drop only. Frame-to-frame noise ≈ 1°. Lean is numerically positive. |
| Face roll | (same request) | 7.0° | −10.4° | **Used** in Side lean. |
| Face yaw | (same request) | −40.8° | −33.5° | Off-axis camera: only usable relative to your baseline (head-turn freeze). |
| Face box height (px) | (same request) | 138.7 | 145.4 (+5%) | **Used** for Leaning in and as the scale for head features. |
| Shoulder width (px) | — | 241 | 275 (+14%) | Part body rotation, not distance. Weighted 1:2 against face height. |
| Face height ÷ shoulder width | — | 0.572 | 0.529 | Perspective cue went the wrong way. **Rejected** as a posture; kept only as an identity hint (DECISIONS 16). |
| Eye distance ÷ shoulder width | — | 0.212 | 0.205 | Flat. **Rejected.** |
| Translational registration, 160×120 | 0.8 ms | |tx| 0 vs first frame | 2 px | **Used** with people masked out; unmasked it drifts up to 40 px as the person leaves. |

## Identity

Vision has no persistent person ID: `VNTrackObjectRequest` tracks a box you seed; `VNGeneratePersonInstanceMaskRequest` (macOS 14) separates people per frame only. Unturtle tracks its own subject by seat spot (DECISIONS 16).

## Cost budget

Measured separately here, 2D body pose (4.7 ms) + face rectangles (3.6 ms) ≈ 8.3 ms. Measured after the build, the app's single `perform([body, face])` costs more: ~12 ms p50 in `unturtle-replay --clip` (the same at 1366×720 and 640×480; Vision scales down itself) and ~18 ms in the running app (`INFERENCE_MS_AVG`, Release). At 10 Hz that is 12–18% of one core, about what Phase 1 spent (10–12 ms at 15 Hz). The 3× saving this section first predicted did not happen.
