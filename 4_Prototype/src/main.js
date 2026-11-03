// Unturtle prototype: CameraManager, BreakFlow, SafetyController, Dashboard
// and PrivacyStore wiring. Pose, drift and policy live in their own modules.
import { createPoseEstimator, features, L } from "./pose.js";
import { BaselineCalibrator, DriftDetector } from "./detector.js";
import { InterventionPolicy, fmt } from "./policy.js";

const $ = (s) => document.querySelector(s);
const qs = new URLSearchParams(location.search);
const SRC = qs.get("src");                       // optional video file used as the camera feed
const SPEED = Number(qs.get("speed") || 1);      // demo time compression while monitoring
const CAL_SPEED = Number(qs.get("calspeed") || 1);

const U = (window.unturtle = {
  mode: "consent", // consent | calibrating | monitoring | paused | break | off
  sim: 0, speed: 1, held: false, frames: 0, net: 0,
  det: null, policy: new InterventionPolicy(), cal: new BaselineCalibrator(20),
  feat: null, lms: null, history: [], camNote: "", loop: null, brk: null,
});

// ---------- PrivacyStore: minimal event summaries, local only ----------
const store = {
  key: "unturtle.events",
  enabled: true,
  events: (() => { try { return JSON.parse(localStorage.getItem("unturtle.events")) || []; } catch { return []; } })(),
  add(level, action) {
    if (!this.enabled) return;
    const bucket = fmt(Math.floor(U.sim / 300) * 300); // 5-minute bucket, not an exact time
    this.events.push({ bucket, level, action });
    try { localStorage.setItem(this.key, JSON.stringify(this.events)); } catch {}
  },
  clear() { this.events = []; try { localStorage.removeItem(this.key); } catch {} },
};
const counts = { prompts: 0, breaks: 0, snoozed: 0, dismissed: 0, wrong: 0 };

// ---------- network watch: proves nothing leaves after the camera starts ----------
let netBase = null;
performance.setResourceTimingBufferSize(10000); // the default 250 would stop the count
const netCount = () => performance.getEntriesByType("resource").length;
function updateNet() { if (netBase != null) { U.net = netCount() - netBase; $("#pNet").textContent = U.net; } }

// ---------- CameraManager ----------
const video = $("#video");
let stream = null;
async function startCamera() {
  if (SRC) {
    if (!video.src) {
      const res = await fetch(SRC); // load the clip fully before monitoring starts
      if (!res.ok) throw new Error(`clip ${res.status}`);
      video.src = URL.createObjectURL(await res.blob());
      await new Promise((r, j) => {
        video.onloadeddata = r;
        video.onerror = () => { video.removeAttribute("src"); j(new Error("clip unreadable")); };
      });
    }
    U.camNote = U.camNote || "stock clip used as the webcam feed";
  } else {
    stream = await navigator.mediaDevices.getUserMedia({ video: { width: 1280, height: 720 }, audio: false });
    video.srcObject = stream;
    U.camNote = "webcam";
  }
  await video.play();
}
function stopCamera() {
  video.pause();
  if (stream) { stream.getTracks().forEach((t) => t.stop()); stream = null; }
}

// ---------- status + controls (SafetyController) ----------
function setStatus() {
  const st = $("#status");
  st.className = "status";
  let txt = "Camera off";
  if (U.mode === "calibrating") { st.classList.add("on"); txt = "Monitoring on · calibrating"; }
  else if (U.mode === "monitoring" || U.mode === "break") {
    st.classList.add(U.held ? "held" : "on");
    txt = U.held ? "Meeting mode · prompts held" : U.mode === "break" ? "Monitoring on · break" : "Monitoring on";
  } else if (U.mode === "paused") { st.classList.add("held"); txt = "Paused · camera not read"; }
  $("#statusText").textContent = txt;
  const live = U.mode !== "consent" && U.mode !== "off";
  for (const id of ["#btnPause", "#btnMeeting", "#btnRecal", "#btnToday", "#btnQuit"]) $(id).disabled = !live;
  if (U.mode === "off") $("#btnPause").disabled = false; // the way back after "Not now" or Quit
  $("#btnPause").textContent = U.mode === "paused" ? "Resume" : U.mode === "off" ? "Turn on camera" : "Pause";
  $("#btnMeeting").setAttribute("aria-pressed", String(U.held));
  $("#timing").textContent = U.speed > 1 ? `Demo timing ×${U.speed} · 1 s here = ${U.speed} s of real use` : "Real time";
}

