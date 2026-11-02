import Foundation
@testable import UnturtleCore

let testBase = Baseline(neck: 0.8, nose: 0.65, shY: 0.7, tilt: 1.5, n: 600)

/// Features that carry a raw drift of exactly `raw` against `testBase`.
func feat(_ raw: Double, vis: Double = 0.95, shY: Double = 0.7, plausible: Bool = true) -> Features {
    Features(neck: testBase.neck * (1 - raw), nose: testBase.nose * (1 - raw), tilt: 1.5, sw: 0.3, shY: shY, vis: vis, plausible: plausible)
}

/// A detector fed `ticks` of 1 sim second each (dtReal 1 for fast smoothing).
func fed(_ raw: Double?, ticks: Int, from det: DriftDetector? = nil, gates: Gates = .mediaPipe) -> DriftDetector {
    var d = det ?? DriftDetector(baseline: testBase, gates: gates)
    for _ in 0..<ticks { d.update(raw.map { feat($0) }, dtSim: 1, dtReal: 1) }
    return d
}

func drifting() -> DriftDetector { fed(0.5, ticks: 100) }
func unsure() -> DriftDetector { fed(nil, ticks: 1) }
func away() -> DriftDetector { fed(nil, ticks: 26) }

func texts(_ p: InterventionPolicy) -> [String] { p.log.map(\.text) }
