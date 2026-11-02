# Unturtle prototype

A browser prototype of Unturtle: webcam posture drift against your own baseline, an adaptive prompt ladder, and a break you confirm. Pose estimation runs locally with MediaPipe Pose Landmarker. Frames are never saved or uploaded.

## Run it

```bash
cd 4_Prototype
python3 -m http.server 8791
```

Open one of these in Chrome:

| URL | What it does |
|---|---|
| `http://localhost:8791/` | Uses your webcam in real time |
| `http://localhost:8791/?speed=30` | Webcam, with the policy clock sped up 30× so prompts arrive within a minute |
| `http://localhost:8791/?src=assets/demo-camera.mp4&speed=30&calspeed=4&demo=1` | The scripted demo used in the video: a stock clip (Pexels 7279471) stands in for the webcam and a visible cursor clicks the real buttons |

Everything the app needs (model, wasm, fonts) is in this folder, so the network counter in the status bar stays at 0 once the camera is on.

## Modules

| File | Spec modules |
|---|---|
| `src/pose.js` | PoseEstimator, plus the four features: head height, head–torso line, shoulder tilt, confidence |
| `src/detector.js` | BaselineCalibrator, DriftDetector (smoothing, alert line −12% held 90 s, all-clear under −6%, confidence gating) |
| `src/policy.js` | InterventionPolicy: rule-based ladder, cooldowns, adapts to dismissals, logs a reason for every decision |
| `src/main.js` | CameraManager, BreakFlow, SafetyController (pause, meeting mode, quit), Dashboard, PrivacyStore |
| `src/demo.js` | Scripted demo driver; loads only with `?demo=1` |

The thresholds are starting points for the pilot, not clinical values. Unturtle is a work-habit aid, not a medical device.