$("#btnConsent").onclick = async () => {
  $("#consent").hidden = true;
  actx ??= new AudioContext(); // made inside the click, so the chime is allowed to play later
  try { await startCamera(); }
  catch {
    $("#consent").hidden = false;
    toast("Couldn't open the camera. Check the browser's camera permission.");
    return;
  }
  netBase ??= netCount();
  beginCalibration();
};
$("#btnNoCam").onclick = () => { $("#consent").hidden = true; U.mode = "off"; setStatus(); };
$("#btnPause").onclick = async () => {
  if (U.mode === "off") { $("#consent").hidden = false; return; }
  if (U.mode === "paused") {
    U.mode = U._before || "monitoring"; await startCamera(); U.resetPose?.();
    $("#breaking").hidden = U.mode !== "break";
  } else { U._before = U.mode; U.mode = "paused"; stopCamera(); $("#breaking").hidden = true; }
  setStatus();
};
$("#btnMeeting").onclick = () => {
  U.held = !U.held;
  if (U.held) { hidePrompts(); U.policy.level = 0; U.policy.note(U.sim, "Meeting mode on → every prompt held.", true); }
  else U.policy.note(U.sim, "Meeting mode off.");
  setStatus();
};
$("#btnRecal").onclick = async () => {
  if (U.mode === "paused") { await startCamera(); U.resetPose?.(); }
  beginCalibration();
};
$("#btnQuit").onclick = () => {
  stopCamera(); hidePrompts(); $("#breaking").hidden = true; U.brk = null;
  U.mode = "off"; U.policy.note(U.sim, "Quit. Camera released."); setStatus();
};

function beginCalibration() {
  U.mode = "calibrating"; U.speed = CAL_SPEED; U.cal.reset(); hidePrompts();
  $("#breaking").hidden = true; U.brk = null; U.policy.level = 0; shownLevel = 0;
  $("#calib").hidden = false; setStatus();
}
function finishCalibration() {
  const b = U.cal.baseline();
  $("#calib").hidden = true;
  if (!b) { toast("Couldn't see you clearly. Try more light or move the laptop back."); beginCalibration(); return; }
  U.det = new DriftDetector(b);
  U.mode = "monitoring"; U.speed = SPEED;
  U.policy.note(U.sim, `Baseline set from ${b.n} steady samples. Yours, not "ideal".`, true);
  setStatus();
}

// ---------- prompts ----------
function hidePrompts() { $("#nudge").hidden = true; $("#nudge").classList.remove("chime"); $("#edge").classList.remove("on"); $("#breakCard").hidden = true; }
let shownLevel = 0;
function render(level) {
  if (level === shownLevel) return;
  shownLevel = level;
  if (level === 0) hidePrompts();
  if (level === 1) {
    hidePrompts(); $("#nudge").hidden = false; $("#edge").classList.add("on");
    $("#nudgeSub").textContent = "Sit back when you get a second.";
    announce(`${$("#nudgeTitle").textContent}. ${$("#nudgeSub").textContent}`);
    counts.prompts++; store.add(1, "shown");
  }
  if (level === 2) {
    $("#nudge").hidden = false; $("#nudge").classList.add("chime"); $("#edge").classList.add("on");
    $("#nudgeSub").textContent = "Still drifting. One chime, that's all.";
    announce($("#nudgeSub").textContent);
    chime(); counts.prompts++; store.add(2, "shown");
  }
  if (level === 3) {
    hidePrompts(); $("#breakCard").hidden = false;
    $("#whyText").hidden = true; $("#btnWhy").setAttribute("aria-expanded", "false");
    $("#whyText").textContent = U.policy.reason;
    announce($("#breakTitle").textContent);
    counts.prompts++; store.add(3, "shown");
  }
  renderLadder();
}
function renderLadder() {
  const lv = U.policy.level;
  document.querySelectorAll("#ladder li").forEach((li) => {
    const n = Number(li.dataset.l);
    li.className = n === lv ? (n === 0 || n === 4 ? "on calm" : "on") : "";
  });
}

