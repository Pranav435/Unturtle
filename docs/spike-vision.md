# Vision spike output

Command (from `5_Mac_App`):

```
swift spike/vision_spike.swift ../4_Prototype/assets/demo-camera.mp4
```

Notes: every 2nd frame (309 analysed). A joint Vision does not return gets confidence 0 and position (x=0, y_topleft=1), so means over ears (`neck`) are polluted when one ear is missing; `neck1` is the single-ear variant. Inference timing is the last section (perform() only).

```
analysed 309 frames (every 2nd), last t=25.667

== rows every 0.5s ==
t      obs  nose  lSh   rSh   lEar  rEar  sw    shY   neck   neck1  noseF  vis   plaus
 0.00  1    0.894 0.609 0.739 0.793 0.000 0.181 0.410 1.862 1.461 1.321 0.609 true
 0.50  1    0.867 0.628 0.734 0.854 0.000 0.181 0.410 1.841 1.419 1.315 0.628 true
 1.00  1    0.867 0.613 0.736 0.778 0.000 0.179 0.423 1.880 1.405 1.222 0.613 true
 1.50  1    0.802 0.661 0.748 0.847 0.000 0.180 0.427 1.883 1.399 1.197 0.661 true
 2.00  1    0.829 0.655 0.741 0.818 0.000 0.179 0.424 1.875 1.383 1.171 0.655 true
 2.50  1    0.864 0.580 0.705 0.741 0.000 0.178 0.437 1.932 1.412 1.152 0.580 true
 3.00  1    0.861 0.618 0.701 0.804 0.000 0.176 0.444 1.974 1.424 1.161 0.618 true
 3.50  1    0.856 0.623 0.706 0.793 0.000 0.178 0.445 1.961 1.418 1.140 0.623 true
 4.00  1    0.861 0.622 0.705 0.784 0.000 0.179 0.443 1.945 1.411 1.141 0.622 true
 4.50  1    0.833 0.620 0.711 0.832 0.000 0.176 0.448 1.987 1.425 1.123 0.620 true
 5.00  1    0.821 0.638 0.721 0.825 0.000 0.175 0.445 1.987 1.427 1.123 0.638 true
 5.50  1    0.814 0.612 0.699 0.852 0.000 0.177 0.442 1.961 1.417 1.181 0.612 true
 6.00  1    0.833 0.577 0.710 0.821 0.000 0.178 0.436 1.928 1.404 1.153 0.577 true
 6.50  1    0.855 0.625 0.721 0.803 0.000 0.179 0.437 1.911 1.384 1.140 0.625 true
 7.00  1    0.815 0.630 0.748 0.866 0.000 0.184 0.428 1.836 1.351 1.135 0.630 true
 7.50  1    0.847 0.652 0.711 0.804 0.000 0.184 0.422 1.819 1.347 1.146 0.652 true
 8.00  1    0.845 0.623 0.728 0.861 0.000 0.185 0.422 1.812 1.346 1.183 0.623 true
 8.50  1    0.854 0.650 0.739 0.825 0.000 0.183 0.427 1.834 1.334 1.198 0.650 true
 9.00  1    0.835 0.623 0.718 0.788 0.000 0.184 0.429 1.818 1.303 1.224 0.623 true
 9.50  1    0.825 0.632 0.715 0.778 0.000 0.181 0.461 1.905 1.262 1.282 0.632 true
10.00  1    0.793 0.668 0.736 0.763 0.000 0.178 0.448 1.846 1.181 1.229 0.668 true
10.50  1    0.858 0.637 0.559 0.708 0.000 0.197 0.457 1.692 1.060 1.141 0.559 true
11.00  1    0.831 0.631 0.557 0.745 0.000 0.212 0.454 1.551 0.962 1.036 0.557 true
11.50  1    0.820 0.640 0.557 0.736 0.000 0.219 0.467 1.553 0.971 0.978 0.557 true
12.00  1    0.853 0.631 0.495 0.701 0.000 0.228 0.466 1.490 0.935 0.918 0.495 true
12.50  1    0.799 0.638 0.455 0.733 0.000 0.233 0.457 1.444 0.923 0.904 0.455 true
13.00  1    0.814 0.621 0.606 0.780 0.000 0.209 0.441 1.535 0.964 1.001 0.606 true
13.50  1    0.851 0.617 0.655 0.779 0.000 0.201 0.440 1.602 1.020 1.083 0.617 true
14.00  1    0.848 0.679 0.670 0.775 0.000 0.200 0.435 1.636 1.098 1.134 0.670 true
14.50  1    0.816 0.694 0.687 0.750 0.000 0.201 0.444 1.613 1.021 1.079 0.687 true
15.00  1    0.800 0.702 0.706 0.756 0.000 0.202 0.463 1.682 1.069 1.072 0.702 true
15.50  1    0.767 0.656 0.721 0.740 0.000 0.192 0.441 1.749 1.196 1.101 0.656 true
16.00  1    0.851 0.648 0.710 0.750 0.000 0.186 0.441 1.827 1.286 1.122 0.648 true
16.50  1    0.812 0.596 0.581 0.741 0.000 0.198 0.461 1.719 1.103 0.845 0.581 true
17.00  1    0.867 0.585 0.554 0.776 0.000 0.203 0.498 1.658 0.867 0.695 0.554 true
17.50  1    0.801 0.637 0.459 0.700 0.000 0.215 0.512 1.606 0.835 0.818 0.459 true
18.00  1    0.855 0.587 0.393 0.694 0.117 0.228 0.473 0.940 0.802 0.865 0.393 true
18.50  1    0.861 0.567 0.482 0.710 0.128 0.225 0.368 0.932 0.774 0.853 0.482 true
19.00  1    0.562 0.588 0.518 0.574 0.000 0.223 0.181 0.715 0.620 0.635 0.518 true
19.50  1    0.000 0.211 0.299 0.000 0.000 0.297 0.047 0.160 0.160 0.160 0.000 true
20.00  0    0.000 0.000 0.000 0.000 0.000 0.000 1.000 0.000 0.000 0.000 0.000 false
20.50  1    0.000 0.000 0.000 0.000 0.000 0.000 0.000 0.000 0.000 0.000 0.000 false
21.00  0    0.000 0.000 0.000 0.000 0.000 0.000 1.000 0.000 0.000 0.000 0.000 false
21.50  0    0.000 0.000 0.000 0.000 0.000 0.000 1.000 0.000 0.000 0.000 0.000 false
22.00  0    0.000 0.000 0.000 0.000 0.000 0.000 1.000 0.000 0.000 0.000 0.000 false
22.50  0    0.000 0.000 0.000 0.000 0.000 0.000 1.000 0.000 0.000 0.000 0.000 false
23.00  0    0.000 0.000 0.000 0.000 0.000 0.000 1.000 0.000 0.000 0.000 0.000 false
23.50  0    0.000 0.000 0.000 0.000 0.000 0.000 1.000 0.000 0.000 0.000 0.000 false
24.00  0    0.000 0.000 0.000 0.000 0.000 0.000 1.000 0.000 0.000 0.000 0.000 false
24.50  0    0.000 0.000 0.000 0.000 0.000 0.000 1.000 0.000 0.000 0.000 0.000 false
25.00  0    0.000 0.000 0.000 0.000 0.000 0.000 1.000 0.000 0.000 0.000 0.000 false
25.50  0    0.000 0.000 0.000 0.000 0.000 0.000 1.000 0.000 0.000 0.000 0.000 false

== distributions (min/p10/p25/p50/p75/max) ==
-- calib 0.3-9.0: n=104, plausible=1.000
  vis   0.574 0.600 0.612 0.620 0.640 0.667
  nose  0.787 0.807 0.821 0.837 0.859 0.892
  lEar  0.739 0.782 0.800 0.819 0.842 0.866
  rEar  0.000 0.000 0.000 0.000 0.000 0.000
  lSh   0.574 0.600 0.612 0.620 0.640 0.667
  rSh   0.672 0.695 0.705 0.719 0.735 0.748
  lEl   0.402 0.458 0.481 0.500 0.525 0.578
  rEl   0.487 0.567 0.583 0.612 0.638 0.719
  lWr   0.556 0.643 0.667 0.699 0.729 0.758
  rWr   0.220 0.293 0.327 0.352 0.392 0.496
-- lean 11.2-18.2: n=84, plausible=1.000
  vis   0.365 0.445 0.514 0.602 0.651 0.704
  nose  0.767 0.799 0.818 0.844 0.857 0.881
  lEar  0.596 0.702 0.730 0.751 0.777 0.833
  rEar  0.000 0.000 0.000 0.000 0.000 0.125
  lSh   0.557 0.592 0.610 0.634 0.662 0.730
  rSh   0.365 0.445 0.514 0.605 0.669 0.728
  lEl   0.324 0.419 0.491 0.533 0.584 0.640
  rEl   0.149 0.224 0.319 0.366 0.559 0.656
  lWr   0.000 0.000 0.000 0.147 0.317 0.703
  rWr   0.000 0.109 0.216 0.661 0.695 0.821
-- away 18.2-end: n=90, plausible=0.178
  vis   0.000 0.000 0.000 0.000 0.000 0.545
  nose  0.000 0.000 0.000 0.000 0.000 0.873
  lEar  0.000 0.000 0.000 0.000 0.000 0.736
  rEar  0.000 0.000 0.000 0.000 0.000 0.175
  lSh   0.000 0.000 0.000 0.000 0.000 0.613
  rSh   0.000 0.000 0.000 0.000 0.000 0.587
  lEl   0.000 0.000 0.000 0.000 0.354 0.629
  rEl   0.000 0.000 0.000 0.000 0.291 0.715
  lWr   0.000 0.000 0.000 0.000 0.558 0.721
  rWr   0.000 0.000 0.000 0.000 0.111 0.701

== per-gate drift ==

Gate 0.2: baseline samples=104
  baseline neck=1.904 nose=1.157 shY=0.435 tilt=-10.618
  lean: passed 84/84  drift mean=0.154 p25=0.083 p50=0.159 p75=0.215 frac>0.12=0.583
  away: pass gate+plausible 10/90 (0.111) mean drift of passing=0.400
  stood signal calib 0.3-9.0: 0.000 (0/104)
  stood signal lean 11.2-18.2: 0.000 (0/84)
  stood signal away 18.2-end: 0.067 (6/90)

Gate 0.3: baseline samples=104
  baseline neck=1.904 nose=1.157 shY=0.435 tilt=-10.618
  lean: passed 84/84  drift mean=0.154 p25=0.083 p50=0.159 p75=0.215 frac>0.12=0.583
  away: pass gate+plausible 10/90 (0.111) mean drift of passing=0.400
  stood signal calib 0.3-9.0: 0.000 (0/104)
  stood signal lean 11.2-18.2: 0.000 (0/84)
  stood signal away 18.2-end: 0.067 (6/90)

Gate 0.4: baseline samples=104
  baseline neck=1.904 nose=1.157 shY=0.435 tilt=-10.618
  lean: passed 80/84  drift mean=0.147 p25=0.081 p50=0.143 p75=0.212 frac>0.12=0.562
  away: pass gate+plausible 9/90 (0.100) mean drift of passing=0.400
  stood signal calib 0.3-9.0: 0.000 (0/104)
  stood signal lean 11.2-18.2: 0.000 (0/84)
  stood signal away 18.2-end: 0.056 (5/90)

Gate 0.5: baseline samples=104
  baseline neck=1.904 nose=1.157 shY=0.435 tilt=-10.618
  lean: passed 64/84  drift mean=0.128 p25=0.079 p50=0.108 p75=0.182 frac>0.12=0.453
  away: pass gate+plausible 2/90 (0.022) mean drift of passing=0.481
  stood signal calib 0.3-9.0: 0.000 (0/104)
  stood signal lean 11.2-18.2: 0.000 (0/84)
  stood signal away 18.2-end: 0.022 (2/90)

Gate 0.6: baseline samples=94
  baseline neck=1.888 nose=1.157 shY=0.429 tilt=-10.668
  lean: passed 43/84  drift mean=0.092 p25=0.062 p50=0.082 p75=0.107 frac>0.12=0.209
  away: pass gate+plausible 0/90 (0.000) mean drift of passing=  nan
  stood signal calib 0.3-9.0: 0.000 (0/104)
  stood signal lean 11.2-18.2: 0.000 (0/84)
  stood signal away 18.2-end: 0.000 (0/90)

== Vision perform() timing over 309 frames (ms) ==
avg=6.808 p50=6.714 p95=8.107 max=105.341
```

