// BaselineCalibrator + DriftDetector.
// Starting heuristics for a prototype, not a validated clinical algorithm.

const median = (a) => { const s = [...a].sort((x, y) => x - y); return s[Math.floor(s.length / 2)]; };

export class BaselineCalibrator {
  constructor(seconds = 20) { this.seconds = seconds; this.reset(); }
  reset() { this.t = 0; this.samples = []; }
  add(f, dtSim) {
    this.t += dtSim;
    if (f && f.plausible && f.vis > 0.6) this.samples.push(f);
    return this.t >= this.seconds;
  }
  get steady() { return this.samples.length; }
  baseline() {
    if (this.samples.length < 10) return null;
    const pick = (k) => median(this.samples.map((s) => s[k]));
    return { neck: pick("neck"), nose: pick("nose"), shY: pick("shY"), tilt: pick("tilt"), n: this.samples.length };
  }
}

export class DriftDetector {
  constructor(baseline, cfg = {}) {
    this.base = baseline;
    this.trigger = cfg.trigger ?? 0.12;   // alert line: 12% below baseline
    this.recovery = cfg.recovery ?? 0.06; // hysteresis: all-clear only below 6%
    this.persist = cfg.persist ?? 90;     // seconds of drift before it counts
    this.clear = cfg.clear ?? 20;         // seconds below recovery to reset
    this.awayAfter = cfg.awayAfter ?? 25; // seconds without a seated pose
    this.d = 0; this.acc = 0; this.recAcc = 0; this.lost = 0;
    this.drifting = false; this.stood = false; this.state = "ok"; this.conf = 0;
  }
  update(f, dtSim, dtReal) {
    const ok = f && f.plausible && f.vis > 0.6;
    this.conf = f ? f.vis : 0;
    // Standing up: shoulders rise well above where they sat during calibration.
    if (f && f.vis > 0.5 && f.shY < this.base.shY - 0.08) this.stood = true;
    if (!ok) {
      // Unsure or gone: make no posture claim and pause escalation.
      this.lost += dtSim;
      this.state = this.lost > this.awayAfter ? "away" : "unsure";
      return this;
    }
    this.lost = 0;
    const raw = 1 - (f.neck / this.base.neck + f.nose / this.base.nose) / 2;
    const a = 1 - Math.exp(-dtReal / 0.45); // ~0.5 s smoothing on real frames
    this.d += (raw - this.d) * a;
    if (this.d > this.trigger) { this.acc += dtSim; this.recAcc = 0; }
    else this.acc = Math.max(0, this.acc - dtSim * 0.5);
    if (!this.drifting && this.acc >= this.persist) this.drifting = true;
    if (this.drifting) {
      if (this.d < this.recovery) { this.recAcc += dtSim; if (this.recAcc >= this.clear) { this.drifting = false; this.acc = 0; } }
      else this.recAcc = 0;
    }
    this.state = this.drifting ? "drift" : "ok";
    return this;
  }
  markFalseAlert() { this.trigger = Math.min(this.trigger + 0.02, 0.3); this.acc = 0; this.drifting = false; }
}