$("#nudgeDismiss").onclick = () => { U.policy.respond("dismiss-nudge", U.sim); counts.dismissed++; store.add(shownLevel, "dismissed"); render(0); };
$("#nudgeWrong").onclick = () => { U.det.markFalseAlert(); U.policy.respond("false-alert", U.sim); counts.wrong++; store.add(shownLevel, "marked wrong"); render(0); };
$("#btnWhy").onclick = () => { const open = $("#whyText").hidden; $("#whyText").hidden = !open; $("#btnWhy").setAttribute("aria-expanded", String(open)); };
$("#btnLater").onclick = () => { U.policy.respond("later", U.sim); counts.snoozed++; store.add(3, "snoozed"); render(0); };
$("#btnBreakDismiss").onclick = () => { U.policy.respond("dismiss-break", U.sim); counts.dismissed++; store.add(3, "dismissed"); render(0); };

// ---------- BreakFlow ----------
$("#btnStartBreak").onclick = () => {
  U.policy.respond("start-break", U.sim); store.add(3, "accepted");
  hidePrompts(); shownLevel = 4; renderLadder();
  U.mode = "break"; U.det.stood = false;
  U.brk = { left: 120, stood: false, away: false, back: false };
  for (const id of ["#sigStood", "#sigAway", "#sigBack"]) $(id).classList.remove("done");
  $("#breakingTitle").textContent = "Break";
  $("#breaking").hidden = false; setStatus();
  $("#btnTookBreak").focus(); // the button that started the break has just been hidden
};
function endBreak(took) {
  if (U.mode !== "break") return; // paused, quit or already ended
  $("#breaking").hidden = true;
  U.policy.respond(took ? "break-done" : "break-skipped", U.sim);
  if (took) { counts.breaks++; store.add(4, "confirmed by you"); toast("Nice. Back to it."); }
  else store.add(4, "skipped");
  U.det = new DriftDetector(U.det.base, { trigger: U.det.trigger }); // keep a raised alert line
  U.mode = "monitoring"; U.brk = null; shownLevel = 0; renderLadder(); setStatus();
}
$("#btnTookBreak").onclick = () => endBreak(true);
$("#btnSkipBreak").onclick = () => endBreak(false);
// Enter confirms the break, unless it's meant for a focused control or the Today sheet.
document.addEventListener("keydown", (e) => {
  if (U.mode !== "break" || e.key !== "Enter" || !$("#today").hidden) return;
  if (e.target.closest?.("button, input, select, textarea, a")) return;
  endBreak(true);
});
function tickBreak(dtSim) {
  const b = U.brk; const d = U.det;
  b.left = Math.max(0, b.left - dtSim);
  $("#breakTime").textContent = `${Math.floor(b.left / 60)}:${String(Math.floor(b.left % 60)).padStart(2, "0")}`;
  if (!b.stood && d.stood) { b.stood = true; $("#sigStood").classList.add("done"); U.policy.note(U.sim, "Movement signal: shoulders rose above seated height."); }
  if (!b.away && d.state === "away") { b.away = true; $("#sigAway").classList.add("done"); U.policy.note(U.sim, "Movement signal: no seated pose in frame."); }
  if (b.away && !b.back && (d.state === "ok" || d.state === "drift")) {
    b.back = true; $("#sigBack").classList.add("done");
    U.policy.note(U.sim, "Seated pose is back. Asking you, not assuming.", true);
    $("#breakingTitle").textContent = "Welcome back. Take one?";
  }
}

