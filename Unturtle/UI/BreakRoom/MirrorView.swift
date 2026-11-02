import AppKit
import QuartzCore
import SwiftUI

/// The Break room's mirror: the pipeline's single mirror slot shown as layer contents, pulled
/// once per display frame. Nothing is copied or kept; the next frame overwrites the slot.
struct MirrorView: NSViewRepresentable {
    let model: AppModel

    func makeNSView(context: Context) -> MirrorNSView {
        let view = MirrorNSView()
        view.model = model
        return view
    }

    func updateNSView(_ nsView: MirrorNSView, context: Context) {}
}

final class MirrorNSView: NSView {
    weak var model: AppModel?
    private var link: CADisplayLink?

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.cgColor
        layer?.contentsGravity = .resizeAspectFill
        layer?.masksToBounds = true
    }

    required init?(coder: NSCoder) { fatalError() }

    override func isAccessibilityElement() -> Bool { false }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        link?.invalidate()
        link = nil
        guard window != nil else { return }
        let l = displayLink(target: self, selector: #selector(pull))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 30)
        l.add(to: .main, forMode: .common)
        link = l
    }

    @objc private func pull() {
        guard let layer else { return }
        let surface = model?.pipeline.mirrorSurface()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.contents = surface
        CATransaction.commit()
    }

    deinit { MainActor.assumeIsolated { link?.invalidate() } }
}
