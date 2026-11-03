// PoseEstimator: local MediaPipe inference. Nothing here touches the network
// after the model and wasm files have loaded from this folder.
import { FilesetResolver, PoseLandmarker } from "../vendor/vision_bundle.mjs";

export const L = { nose: 0, lEar: 7, rEar: 8, lSh: 11, rSh: 12, lEl: 13, rEl: 14, lWr: 15, rWr: 16 };

export async function createPoseEstimator() {
  const files = await FilesetResolver.forVisionTasks(new URL("../vendor/wasm", import.meta.url).href);
  const opts = (delegate) => ({
    baseOptions: { modelAssetPath: new URL("../vendor/pose_landmarker_full.task", import.meta.url).href, delegate },
    runningMode: "VIDEO",
    numPoses: 1,
    minPoseDetectionConfidence: 0.5,
    minTrackingConfidence: 0.5,
  });
  let delegate = "GPU", lm;
  const make = async () => {
    try { return await PoseLandmarker.createFromOptions(files, opts(delegate)); }
    catch { delegate = "CPU"; return await PoseLandmarker.createFromOptions(files, opts("CPU")); }
  };
  lm = await make();
  let lastTs = 0;
  return {
    // Fresh tracker after the feed restarts (camera reopened, clip restarted).
    // setOptions rebuilds the graph from the model already in memory, so it loads nothing.
    reset() { lm.setOptions({}); },
    detect(video) {
      const ts = Math.max(performance.now(), lastTs + 1);
      lastTs = ts;
      const res = lm.detectForVideo(video, ts);
      return res.landmarks?.[0] ?? null;
    },
  };
}

// A handful of rough geometric proxies. Distances are divided by shoulder
// width so moving closer to or further from the camera doesn't change them.
// x is multiplied by the frame's aspect (width / height), so x and y share
// one unit and a tilted shoulder line doesn't change the width.
export function features(lms, aspect = 1) {
  if (!lms) return null;
  const p = (i) => lms[i];
  const vis = Math.min(p(L.nose).visibility ?? 0, p(L.lSh).visibility ?? 0, p(L.rSh).visibility ?? 0,
    Math.max(p(L.lEar).visibility ?? 0, p(L.rEar).visibility ?? 0));
  const dx = (p(L.rSh).x - p(L.lSh).x) * aspect, dy = p(L.rSh).y - p(L.lSh).y;
  const sw = Math.hypot(dx, dy);
  const shY = (p(L.lSh).y + p(L.rSh).y) / 2;
  const earY = (p(L.lEar).y + p(L.rEar).y) / 2;
  const neck = (shY - earY) / Math.max(sw, 1e-3);          // head-to-shoulder height
  const nose = (shY - p(L.nose).y) / Math.max(sw, 1e-3);   // head/torso alignment proxy
  let tilt = Math.atan2(dy, dx) * 180 / Math.PI;
  if (tilt > 90) tilt -= 180; if (tilt < -90) tilt += 180;  // shoulder-line angle
  // Plausibility: a seated person in frame has the head above the shoulders.
  const plausible = sw > 0.04 && neck > 0.15 && neck < 2.5 && nose > 0.05 && shY < 0.97;
  return { neck, nose, tilt, sw, shY, vis, plausible };
}
