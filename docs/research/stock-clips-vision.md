# How Vision body pose and face rectangles behave during seated desk stretches

> **In this repo.** The per-frame Vision output of the clips below (keypoints and face boxes only, no video) is in `Packages/UnturtleCore/Fixtures/moves/`. `swift run -c release unturtle-replay --moves Fixtures/moves` (from `Packages/UnturtleCore`) runs the Break room's move checks on every labelled span (`Sources/unturtle-replay/MoveClips.swift`). To regenerate a CSV, download the clip from its Pexels page and run `swift scripts/tools/vision_csv.swift <clip> <out.csv> --crop x,y,w,h` with the crop listed below. The videos aren't kept. Phase 4 used these findings for `MoveCheck`: the yaw sign (Phase 3 had it backwards), roll before the ear line, the shoulder-line and midline fallbacks, the lower arm-joint gate, label-free cross-body and both-signal shrugs.

These numbers are for tuning Unturtle's move checks. Measured 2026-11-02 on macOS 27.2 with `VNDetectHumanBodyPoseRequest` (default revision) and `VNDetectFaceRectanglesRequest` revision 3. Both requests were performed in one `VNImageRequestHandler` (orientation `.up`) on an **unmirrored 640×480 BGRA** frame, the same way `PoseEstimator.swift` does it. All coordinates are normalised with a **top-left origin** (y = 1 − Vision y), and roll, yaw and pitch are in degrees.

"fh" means one face-box height (the `VNFaceObservation` box, rev 3), which is the unit used throughout. The x offsets are converted with the frame aspect (4:3), so they are pixel-correct. "SW" means one shoulder width.

## Answers at a glance