## Decision (architect, Opus, 14:53 IST)

**1. Confidence gates.** Vision's confidences sit lower than MediaPipe's visibility. In the calibration segment `vis` = min(nose, lSh, rSh, max(ears)) ranges 0.574–0.667 (p10 0.600), set by leftShoulder. While leaning in it falls to p10 0.445, p25 0.514, because rightShoulder drops to ~0.37–0.46.

| Prototype (MediaPipe) | Mac (Vision) | Why |
|---|---|---|
| `vis > 0.6` (steady sample, detector "ok") | **`GATE_STEADY = 0.4`** | Keeps 104/104 calibration frames and 80/84 lean frames (0.6 keeps 94 and 43). It still rejects 81/90 frames after 18.2 s. |
| `vis > 0.5` (stood) | **`GATE_STOOD = 0.3`** | Looser than steady, like the prototype. Fires on 6 frames as she rises at about 18.9–19.4 s (shY 0.37 → 0.05, vis about 0.5), and never in the calibration or lean segments. `stood` latches, so one frame is enough. |
| (new) single-ear fallback | **ear confidence `≥ GATE_STEADY` (0.4)** | rightEar is 0 on every seated frame. The spec'd mean of both ears then averages in a missing joint at y′ = 1 and inflates `neck` (1.90 against 1.40). If exactly one ear has confidence ≥ 0.4, `earY` uses that ear alone. |

