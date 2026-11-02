# A transparent, rule-based intervention policy, not a learned one

The Ladder runs on a short list of fixed rules, ported line for line from the prototype's `policy.js` and checked against it with JS parity tests. A learned policy was the alternative. We rejected it because there is no training data before the pilot, and because every prompt must be able to say why it appeared. Each rule writes a plain sentence to the Policy log, and that sentence is the Reason under "Why am I seeing this?"

## Consequences

- Thresholds (12% alert line, 90 s persistence window, 2/2/6-minute ladder steps) are starting points to tune in the pilot, not clinical cut-offs.
- Two prototype bugs (F1, F2) are fixed in Swift. The four parity scenarios avoid those paths, so parity still holds elsewhere.