// ---------- Dashboard ----------
$("#btnToday").onclick = () => {
  $("#sPrompts").textContent = counts.prompts; $("#sBreaks").textContent = counts.breaks;
  $("#sSnoozed").textContent = counts.snoozed; $("#sDismissed").textContent = counts.dismissed; $("#sFalse").textContent = counts.wrong;
  $("#events").innerHTML = store.events.slice(-7).map((e) => `<li><span>${e.bucket}</span><span>level ${e.level}</span><span>${e.action}</span></li>`).join("")
    || "<li><span>—</span><span></span><span>History is off or empty</span></li>";
  $("#today").hidden = false;
};
$("#btnCloseToday").onclick = () => ($("#today").hidden = true);
$("#histToggle").onchange = (e) => { store.enabled = e.target.checked; };
$("#btnDelete").onclick = () => { store.clear(); $("#btnToday").onclick(); toast("History deleted from this laptop."); };

// ---------- helpers ----------
let toastTimer = 0;
function toast(msg) { const t = $("#toast"); t.textContent = msg; t.hidden = false; announce(msg); clearTimeout(toastTimer); toastTimer = setTimeout(() => (t.hidden = true), 2600); }
// One polite live region, always in the page, so screen readers hear every prompt.
function announce(msg) { const a = $("#announce"); a.textContent = ""; setTimeout(() => (a.textContent = msg), 50); }
let actx;
function chime() {
  try {
    actx = actx || new AudioContext();
    actx.resume();
    const now = actx.currentTime;
    [660, 880].forEach((f, i) => {
      const o = actx.createOscillator(), g = actx.createGain();
      o.frequency.value = f; o.type = "sine";
      g.gain.setValueAtTime(0, now + i * 0.18); g.gain.linearRampToValueAtTime(0.08, now + i * 0.18 + 0.03);
      g.gain.exponentialRampToValueAtTime(0.0001, now + i * 0.18 + 0.9);
      o.connect(g).connect(actx.destination); o.start(now + i * 0.18); o.stop(now + i * 0.18 + 1);
    });
  } catch {}
}
function addLog(e) {
  const li = document.createElement("li");
  if (e.hi) li.className = "hi";
  li.innerHTML = `<span class="t">${fmt(e.now)}</span>`;
  li.append(e.text);
  const log = $("#log"); log.prepend(li);
  while (log.children.length > 5) log.lastChild.remove();
}
U.policy.onLog = addLog;

// ---------- code on the mock screen ----------
$("#code").innerHTML = [
  `<span class="k">def</span> shoulder_width(lm):`,
  `    <span class="c"># distance between landmarks 11 and 12</span>`,
  `    <span class="k">return</span> math.dist(lm[11], lm[12])`,
  ``,
  `<span class="k">def</span> head_height(lm):`,
  `    sh_y = (lm[11].y + lm[12].y) / 2`,
  `    ear_y = (lm[7].y + lm[8].y) / 2`,
  `    <span class="k">return</span> (sh_y - ear_y) / shoulder_width(lm)`,
  ``,
  `<span class="k">def</span> summarise(samples):`,
  `    <span class="s">"""Median of steady samples only."""</span>`,
  `    steady = [s <span class="k">for</span> s <span class="k">in</span> samples <span class="k">if</span> s.vis > 0.6]`,
  `    <span class="k">return</span> statistics.median(steady)<span class="caret"></span>`,
].join("\n");

