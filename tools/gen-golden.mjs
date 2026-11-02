// Feeds 4 deterministic scenarios into the original JS detector and policy and writes
// golden-N.jsonl. One line per 30 Hz tick, at speed 30 (dtSim = 1 sim second per tick).
// Line: {t, raw, act?, d, state, drifting, level, log?}
//   t     sim seconds after the tick; raw = the drift the feature stream carries on that tick
//   act   the response performed at the end of that tick (after policy.tick)
//   log   texts noted during that tick (policy.tick and the action)
// Mirrors Session: the "Baseline loaded from this Mac" note is NOT written here;
// the Swift test skips it. No policy.tick during a break; a new DriftDetector after one;
// det.markFalseAlert() before respond("false-alert").
import { writeFileSync, mkdirSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { dirname, join } from "node:path";
import { DriftDetector } from "./js/detector.mjs";
import { InterventionPolicy } from "./js/policy.mjs";

export const BASE = { neck: 0.8, nose: 0.65, shY: 0.7, tilt: 1.5, n: 600 };
const DT_REAL = 1 / 30, SPEED = 30;
const out = join(dirname(fileURLToPath(import.meta.url)), "../Packages/UnturtleCore/Tests/UnturtleCoreTests/Fixtures");
mkdirSync(out, { recursive: true });

const feat = (raw) => ({ neck: BASE.neck * (1 - raw), nose: BASE.nose * (1 - raw), tilt: 1.5, sw: 0.3, shY: 0.7, vis: 0.95, plausible: true });

// rawAt(tick, ctx) -> drift; onTick(ctx) -> action name | undefined; stop(ctx) -> bool
function run(file, { sound = true, rawAt, onTick, stop }) {
  const pol = new InterventionPolicy({ sound });
  let det = new DriftDetector(BASE);
  let mode = "monitoring";
  let sim = 0, tick = 0, notes = [];
  pol.onLog = (e) => notes.push(e.text);
  const lines = [];
  while (true) {
    tick++;
    const dtSim = DT_REAL * SPEED;
    sim += dtSim;
    const raw = rawAt(tick, { sim, mode, pol, det });
    det.update(feat(raw), dtSim, DT_REAL);
    if (mode !== "break") pol.tick(sim, det, false);
    const act = onTick({ tick, sim, mode, pol, det });
    if (act === "dismiss-nudge") pol.respond(act, sim);
    else if (act === "false-alert") { det.markFalseAlert(); pol.respond(act, sim); }
    else if (act === "start-break") { pol.respond(act, sim); mode = "break"; det.stood = false; }
    else if (act === "break-done") { pol.respond(act, sim); det = new DriftDetector(det.base); mode = "monitoring"; }
    const line = { t: sim, raw, ...(act ? { act } : {}), d: det.d, state: det.state, drifting: det.drifting, level: pol.level };
    if (notes.length) line.log = notes;
    notes = [];
    lines.push(JSON.stringify(line));
    if (stop({ tick, sim, mode, pol, det })) break;
  }
  writeFileSync(join(out, file), lines.join("\n") + "\n");
  return lines.length;
}

const R = 0.16;
// 1: continuous drift, sound on, no responses. Ends shortly after the second level 1.
{
  let seenHidden = false, l1Count = 0, prev = 0, endAt = null;
  run("golden-1.jsonl", {
    rawAt: () => R,
    onTick: ({ pol, sim }) => {
      if (pol.level === 1 && prev !== 1) { l1Count++; if (l1Count === 2) endAt = sim + 10; }
      prev = pol.level; return undefined;
    },
    stop: ({ sim }) => endAt !== null && sim >= endAt,
  });
}
// 2: drift -> L1 -> dismiss-nudge -> cooldown -> L3 -> start-break -> break -> break-done.
{
  let dismissed = false, started = false, breakStart = 0, done = false, doneAt = 0, prev = 0;
  run("golden-2.jsonl", {
    rawAt: (tick, { mode, sim }) => (done ? 0 : R),
    onTick: ({ pol, sim, mode }) => {
      let act;
      if (!dismissed && pol.level === 1) { dismissed = true; act = "dismiss-nudge"; }
      else if (dismissed && !started && pol.level === 3) { started = true; breakStart = sim; act = "start-break"; }
      else if (started && !done && mode === "break" && sim - breakStart >= 240) { done = true; doneAt = sim; act = "break-done"; }
      return act;
    },
    stop: ({ sim }) => done && sim >= doneAt + 30,
  });
}
// 3: drift -> L1 -> false-alert -> continue a little.
{
  let fa = false, faAt = 0;
  run("golden-3.jsonl", {
    rawAt: () => R,
    onTick: ({ pol, sim }) => { if (!fa && pol.level === 1) { fa = true; faAt = sim; return "false-alert"; } },
    stop: ({ sim }) => fa && sim >= faAt + 60,
  });
}
// 4: sound off: L1 -> L3 after 2 minutes.
{
  let l3At = null;
  run("golden-4.jsonl", {
    sound: false,
    rawAt: () => R,
    onTick: ({ pol, sim }) => { if (l3At === null && pol.level === 3) l3At = sim; },
    stop: ({ sim }) => l3At !== null && sim >= l3At + 20,
  });
}