| Question | Answer | Confidence |
|---|---|---|
| a. Yaw sign | If the nose moves to **larger x** (toward the user's own **left** in the app's unmirrored image), **yaw goes up (positive)**. | Very high. 174/174 body-pose frames (5 clips, 4 people), 147/147 face-landmark frames in the big-turn clip, 283/283 frames in the demo clip, and visual checks. |
| a. Yaw quantised? | **No.** Yaw is continuous (step about 0.09°) and runs smoothly through ±70°. It saturates at about ±70–74° near profile. | High |
| b. Roll sign | If the **larger-x ear is lower** (head tilted toward the user's own left shoulder), **roll goes down (negative)**. | Very high. 439/439 ear-line frames and 270/270 eye-line frames. |
| b. Magnitude | The ear-line angle is about 0.6–1.0 × \|roll\|: about 0.65× at ±40° roll and about 0.9–1.0× below 25°. The lower ear often fades out. Roll is continuous (step about 0.18°). | High |
| c. Shrugs | **No exercise-shrug clip was found.** Palms-up "don't know" shrugs moved the shoulders 0.02–0.06 fh (median) and 0.08–0.19 fh at peak. That is about the noise level. Raising the arms or crossing an arm shrinks the ear–shoulder gap far more (0.1–0.5 fh). | Low for real shrugs. Use your own recording. |
| d. Overhead | Out-of-frame wrists either sit **pinned at the top edge** (y 0.02–0.08, confidence 0.1–0.4) or drop to confidence 0. Elbows stay at y ≈ 0.10–0.21. Order of loss: wrists, then elbow confidence (one elbow can go to 0), then sometimes the whole body. At the top of the reach the elbows are about 0.8–1.6 fh beside the nose and 0.45–1.4 fh above it (typically 0.6–0.8). | Medium–high |
| e. Hands behind head | Wrists are mostly missing or low confidence. Elbows sit 1.6–2.3 fh beside the nose, 0.3–0.7 fh above it, and 0.3–0.6 SW outside their own shoulder. There were no left/right swaps. | High |
| e. Cross-body | Arm labels swap all the time. The crossing hand is correctly labelled in only 28–36% of frames, and the crossing elbow in only 8–24%. Shoulders and ears never swap. | High |
| f. Jitter (still) | Nose y: frame-to-frame median 0.002–0.005 fh, p90 0.010–0.017. One shoulder's y: median 0.004–0.012, p90 0.012–0.05 (0.09 when an arm overlaps the shoulder). Shoulder midpoint: median 0.004–0.007, p90 0.010–0.032. | High |

**What this means for the app, which uses unmirrored frames where the user's own left is at larger x:**
- Turning the head toward the user's own left gives **positive yaw**.
- Tilting the left ear toward the left shoulder gives **negative roll**.
- The two angles therefore have *opposite* sign conventions for "toward my left".

---

## 1. Clips

All the downloaded clips are Pexels videos under the **Pexels License**. They are free to use and edit, and attribution is not required. You may not sell unaltered copies, redistribute them on stock sites, or imply endorsement (https://www.pexels.com/license/).

The brief asked for 1–2 clips, but I used six, for three reasons:
- No single free clip covered the priority moves.
- The best neck-tilt and head-turn clip (6967424) gives **no body pose at all**, because its frame cuts at the upper chest. A second neck clip with a visible torso (7900247) was needed for the ear measurements.
- No real shoulder-shrug exercise clip exists on Pexels or Pixabay. I searched "shrug", "shoulder shrug", "shrugging shoulders", "shoulder roll", "shoulder exercise sitting", "neck stretch", "desk exercise", "chair exercise" and "stretching at desk", and previewed about 30 candidates. The closest proxy is a palms-up gesture shrug (10149021).

Every clip was cropped to a 4:3 region around the person and scaled to 640×480 in the script (`--crop`). This mimics laptop-webcam framing. Timestamps below are clip time in seconds, which the crop does not change. The ±0.25 s labels come from 2–4 fps contact sheets plus the data, and are listed as start–end.

| File (in `clips/`) | Pexels page / ID / creator | Source | Crop x,y,w,h (top-left, normalised) → CSV | Median face h |
|---|---|---|---|---|
| `pexels-6967424.mp4` | https://www.pexels.com/video/female-stretching-her-neck-6967424/ · 6967424 · SHVETS production | 1920×1080, 25 fps, 26.2 s | 0.115,0,0.75,1 → `neck_6967424.csv` (also has lm_* columns) | 0.286 |
| `pexels-7900247.mp4` | https://www.pexels.com/video/a-woman-doing-warm-up-exercise-while-looking-at-the-laptop-7900247/ · 7900247 · Ron Lach | 2732×1440, 25 fps, 45.5 s | 0.18,0.0625,0.4392,0.625 → `neckroll_7900247.csv` (also has lm_* columns) | 0.240 |
| `pexels-10149021.mp4` | https://www.pexels.com/video/a-woman-in-white-background-10149021/ · 10149021 · A frame in motion | 1280×720, 24 fps, 23.2 s | 0.21875,0,0.5625,0.75 → `shrug_10149021.csv` | 0.261 |
| `pexels-8926991.mp4` | https://www.pexels.com/video/woman-stretching-after-a-work-8926991/ · 8926991 · Nataliya Vaitkevich | 720×1280 (portrait), 29.97 fps, 12.65 s | tight 0.1667,0.4422,0.8333,0.3516 → `reach_8926991_cam.csv`; loose 0,0.2578,1,0.4219 → `reach_8926991_loose.csv` | 0.182 / 0.151 |
| `pexels-9080634.mp4` | https://www.pexels.com/video/an-exhausted-woman-stretching-her-arms-while-sitting-on-a-chair-9080634/ · 9080634 · cottonbro studio | 2160×4096 (portrait), 25 fps, 47.6 s | tight 0.1528,0.4883,0.6667,0.2637 → `reach_9080634_cam.csv`; loose 0.0417,0.354,0.8889,0.3516 → `reach_9080634_loose.csv` | 0.293 / 0.218 |
| `pexels-7900244.mp4` | https://www.pexels.com/video/healthy-person-woman-laptop-7900244/ (page title "Online Fitness Session with Stretching Exercises") · 7900244 · Ron Lach | 1366×720, 25 fps, 56.0 s | 0,0,0.7028,1 → `cross_7900244.csv` | 0.244 |
| existing `4_Prototype/assets/demo-camera.mp4` | stock clip already in the repo | 1366×720, 24 fps, 25.75 s | 0.27,0,0.7028,1 → `demo_camera.csv` | 0.198 |

The "tight" crops put the head about 12% below the top edge, so raised hands leave the frame the way they would on a laptop webcam. The "loose" crops keep the raised hands in view.

"Image-left" and "image-right" are positions in the unmirrored frame. The subject's own side is given in brackets; it assumes the stock footage itself is not mirrored. Vision's body-pose `left*` joints were at larger x in 100% of frames in every clip.

### Move timestamps

**pexels-6967424**: head-and-shoulders against a white wall. Body pose finds **no body** in any frame; the face is found in 100%. Holds are where |roll| ≥ 25 or |yaw| ≥ 45.

| Move | Span (s) | Hold (s) | Value during hold |
|---|---|---|---|
| Neck tilt, head top toward image-left (her right ear to right shoulder) | 0.6–3.9 | 1.16–3.40 | roll median +40.8, peak +45.9 |
| Neck tilt, head top toward image-right (her left ear to left shoulder) | 4.3–7.7 | 5.08–7.28 | roll −33.3, peak −37.3 |
| Tilt toward image-left again | 8.3–11.9 | 9.00–11.56 | roll +44.6, peak +52.2 |
| Tilt toward image-right again | 12.5–15.2 | 13.16–15.00 | roll −33.0 |
| Head turn, nose to image-left (her right) | 15.3–18.4 | 15.96–18.20 | yaw −70.5, peak −74.4 |
| Head turn, nose to image-right (her left) | 18.5–22.1 | 19.20–21.80 | yaw +70.5, peak +73.2 |
| Head turn to image-left again | 22.3–25.5 | 22.68–25.40 | yaw −70.0 |
| Starting to turn to image-right | 25.6–26.2 | – | yaw +33 at 26.1 |

**pexels-7900247**: seated behind a laptop, upper body in view.
- 0–15 s: the camera moves in, so ignore this part.
- 15.4–45.4 s: continuous slow head circles (tilt mixed with chin up and down).
- Roll holds of about ±40°:
  - negative (head top toward image-right): 19.4–24.0, 28.2–30.9, 36.4–38.5, 43.3–45.3
  - positive: 25.2–26.6, 32.4–35.4, 40.8–42.4
- Yaw stays between −10 and +38°, peaking at about +37 at 30.4–31.6.

**pexels-10149021**: seated, upper body.
- Neutral, hands in lap: 0–1.6, 5.6–7.6, 13.6–17.2.
- **Palms-up shrug gesture** (hands raised, read from the wrist data): 1.83–5.21, 8.17–13.00, 17.50–22.42.
- 22.5–23.2: hands closing.

**pexels-8926991**: seated at an office desk, portrait.
- 0–3.3: reading papers, leaning forward.
- 3.4–4.3: hands on head or forehead, elbows wide.
- **Overhead reach #1: 4.45–5.3** (hands leave the tight crop at about 4.5).
- 5.5–7.0: hands at glasses, arms lowering.
- 7.0–8.0: hands to the desk.
- **Hands behind head, elbows wide: 8.25–9.4**.
- **Overhead reach #2: 9.75–11.2**, leaning back and looking up from about 10.4.
- 11.4–12.6: arms down.

**pexels-9080634**: seated at a desk, black background, portrait.
- **Hands behind head, elbows wide: 0–1.8**.
- 2.0–2.9: hands rise over the head.
- **Overhead, arms straight with hands clasped: 3.0–7.8**.
- **Overhead with bent elbows, hands crossed above head: 8.0–13.0**.
- Forearms resting on top of head, elbows wide: 13.5–16.2.
- 16.5–17.5: arms come down.
- 17.5–47.5: reading at the desk, leaning forward. The body is found in only 38–49% of these frames.

**pexels-7900244**: sitting on the floor, upper body.
- **Right arm pulled across the chest** (extended toward image-right, left hand holding it): 0–25.5.
- About 25.5–26.5: switching arms, and the camera reframes at about 26 and again at about 29.5.
- **Left arm across the chest**: 26.5–51.8.
- 52–56: arms lowered.

**demo-camera.mp4**: seated, typing on a laptop at image-left.
- 0–17.6: face turned toward image-left; yaw median −41, ranging −20 to −50.
- 7.6–9.0: roll +15.
- **10.3–14.2: roll −17 (median), the "~17° roll"**, while she reaches across the desk. 14.5–15.1: roll −14.
- 17.2–18.8: roll −20 (peak −21.8) as she stands up.
- From about 18 s: walks out of frame.
- Only the larger-x ear (`leftEar`) is ever detected, so no ear-line angle is available in this clip.

## 2. Method and CSV columns

- `tools/vision_csv.swift`: run with `swift tools/vision_csv.swift <clip> <out.csv> [--crop x,y,w,h] [--fps 15] [--native] [--landmarks]`. A compiled copy is in `tools/vision_csv`, and its output is identical.
  - It reads frames with AVAssetReader at about 15 fps.
  - It crops with CoreImage and renders to a 640×480 BGRA buffer.
  - Like `PoseEstimator`, it runs both requests (rev 3 face) together and reuses the request objects. If there are several bodies it keeps the one with the highest summed joint confidence; if there are several faces it keeps the tallest box. No clip ever had more than one body or face.
- **Columns:** `t`, `aspect` (W/H of the analysed frame, 1.33333), `nBodies`. Then, for nose, leftEar, rightEar, leftShoulder, rightShoulder, leftElbow, rightElbow, leftWrist and rightWrist: `_x`, `_y` (top-left origin) and `_c` (confidence). These are blank if there is no body. Then `nFaces`, `face_x`, `face_y`, `face_w`, `face_h` (top-left origin), `roll`, `yaw`, `pitch` (degrees) and `face_conf`.
  - `--landmarks` also runs `VNDetectFaceLandmarksRequest` (**not** used by the app) as a reference. It adds the `lm_nose_x/y` and `lm_leye/reye` centroids and `lm_c0/c1` (face-contour end points).
  - I used it only for 6967424, which has no body pose, and for 7900247.
- **Analysis scripts** (run with `python3 -I`): `tools/analyse_signs.py` (a, b), `tools/analyse_moves.py` (c–f), `tools/cross_swaps.py`, `tools/extra.py`, `tools/elbows.py`, `tools/ears.py` and `tools/segments.py`. Their outputs are saved as `analysis_*.txt` next to this report.
- `tools/overlay.py` draws the CSV keypoints on the analysed crop. The overlays and contact sheets used to label the moves are in `frames/` (`ov_*.jpg`, `s_*.jpg`, `s2_*/s4_*`).

## 3. Findings

### a. Yaw sign and quantisation

**Body pose (the app's own nose and ears).** The nose x minus the ear-midpoint x, in fh (both ears with confidence ≥ 0.3), was compared against yaw:
- Pooled across six clips: correlation 0.83, n = 1240.
- Sign agreement where |yaw| ≥ 10 and |offset| ≥ 0.05: **174/174**.
- Against the face-box centre instead of the ear midpoint: correlation 0.88 and 582/604 agree. The box partly follows the nose, so it is a weaker reference.

Body-pose examples (nose minus ear midpoint):

| Clip | t (s) | Yaw | Nose offset (fh) |
|---|---|---|---|
| neckroll | 30.88 | +37.4 | **+0.43** |
| neckroll | 23.68 | +26.4 | +0.31 |
| neckroll | 43.40 | +24.7 | +0.29 |
| reach_8926991 | 3.94 | +23.4 | +0.14 |
| reach_8926991 | 11.21 | +14.9 | +0.14 |
| cross | 9.00 | +11.8 | +0.09 |
| reach_9080634 | 7.88 | −17.0 | **−0.16** |
| reach_9080634 | 10.28 | −13.4 | −0.15 |
| reach_8926991 | 8.68 | −14.8 | −0.07 |
| shrug | 0.75 | −12.8 | −0.06 |

In demo-camera, during 0.5–9 s, the median yaw is −43 and the nose sits −0.17 fh left of the face-box centre. She is looking at the laptop at image-left. Here the image-left ear (`rightEar`) is hidden in 100% of frames, because a turn of 40° or more hides the ear on the side the nose turns toward.

**Large turns (6967424, nose from face landmarks; no body pose).** Correlation 0.93, and 147/147 frames with |yaw| ≥ 15 agree in sign:

| t (s) | Yaw | Landmark nose vs face-box centre (fh) |
|---|---|---|
| 16.20 | −62.6 | −0.37 |
| 17.00 | −70.5 | −0.39 |
| 19.48 | +58.4 | +0.36 |
| 20.48 | +72.2 | +0.33 |
| 23.40 | −70.7 | −0.37 |
| 26.08 | +32.7 | +0.09 (+0.30 vs contour midpoint) |

I also checked frames by eye: at 17.0 s the nose points to image-left (yaw −70); at 20.5 s it points to image-right (yaw +72).

**Magnitude.** About 50–130° of yaw per fh of nose-minus-ear-midpoint offset, varying by clip and person.

**Quantisation.** Yaw is continuous: each clip has 215–325 distinct values, the median step between distinct values is 0.088°, and values do not cluster on 15° or 45° grids. It sweeps smoothly; for example 15.2–16.3 s frame by frame: −9.3, −11.1, −13.1, −11.6, −17.0, −18.4, −21.2, −27.2, −29.4, −32.8, −39.8, −46.1, −49.0, −57.2, −60.8, −62.6, −64.7. Near profile it saturates at about ±70–74°.

Roll is also continuous: median step 0.176°. For example 0.2–1.6 s: 1.6, 2.8, 3.7, 4.4, 7.2, 11.1 … 40.1, 41.7, 43.4.

**Summary.** When the nose moves toward larger x relative to the ears or the face box, yaw becomes positive. In the app's unmirrored frame that means **turning toward the user's own left gives positive yaw** and turning right gives negative yaw. This held without exception in every frame with a clear turn, across seven clips and six people (two of the clips show the same person). It also matches the stock demo clip, where yaw is about −41 while she faces her laptop at image-left. Revision 3 yaw and roll are continuous (about 0.1–0.2° resolution), not 45° steps. Yaw tops out at about ±70–74° in near-profile.

For a turn check, use yaw directly. The ear midpoint is a poor fallback past about 30–40°, because the ear on the side the nose turns toward drops out.

### b. Roll sign and ear-line agreement

The ear-line angle is measured in pixels from the smaller-x ear to the larger-x ear; it is positive when the larger-x ear is lower. Roll and ear-line angle had **opposite signs in every frame** where |roll| ≥ 10 and |ear angle| ≥ 5:

| Clip | Frames agreeing | Correlation | Slope (ear angle per degree of roll) | Median \|ear\|/\|roll\| at \|roll\| ≥ 20 |
|---|---|---|---|---|
| neckroll | 142/142 | −0.97 | −0.62 | 0.66 |
| cross | 130/130 | −0.97 | −0.97 | 0.88 |
| reach_9080634 | 156/156 | −0.98 | −1.05 | 1.00 |
| shrug | 11/11 | −0.59 | – | – |
| neck clip, landmark eye line | 270/270 | −0.93 | −1.24 | 1.15 |

Examples from neckroll, using the app's ears (x, y, confidence):

| t (s) | Roll | Ear-line angle | leftEar | rightEar | Lower ear |
|---|---|---|---|---|---|
| 22.20 | −45.3 | +35.1 | (0.684, 0.412, 0.33) | (0.539, 0.276, 0.81) | larger-x ear |
| 37.40 | −45.9 | +36.6 | – | – | – |
| 26.00 | +39.4 | −26.6 | (0.455, 0.218) | (0.292, 0.327) | smaller-x ear |
| 33.00 | +49.2 | −29.1 | – | – | – |
| 41.40 | +51.3 | −31.9 | – | – | – |

Examples from the neck clip (eye line):

| t (s) | Roll | Eye line |
|---|---|---|
| 2.00 | +43.2 | −46.4 |
| 5.68 | −35.8 | +38.8 |
| 9.88 | +51.5 | −49.5 |
| 13.80 | −35.5 | +39.7 |

In demo-camera, roll is −17 during 10.3–14.2 and −21.8 at 17.5. By eye, her head top leans toward image-right (the larger-x side is lower). There is no ear angle here because only one ear is detected.

**Ear availability during roll holds** of about ±40° (neckroll):
- When the larger-x ear (`leftEar`) is the lower one, its median confidence is 0.05–0.23, and it is detected (confidence ≥ 0.1) in only 50–100% of frames. The upper ear stays at 0.73–0.78.
- When `rightEar` is lower, both ears stay at 0.40–0.71.

**Summary.** When the larger-x ear is lower, **roll is negative**. In the app's frame, tilting the left ear toward the left shoulder gives negative roll and tilting right gives positive roll. This is the *opposite* polarity from yaw for "toward the user's left".

The ear-line angle tracks roll closely (correlation −0.97 to −0.98) and agrees with it in size for small and moderate tilts (0.9–1.0×). On large tilts combined with head circles it reads only about 0.65 of roll: ±40° roll gave ±23–29° on the ear line. The face-landmark eye line reads about 1.15×.

The lower ear's confidence collapses on big tilts. A tilt check is therefore safer on roll, using the ear line only as a cross-check when both ears have confidence ≥ 0.3.

### c. Shrugs

This section uses `shrug_10149021`: palms-up "don't know" shrugs. **It is not an exercise shrug.** The face box is 0.261 of frame height (125 px). The neutral baseline is shoulder-midpoint y = 0.545 and an ear–shoulder gap of 1.04 fh.

| Gesture (s), against the neutral window before it | Shoulder-mid rise, median | Rise at 10th-percentile peak | Ear–shoulder gap (fh) | Shoulder confidence L/R |
|---|---|---|---|---|
| 1.8–5.3 vs 0–1.6 | +0.06 fh | +0.13 fh | 1.04 → 1.03 (−0.01) | 0.48/0.42 → 0.51/0.44 |
| 7.9–13.0 vs 5.6–7.6 | +0.03 | +0.19 | 1.10 → 1.07 (−0.03) | 0.54/0.44 → 0.35/0.41 |
| 17.3–22.5 vs 13.6–17.2 | +0.02 | +0.08 | 1.02 → 1.01 (−0.01) | 0.35/0.42 → 0.33/0.44 |

**Up phases** (smoothed ±0.2 s; shoulder midpoint at least 0.05 fh above the neutral baseline):

| Span (s) | Duration (s) | Peak (fh) |
|---|---|---|
| 1.83–2.08 | 0.3 | 0.09 |
| 3.21–3.67 | 0.5 | 0.07 |
| 12.08–12.88 | 0.9 | 0.10 |
| 18.17–19.96 | 1.9 | 0.11 |

One "up" span also appears in a *neutral* window: 14.67–15.00, 0.07 fh. The hands-up phases themselves last 3.4, 4.8 and 4.9 s.

**Confounds measured elsewhere** (ear-to-shoulder-midpoint gap):
- 8926991: arms down 1.08 fh → overhead 0.94, and hands behind head 0.87.
- 9080634: 0.56–0.67 across its arms-up poses.
- 7900244: arms down 1.12 → **0.60–0.71 during the cross-body stretch**, because the shoulder keypoints ride up on the crossing arm.

**Summary.** I could not measure a real shrug. Gesture shrugs lift the shoulder keypoints by 0.02–0.06 fh (median) and 0.08–0.19 fh at brief peaks of 0.3–1.9 s. The ear–shoulder gap shrinks by ≤ 0.03 fh. That is only 2–5× the still-frame noise (shoulder-midpoint SD 0.01–0.025 fh), and a similar "rise" appeared once while she sat still.

Shoulder confidence did not drop consistently (0.33–0.54 throughout; it is low in this clip because of the scarf and hair). Meanwhile, raising the arms or crossing an arm shrinks the gap by 0.1–0.5 fh. A shrug check based on the ear–shoulder gap would therefore fire on those moves unless it also requires the wrists to be low.

As an unmeasured anatomical guess, a full exercise shrug (about 3–5 cm against a face box of roughly 15–18 cm) would be about 0.2–0.3 fh. Please record a real shrug with the app's camera before setting a threshold.

### d. Overhead reach

**Wrists: out of frame in the tight crops.**
- In **8926991**, the wrists cross the top edge at 4.40–4.54 s. At 4.40 they are at y 0.08/0.04 with confidence 0.72/0.70; at 4.54 they are at y 0.02/0.03 with confidence 0.14/0.18. Confidence reaches 0 for the left wrist at 4.80 and the right at 4.94.
  - In reach #1 the wrists are still reported (pinned at y about 0.03, confidence 0.21–0.33) in 5–8 of 13 frames.
  - In reach #2 they are reported in **19–21 of 21 frames**, pinned at y 0.05–0.08 with confidence 0.13–0.45.
- In **9080634**, the wrists are at y 0.02–0.10 at 2.48–3.16, then drop to confidence 0 (left at 2.88, right at 3.36). Over the straight-arm phase, confidence is 0 in 47–54 of 72 frames.
- Pinned wrists sit lower than where they really are. Compared with the loose crop where the hands are visible, they read 0.03–0.38 of the frame height too low (0.55 in one case).
- **Confidence is never between 0 and 0.10.** Vision zeroes anything below about 0.10.

**Elbows.**
- In the tight crops they stay at y 0.10–0.21 (minimum 0.10–0.13). Their positions agree with the loose crop to within 0.03 of the frame height.
- Confidence falls to 0.15–0.27. In the 9080634 bent phase the left elbow is at 0 in 63/75 frames and the right in 3/72 (straight phase).
- At low confidence an elbow can jump by up to 1.5 fh between consecutive frames. For example, in 8926991 at 10.61 → 10.68 s the left elbow went from 0.36 fh above the nose to 1.13 fh below it.

**Whole body.** It was never lost in 8926991. In 9080634 (tight crop), **no body was returned in 14/72 frames** of the straight-arm phase (first at 3.76 s) and in 7/75 of the bent phase. The order of loss is: wrists, then elbow confidence or one elbow, then sometimes the whole observation. The face was found in 100% of frames.

**Nose, ears and shoulders.**
- Nose: confidence 0.75–0.84 whenever a body exists.
- leftEar in 8926991 drops to 15–57% detection during the reaches, because she turns her head left (yaw +25…+33) under the raised arm.
- Shoulder confidence falls from about 0.6 with arms down to 0.27–0.33 (8926991). In 9080634 it falls to 0.11–0.15 in the tight crop, with only 37–40% detected in the bent phase, and to 0.28–0.40 in the loose crop.
- The shoulder keypoints move inward: shoulder width is 1.44–1.68 fh overhead, against 1.6–1.9 fh otherwise.

**Elbows relative to the nose at the top of the reach** (confidence ≥ 0.3 where available; dx positive is the subject's left, dy negative is above the nose):

| Clip | Reach | Left elbow dx | Left elbow dy | Right elbow dx | Right elbow dy |
|---|---|---|---|---|---|
| 9080634 (loose, clear view) | straight | +1.05 | −0.61 | −0.87 | −0.78 |
| 9080634 (loose, clear view) | bent | +1.17 | −0.78 | −1.00 | −0.70 |
| 8926991 (loose) | #1 | +0.92 | −0.57 | −1.58 | −0.65 |
| 8926991 (loose) | #2 | +0.81 | −1.09 | −0.91 | −1.40 |
| 9080634 (tight) | straight | +1.11 | −0.57 | −0.89 | −0.82 |

The tight crops agree with these where the elbows are confident.

Relative to their own shoulder, the elbows sit −0.2 to +0.35 SW outward (almost straight above) and 1.1–2.5 fh above it.

**Summary.** When the hands leave the top of the frame, Vision either keeps reporting the wrists pinned to the top edge (y ≤ 0.08, confidence 0.1–0.45) or zeroes them. Which one happens depended on the clip. So a check should accept "wrist at the top edge *or* missing, with the elbows above the nose", rather than wait for the wrists to vanish.

Elbows stay in frame near the top (y about 0.1–0.2), about 0.8–1.6 fh to each side of the nose and 0.45–1.4 fh above it (typically 0.6–0.8). Their confidence is low (0.15–0.3) and they can jump by about 1 fh at that confidence, so smooth them or take a median.

Nose and ears stay detected. Shoulders stay detected but at low confidence. In the tightest framing the whole body is dropped in 10–20% of frames, so the check needs some tolerance for missing frames.

### e. Hands behind head, and cross-body

**Hands behind head, elbows wide.**

*Wrists:*
- 9080634, 0–1.8 s: left wrist 0% detected; right wrist 15% (tight) or 96% at confidence 0.17 (loose), placed near ear level, which is a guess.
- 8926991, 8.25–9.4 s: the hands show above the head. Left wrist 100% at confidence 0.34 (y 0.19); right wrist 59% at confidence 0.12.

*Elbows (dx, dy in fh relative to the nose; outward distance in SW):*

| Clip | Left elbow dx | Left elbow dy | Right elbow dx | Right elbow dy | Outward from own shoulder | Above own shoulder | Elbow confidence |
|---|---|---|---|---|---|---|---|
| 9080634 | +1.62 | −0.31 | −1.65…−1.72 | −0.42…−0.58 | 0.46–0.58 SW | 1.1–1.2 fh | left 0.42–0.59, right mostly < 0.3 (37–41% detected) |
| 8926991 | +2.1…+2.3 | −0.45…−0.68 | −1.2…−1.8 | −0.17…−0.34 | 0.3–0.6 SW | 0.9–1.3 fh | – |

In 8926991 the head is turned, which makes the elbows asymmetric.

*Other poses:*
- Forearms resting on the head (9080634, 13.5–16.2): elbows ±1.25–1.31 fh beside the nose and 0.65–0.70 fh above it. Wrists confidence 0.16–0.53.
- Hands on head or forehead (8926991, 3.5–4.2): elbows ±2.6–3.0 fh wide, at nose level or below (dy +0.15…+0.43). The hands over the face shrink the face box to 0.139, against about 0.18 normally, which inflates every fh-normalised number.

*Labels:* leftElbow x > rightElbow x in 100% of frames (10/10, 16/16, 31/31, 40/40, 75/75). No swaps.

**Cross-body** (`cross_7900244`).

| Arm across | Seconds | Crossing hand x vs shoulder midpoint | Wrists detected (either label) |
|---|---|---|---|
| Right | 1–25 | +1.65 SW (beyond the opposite shoulder) | 96–99% |
| Left | 31–51 | −1.58 SW | 96–99% |

*Labels:*
- Wrist labels are **correct in only 121/332 frames (36%)** with the right arm across and **78/281 (28%)** with the left. The label follows the side of the image the hand is on, not the arm it belongs to.
- In 169/332 and 97/281 frames, *both* wrist labels sit on the crossing hand.
- The crossing arm's elbow is labelled correctly (as the higher elbow) in only 24% (right arm across) and 8% (left arm across) of frames.
- Labels flip in runs of several seconds. Per second with the right arm across: 4–8 s mostly correct; 9–13 s and 20–24 s all wrong.
- Shoulders (100%) and ears (100%) never swap.
- The elbow keypoints (either label) sit between 0.2 fh above and 0.5 fh below the shoulder line. Shoulder width shrinks to 1.24–1.40 fh, against 1.87 with arms down.

**Summary.** With hands behind the head, the wrists are usually hidden or low confidence. The reliable signal is two elbows 1.6–2.3 fh to each side of the nose and above it (0.3–0.7 fh), i.e. about half a shoulder width outside each shoulder and about 1 fh above it, with no left/right confusion.

For the cross-body stretch, don't use wrist or elbow *labels*. Vision names the crossing hand after the side of the image it is on two-thirds of the time, and often puts both wrist labels on it. Instead, test for "any wrist (either label) more than about 1 SW past the shoulder midpoint on the side opposite the arm being stretched". Shoulder labels are stable enough to define that side.

### f. Jitter while still

Frame-to-frame |Δy| at about 15 fps, in fh, given as median / p90, plus the standard deviation of the residual after subtracting a 1 s running median:

| Window | Nose y | Left shoulder y | Right shoulder y | Shoulder-mid y | Face-box top y | Roll / yaw / pitch, median \|Δ\| (p90) in degrees |
|---|---|---|---|---|---|---|
| demo 0.5–9 (typing; shoulder confidence 0.6–0.7) | 0.005 / 0.015, SD 0.010 | 0.004 / 0.013 | 0.004 / 0.012 | 0.004 / 0.010, SD 0.009 | 0.009 / 0.026 | 0.7 (1.8) / 0.5 (1.7) / 1.1 (2.9) |
| shrug 0–1.6 (hands in lap; confidence 0.4–0.5) | 0.003 / 0.010 | 0.010 / 0.033 | 0.012 / 0.032 | 0.007 / 0.028, SD 0.025 | 0.007 / 0.021 | 0.5 (2.3) / 0.9 (5.6) / 0.7 (1.9) |
| shrug 5.6–7.6 | 0.002 / 0.016 | 0.004 / 0.027 | 0.007 / 0.026 | 0.005 / 0.032, SD 0.010 | 0.008 / 0.019 | 0.35 (0.8) / 1.2 (2.7) / 0.5 (1.9) |
| shrug 13.6–17.2 | 0.004 / 0.017 | 0.010 / 0.051 | 0.005 / 0.041 | 0.006 / 0.024, SD 0.016 | 0.008 / 0.018 | 0.5 (2.4) / 0.8 (2.7) / 0.8 (2.1) |
| cross 5–20 (arm held across, covering the left shoulder) | 0.004 / 0.011 | **0.011 / 0.090, SD 0.071** | 0.005 / 0.020 | 0.007 / 0.053 | 0.007 / 0.017 | 0.5 (1.2) / 0.5 (1.6) / 0.7 (2.2) |

**Summary.** While still:
- Nose y moves 0.002–0.005 fh per frame (p90 about 0.01–0.017). That is about 0.3–0.6 px at a 480 px frame height and a face of about 100–125 px.
- A single shoulder's y is 2–3× noisier (median 0.004–0.012, p90 0.012–0.05), and much worse when an arm overlaps the shoulder (p90 0.09, SD 0.07).
- Averaging the two shoulders roughly halves the shoulder noise.
- The face-box top is noisier than the nose (p90 about 0.02–0.026).
- Roll and yaw wobble about 0.5–1° per frame (p90 1–2.5°, yaw up to 5.6° once).

Noise is lower with higher-confidence shoulders: about 0.6 in the demo clip against about 0.4 in the shrug clip. Thresholds of about 0.05 fh on a smoothed shoulder signal and about 3–5° on roll or yaw clear the still-frame noise. Note, though, that 0.05 fh is already larger than everything the gesture shrugs produced.

## 4. Other behaviour that matters for the checks

1. **A missing joint comes back as confidence exactly 0 at location (0, 0) in top-left coordinates**, the image's top-left corner. In Vision's own coordinates that is (0, 1), which the y-flip moves to (0, 0). Every nonzero confidence was ≥ 0.100. An ungated "wrist above nose" or "elbow above shoulder" test would therefore read a missing joint as raised. Always gate on confidence > 0, or ≥ 0.1.
2. **Body pose needs some torso in view.** If the frame is cut at the upper chest, Vision returns no body:
   - 6967424: 0/394 frames, at native resolution too. Padding the frame to show the person smaller recovered only 29%.
   - 8926991 loose crop while leaning forward: 26% of frames.
   - 9080634 at the desk: 38–49%.

   The face box is still found in all of these. Neck moves in a tight frame should therefore rely on the face roll and yaw.
3. **The face box is a moving unit.** It shrinks when the hands cover part of the face (0.139 against 0.18) and when the head tips back: in 8926991 at 10.6–11.2 s, looking up, it fell to 0.044–0.048 of the source frame height, against about 0.062 a second earlier. Taking a median of face height over a calm window before the move is safer than using the per-frame value.
4. **Shoulder width relative to face height depends on the pose:** 1.24–1.40 fh with an arm across, 1.44–1.68 overhead, 1.6–1.9 neutral.
5. **Body-pose left/right is anatomical, as for a subject facing the camera:** `left*` was at larger x in 100% of frames for ears and shoulders. `VNDetectFaceLandmarksRequest` uses the *opposite* naming (`leftEye` at smaller x in 394/394 frames). The app does not use landmarks; this only matters if it ever does.
6. **Frame rate.** All measurements are at about 15 fps; the app runs at 10 Hz. The per-frame noise figures should carry over, and jumps per sample will be slightly larger for real motion.

## 5. Files

- Report: `clips-report.md` (this file).
- CSVs in the same folder: `neck_6967424.csv`, `neckroll_7900247.csv`, `shrug_10149021.csv`, `reach_8926991_cam.csv`, `reach_8926991_loose.csv`, `reach_9080634_cam.csv`, `reach_9080634_loose.csv`, `cross_7900244.csv`, `demo_camera.csv`.
- Analysis outputs: `analysis_signs.txt`, `analysis_moves.txt`, `analysis_extra.txt`, `analysis_elbows.txt`, `analysis_cross_swaps.txt`, `analysis_ears.txt`, `analysis_segments.txt`, `analysis_shrug_phases.txt`, `analysis_yaw_examples.txt`.
- Clips: `clips/`. Scripts: `tools/` (`runs.txt` lists every crop). Contact sheets and keypoint overlays: `frames/`.
