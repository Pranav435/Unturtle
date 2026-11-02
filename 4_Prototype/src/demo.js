// Scripted demo driver, loaded only with ?demo=1. It moves a visible cursor
// and clicks the real buttons; detection and policy run unmodified.
// The camera feed is a stock clip, so the driver also chooses which part of
// the clip plays and labels every jump on the camera tile.
const U = window.unturtle;
const $ = (s) => document.querySelector(s);
const video = $("#video");
const cur = $("#cursor");
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const waitFor = async (fn, ms = 60000) => { const t0 = performance.now(); while (!fn()) { if (performance.now() - t0 > ms) throw new Error("timeout " + fn); await sleep(50); } };
let cx = 1300, cy = 700;
cur.hidden = false; cur.style.transform = `translate(${cx}px, ${cy}px)`;

async function moveTo(el, dur = 700) {
  const r = el.getBoundingClientRect();
  const tx = r.left + r.width * 0.5, ty = r.top + r.height * 0.55;
  const x0 = cx, y0 = cy, t0 = performance.now();
  while (true) {
    const k = Math.min(1, (performance.now() - t0) / dur);
    const e = k < .5 ? 4 * k * k * k : 1 - Math.pow(-2 * k + 2, 3) / 2;
    cx = x0 + (tx - x0) * e; cy = y0 + (ty - y0) * e;
    cur.style.transform = `translate(${cx}px, ${cy}px)`;
    if (k >= 1) break;
    await sleep(16);
  }
}
async function click(sel, pause = 250) {
  const el = $(sel); await moveTo(el); await sleep(pause);
  cur.classList.add("press"); await sleep(110); cur.classList.remove("press");
  el.click(); await sleep(200);
}
const mark = (name) => { (window.__marks ||= []).push({ name, t: performance.now() }); console.log("MARK", name); };

(async () => {
  await waitFor(() => U.ready);
  mark("start");
  await sleep(1800);
  // the stock clip starts with her typing comfortably: use it to calibrate
  U.camNote = "stock clip (Pexels) used as the webcam feed";
  await click("#btnConsent", 600);
  mark("consent");
  video.currentTime = 0.3;
  await waitFor(() => U.mode === "monitoring");
  mark("calibrated");
  // after calibration let the clip run into the part where she leans in, and hold there
  U.loop = [11.2, 18.2];
  await waitFor(() => video.currentTime > 11.2);
  U.camNote = "stock clip · leaning-in section looped to stand in for minutes";
  await waitFor(() => U.policy.level === 1);
  mark("level1");
  await waitFor(() => U.policy.level === 2);
  mark("level2");
  await sleep(1400);
  await click("#nudgeDismiss");
  mark("dismissed");
  await waitFor(() => U.policy.level === 3);
  mark("level3");
  await sleep(1300);
  await click("#btnWhy");
  await sleep(3600);
  await click("#btnStartBreak");
  mark("break");
  U.loop = null;
  video.currentTime = 18.2;
  U.camNote = "stock clip · she stands up and leaves";
  await waitFor(() => U.det.state === "away");
  mark("away");
  await sleep(2600);
  U.camNote = "stock clip restarted · back at the desk";
  U.resetPose();
  video.currentTime = 0.3; video.play();
  U.loop = [0.3, 9.0];
  await waitFor(() => U.brk && U.brk.back);
  mark("back");
  await sleep(1600);
  await click("#btnTookBreak");
  mark("confirmed");
  await sleep(2400);
  await click("#btnMeeting");
  mark("meeting");
  await sleep(2400);
  await click("#btnMeeting");
  await sleep(900);
  await click("#btnToday");
  mark("today");
  await sleep(3200);
  await moveTo($("#btnDelete"));
  await sleep(1400);
  mark("end");
  window.__demoDone = true;
})().catch((e) => { console.error("DEMO", e); window.__demoError = String(e); });