// ---------- drawing ----------
const cam = $("#camCanvas").getContext("2d");
const spark = $("#spark").getContext("2d");
const CW = 664, CH = 374;
function coverRect(vw, vh) {
  const s = Math.max(CW / vw, CH / vh);
  return { s, ox: (CW - vw * s) / 2, oy: (CH - vh * s) / 2, vw, vh };
}
const BONES = [[L.lEar, L.nose], [L.rEar, L.nose], [L.lSh, L.rSh], [L.lSh, L.lEl], [L.lEl, L.lWr], [L.rSh, L.rEl], [L.rEl, L.rWr]];
function drawCam() {
  const css = getComputedStyle(document.documentElement);
  const green = css.getPropertyValue("--skin").trim(), coral = css.getPropertyValue("--coral").trim();
  cam.fillStyle = "#111"; cam.fillRect(0, 0, CW, CH);
  if (U.mode === "paused" || U.mode === "off" || U.mode === "consent" || !video.videoWidth) return;
  const r = coverRect(video.videoWidth, video.videoHeight);
  cam.drawImage(video, r.ox, r.oy, r.vw * r.s, r.vh * r.s);
  const lm = U.lms; if (!lm) return;
  const P = (i) => [r.ox + lm[i].x * r.vw * r.s, r.oy + lm[i].y * r.vh * r.s];
  const drifting = U.det && U.det.state === "drift";
  const col = drifting ? coral : green;
  cam.lineWidth = 4; cam.lineCap = "round"; cam.strokeStyle = col;
  for (const [a, b] of BONES) { if (lm[a].visibility < .5 || lm[b].visibility < .5) continue; const p = P(a), q = P(b); cam.beginPath(); cam.moveTo(...p); cam.lineTo(...q); cam.stroke(); }
  cam.fillStyle = col;
  for (const i of [L.nose, L.lEar, L.rEar, L.lSh, L.rSh]) { if (lm[i].visibility < .5) continue; const p = P(i); cam.beginPath(); cam.arc(p[0], p[1], 5, 0, 7); cam.fill(); }
  // baseline ghost: where your ears sat during calibration vs now
  if (U.det && U.feat && U.feat.plausible) {
    const f = U.feat, b = U.det.base;
    const shMid = [(P(L.lSh)[0] + P(L.rSh)[0]) / 2, (P(L.lSh)[1] + P(L.rSh)[1]) / 2];
    const swPx = Math.hypot(P(L.lSh)[0] - P(L.rSh)[0], P(L.lSh)[1] - P(L.rSh)[1]);
    const yBase = shMid[1] - b.neck * swPx, yNow = shMid[1] - f.neck * swPx;
    const x = Math.max(P(L.lEar)[0], P(L.rEar)[0], P(L.nose)[0]) + 26;
    cam.setLineDash([6, 5]); cam.lineWidth = 2.5; cam.strokeStyle = "#fff";
    cam.beginPath(); cam.moveTo(x, yBase); cam.lineTo(x + 60, yBase); cam.stroke(); cam.setLineDash([]);
    cam.strokeStyle = col; cam.lineWidth = 3; cam.beginPath(); cam.moveTo(x, yNow); cam.lineTo(x + 60, yNow); cam.stroke();
    cam.font = "600 13px 'JetBrains Mono'"; cam.fillStyle = "#fff";
    cam.fillText("yours", x + 66, yBase + 4); cam.fillStyle = col; cam.fillText("now", x + 66, yNow + 4);
  }
}
function drawSpark() {
  const W = 664, H = 96, lo = -0.1, hi = 0.4;
  const y = (v) => H - ((Math.min(hi, Math.max(lo, v)) - lo) / (hi - lo)) * H;
  spark.clearRect(0, 0, W, H);
  spark.fillStyle = "#EAE3D4"; spark.fillRect(0, 0, W, H);
  const trig = U.det ? U.det.trigger : 0.12;
  spark.setLineDash([6, 5]); spark.lineWidth = 2;
  spark.strokeStyle = "#E05A37"; spark.beginPath(); spark.moveTo(0, y(trig)); spark.lineTo(W, y(trig)); spark.stroke();
  spark.strokeStyle = "#2F7A55"; spark.beginPath(); spark.moveTo(0, y(0.06)); spark.lineTo(W, y(0.06)); spark.stroke();
  spark.setLineDash([]);
  const h = U.history; if (h.length < 2) return;
  spark.lineWidth = 3; spark.strokeStyle = "#1B241F"; spark.beginPath();
  h.forEach((v, i) => { const xx = W - (h.length - 1 - i) * (W / 240); if (v == null) return; i && h[i - 1] != null ? spark.lineTo(xx, y(v)) : spark.moveTo(xx, y(v)); });
  spark.stroke();
}
function renderSignal() {
  const d = U.det;
  const chip = $("#stateChip");
  if (U.mode === "calibrating") { $("#driftNum").textContent = "—"; chip.className = "chip"; chip.textContent = "learning your baseline"; return; }
  if (!d) return;
  const label = { ok: "fine", drift: "drifting", unsure: "not sure · no alert", away: "away from desk" }[d.state];
  chip.className = "chip " + (d.state === "drift" ? "drift" : d.state === "ok" ? "ok" : "unsure");
  chip.textContent = label;
  $("#driftNum").textContent = d.state === "ok" || d.state === "drift" ? `${d.d > 0 ? "−" : "+"}${Math.abs(Math.round(d.d * 100))}%` : "—";
  $("#confText").textContent = `confidence ${(d.conf || 0).toFixed(2)}`;
}