**2. Does 11.2–18.2 s read as drift above 12%?** **Yes, with the single-ear fallback.** Baseline from 0.3–9.0 s: neck1 ≈ 1.40, nose ≈ 1.15. Raw drift per 0.5 s row over 11.5–18.0 s:

0.23, 0.27, 0.28, 0.22, 0.17, 0.12, 0.17, 0.15, 0.09, 0.05, 0.24, 0.39, 0.35, 0.34 (mean ≈ 0.22). 12 of 14 rows are above 0.12.

The only dip, 15.5–16.0 s, lasts about 1 s of clip. After 0.45 s smoothing it doesn't stay under the 0.06 all-clear line for 20 sim-s (0.67 s real at ×30), so `drifting` holds through the loop.

Without the fallback (the polluted two-ear mean), only 56% of frames clear 0.12, with a median of 0.14. That is too marginal, so the fallback is required, not optional.

**3. Does the clip after 18.2 s give implausible or no pose ("away")?** **Yes.** From 18.2 to 19.5 s she stands, and those frames are still plausible: 9 pass the 0.4 gate, which is also where `stood` fires. From about 19.5 s Vision returns a junk pose (vis 0) or no observation at all (obs 0 from 20.0 s to the end). The detector goes `unsure`, then `away` once `lost > 25` sim-s, about 0.83 s real at ×30, so around 20.8 s of clip. That leaves 2.6 s real before the DemoDirector seeks back to 0.3, well before the clip ends at 25.75 s.

**Cost.** `perform()` averages 7.1 ms per frame (p50 6.9, p95 8.2) on this M4 MacBook Air. The first call is a ~100–146 ms warm-up. The README's number must still come from the running app's Inside panel.
