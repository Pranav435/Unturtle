import AppKit
import SwiftUI

/// The Inside panel's camera preview: shows the pipeline's single preview slot as layer
/// contents (no copy, nothing kept), and tells the pipeline when it is on screen so the
/// slot is only filled while someone can see it.
struct CameraPreviewView: NSViewRepresentable {
    let model: AppModel

    func makeNSView(context: Context) -> PreviewNSView {
        let view = PreviewNSView()
        view.model = model
        return view
    }

    func updateNSView(_ nsView: PreviewNSView, context: Context) {}
}

final class PreviewNSView: NSView {
    weak var model: AppModel?
    private var timer: Timer?
    private var occlusionToken: NSObjectProtocol?

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.backgroundColor = NSColor(white: 0.07, alpha: 1).cgColor
        layer?.contentsGravity = .resizeAspectFill
        layer?.masksToBounds = true
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        timer?.invalidate()
        if let token = occlusionToken { NotificationCenter.default.removeObserver(token) }
        guard let window else {
            model?.setPreviewVisible(false)
            return
        }
        occlusionToken = NotificationCenter.default.addObserver(
            forName: NSWindow.didChangeOcclusionStateNotification, object: window, queue: .main
        ) { [weak self] _ in MainActor.assumeIsolated { self?.updateVisibility() } }
        updateVisibility()
        let t = Timer(timeInterval: 1.0 / 15.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func updateVisibility() {
        model?.setPreviewVisible(window?.occlusionState.contains(.visible) == true)
    }

    private func refresh() {
        layer?.contents = model?.pipeline.previewSurface()
    }
}