// ---------- main loop ----------
let lastReal = performance.now(), lastVT = -1, lastHist = 0, lastFrameAt = 0;
async function main() {
  const pose = await createPoseEstimator();
  $("#btnConsent").disabled = false; // only now, so loading the model never counts as network use
  setStatus();
  const frame = () => {
    const now = performance.now();
    const dtReal = Math.min(0.1, (now - lastReal) / 1000); lastReal = now;
    if (U.loop && video.currentTime >= U.loop[1]) video.currentTime = U.loop[0];
    const live = U.mode === "calibrating" || U.mode === "monitoring" || U.mode === "break";
    if (live) {
      const dtSim = dtReal * U.speed;
      U.sim += dtSim;
      let f = U.feat;
      const vt = video.currentTime;
      if (video.readyState >= 2 && vt !== lastVT) {
        lastVT = vt; lastFrameAt = now;
        const t0 = performance.now();
        U.lms = pose.detect(video);  // frame is read here and never kept
        const ms = performance.now() - t0; U.msAvg = U.msAvg ? U.msAvg * 0.98 + ms * 0.02 : ms;
        f = U.feat = features(U.lms, video.videoWidth / video.videoHeight);
        U.frames++; $("#pFrames").textContent = U.frames.toLocaleString("en-IN");
      } else if (now - lastFrameAt > 1000) {
        f = U.feat = U.lms = null; // the feed stopped or ended: no posture claim from an old frame
      }
      if (U.mode === "calibrating") {
        const done = U.cal.add(f, dtSim);
        $("#calFill").style.width = `${Math.min(100, (U.cal.t / U.cal.seconds) * 100)}%`;
        $("#calText").textContent = `${Math.min(20, Math.floor(U.cal.t))} / 20 s · steady samples ${U.cal.steady}`;
        if (done) finishCalibration();
      } else {
        U.det.update(f, dtSim, dtReal);
        if (U.mode === "break") tickBreak(dtSim);
        else render(U.policy.tick(U.sim, U.det, U.held, dtSim));
      }
      if (now - lastHist > 80) { lastHist = now; U.history.push(U.det && (U.det.state === "ok" || U.det.state === "drift") ? U.det.d : null); if (U.history.length > 240) U.history.shift(); }
    }
    updateNet();
    $("#clock").textContent = fmt(U.sim);
    $("#camLabel").textContent = U.mode === "paused" ? "paused · camera not read" : U.camNote || "camera off";
    drawCam(); drawSpark(); renderSignal(); renderLadder();
    requestAnimationFrame(frame);
  };
  requestAnimationFrame(frame);
  U.resetPose = () => pose.reset();
  U.ready = true;
  if (qs.get("demo")) import("./demo.js");
}
main();
