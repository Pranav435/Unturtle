// InterventionPolicy: transparent rules, tuned by how the user responds.
// Every decision is written to the log with the reason, so "Why am I seeing
// this?" always has a plain answer.

const MIN = 60;

export class InterventionPolicy {
  constructor(cfg = {}) {
    this.sound = cfg.sound ?? true;
    this.level = 0;
    this.shownAt = 0;
    this.cooldownUntil = 0;
    this.snoozeUntil = 0;
    this.lastDismissAt = -Infinity;
    this.breakDismissals = 0;
    this.reason = "";
    this.log = [];
    this.onLog = () => {};
  }

  note(now, text, hi = false) { const e = { now, text, hi }; this.log.push(e); this.onLog(e); }

  // Called every frame with the detector's view of things.
  tick(now, det, held, dtSim = 0) {
    if (held) return this.level;
    if (det.state === "unsure" || det.state === "away") {
      this.shownAt += dtSim; // timers frozen: we only escalate on confident frames
      return this.level;
    }
    if (!det.drifting) {
      if (this.level === 3 && now - this.shownAt >= 6 * MIN) return this.hideBreakCard(now);
      if (this.level === 1 || this.level === 2) {
        this.note(now, "Back near your baseline. Nudge cleared on its own.");
        this.level = 0;
      }
      return this.level;
    }
    const pct = Math.round(det.d * 100);
    if (this.level === 0) {
      if (now < this.cooldownUntil || now < this.snoozeUntil) return 0;
      if (now - this.lastDismissAt < 60 * MIN) {
        this.reason = `You dismissed the nudge at ${fmt(this.lastDismissAt)}. Repeating it won't help, so this time it's a break instead of another reminder.`;
        this.note(now, "Drift again. Nudge was dismissed last time → offer a break instead.", true);
        return this.show(3, now);
      }
      this.reason = `Your head has been about ${pct}% lower than your own baseline for 1½ minutes.`;
      this.note(now, `Drift held 90 s (−${pct}%) → level 1, corner nudge.`, true);
      return this.show(1, now);
    }
    if (this.level === 1 && now - this.shownAt >= 2 * MIN) {
      if (this.sound) {
        this.note(now, "Nudge ignored 2 min → level 2, one soft chime.", true);
        return this.show(2, now);
      }
      this.note(now, "Nudge ignored 2 min, sound is off → suggest a break.", true);
      return this.show(3, now);
    }
    if (this.level === 2 && now - this.shownAt >= 2 * MIN) {
      this.reason = "You've stayed leaned in through a nudge and a chime.";
      this.note(now, "Still drifting after chime → level 3, suggest a break.", true);
      return this.show(3, now);
    }
    if (this.level === 3 && now - this.shownAt >= 6 * MIN) return this.hideBreakCard(now);
    return this.level;
  }

  show(level, now) { this.level = level; this.shownAt = now; return level; }

  hideBreakCard(now) {
    this.note(now, "Break card ignored 6 min → hide it, quiet for 10 min. No further escalation.");
    this.level = 0; this.cooldownUntil = now + 10 * MIN;
    return 0;
  }

  respond(action, now) {
    const lv = this.level;
    switch (action) {
      case "dismiss-nudge":
        this.lastDismissAt = now;
        this.cooldownUntil = now + 3 * MIN;
        this.note(now, `You dismissed level ${lv}. Quiet for 3 min; won't repeat the same nudge.`, true);
        this.level = 0; break;
      case "start-break":
        this.note(now, "Break accepted → level 4, break in progress.", true);
        this.level = 4; break;
      case "later":
        this.snoozeUntil = now + 20 * MIN;
        this.note(now, "Remind me later → nothing for 20 min.");
        this.level = 0; break;
      case "dismiss-break":
        this.breakDismissals += 1;
        this.cooldownUntil = now + (this.breakDismissals >= 2 ? 45 : 15) * MIN;
        this.note(now, this.breakDismissals >= 2
          ? "Break dismissed twice → backing off for 45 min. Prompts get rarer, not louder."
          : "Break dismissed → quiet for 15 min.");
        this.level = 0; break;
      case "break-done":
        this.cooldownUntil = now + 10 * MIN;
        this.lastDismissAt = -Infinity;
        this.note(now, "Break confirmed by you. Won't prompt again for 10 min.", true);
        this.level = 0; break;
      case "break-skipped":
        this.cooldownUntil = now + 10 * MIN;
        this.note(now, "Break skipped. Quiet for 10 min.");
        this.level = 0; break;
      case "false-alert":
        this.cooldownUntil = now + 5 * MIN;
        this.note(now, "Marked as wrong → alert line raised 2 points, on this laptop only.", true);
        this.level = 0; break;
    }
  }
}

export function fmt(simSeconds) {
  const start = 10 * 3600 + 40 * 60; // 10:40 when the demo session starts
  const t = Math.max(0, Math.floor(start + simSeconds));
  const h = Math.floor(t / 3600) % 24, m = Math.floor((t % 3600) / 60);
  return `${h}:${String(m).padStart(2, "0")}`;
}
