# Apple Vision for body pose, not MediaPipe

The browser prototype used MediaPipe Pose Landmarker, and the pitch deck promised a Tauri tray app at the finale. The user chose a native Mac app instead, so pose comes from Apple Vision's `VNDetectHumanBodyPoseRequest`. It ships with macOS, which means no model download, no third-party code and nothing that could touch the network, and it costs about 7 ms per frame on an M4 (`docs/spike-vision.md`).

## Consequences

- Vision's confidences run lower than MediaPipe's visibility. The 0.6 and 0.5 gates become 0.4 and 0.3, chosen from the spike's observed distribution.
- Vision often misses the far ear on a side-on camera, and a missing joint sits at the frame edge. `earY` therefore uses the one confident ear when only one is found. Without that fallback, the lean-in segment doesn't reliably read as drift.
- Windows is out of scope for this build.
