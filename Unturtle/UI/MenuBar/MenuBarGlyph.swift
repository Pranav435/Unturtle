import AppKit

/// The menu bar turtle as a template image, drawn from the mascot's SVG (viewBox 64 x 40).
/// Its shell is an outline that fills from tail to head as the current sit nears the sitting limit.
enum MenuBarGlyph {
    /// Head up while fine, down at level 1+ or in a Break, faded when paused or the camera is off.
    enum Pose: Equatable { case up, down, off }

    /// `fill` is the shell's share filled, 0–1. `.off` draws the whole turtle at 40% and ignores it.
    static func image(_ pose: Pose, fill: Double) -> NSImage {
        // Plain values only: the drawing handler may run off the main actor.
        let down = pose == .down, off = pose == .off
        let fill = CGFloat(min(1, max(0, fill)))
        let height: CGFloat = 18
        let image = NSImage(size: NSSize(width: height * 64 / 40, height: height), flipped: true) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let s = rect.height / 40
            ctx.scaleBy(x: s, y: s)
            ctx.setFillColor(NSColor.black.cgColor)
            ctx.setStrokeColor(NSColor.black.cgColor)
            if off {
                // One layer at 40%, like the SVG's group opacity, so overlaps don't darken.
                ctx.setAlpha(0.4)
                ctx.beginTransparencyLayer(auxiliaryInfo: nil)
            }

            // The head-down pose sits 2 left and 2 lower, legs squashed.
            let dx: CGFloat = down ? -2 : 0, dy: CGFloat = down ? 2 : 0
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x + dx, y: y + dy) }
            func roundRect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> CGPath {
                CGPath(roundedRect: CGRect(x: x + dx, y: y + dy, width: w, height: h), cornerWidth: r, cornerHeight: r, transform: nil)
            }

            let shell = CGMutablePath()
            shell.move(to: p(5, 30))
            shell.addCurve(to: p(44, 30), control1: p(6, 13), control2: p(40, 11))
            shell.closeSubpath()
            if off {
                ctx.addPath(shell)
                ctx.fillPath()
            } else {
                ctx.saveGState()
                ctx.addPath(shell)
                ctx.clip()
                // A double-width stroke clipped to the dome: the outline stays inside the solid turtle's silhouette.
                ctx.addPath(shell)
                ctx.setLineWidth(6)
                ctx.strokePath()
                let b = shell.boundingBoxOfPath
                ctx.fill(CGRect(x: b.minX, y: b.minY, width: b.width * fill, height: b.height))
                ctx.restoreGState()
            }

            ctx.addPath(roundRect(3, 29, 44, 4.5, 2.25))
            let leg: CGFloat = down ? 5 : 6
            ctx.addPath(roundRect(10, 32, 6, leg, 2.5))
            ctx.addPath(roundRect(32, 32, 6, leg, 2.5))
            ctx.fillPath()

            let neckFrom = down ? CGPoint(x: 40, y: 29) : CGPoint(x: 41, y: 27)
            let neckTo = down ? CGPoint(x: 53, y: 27) : CGPoint(x: 49, y: 12)
            ctx.setLineWidth(6.5)
            ctx.setLineCap(.round)
            ctx.strokeLineSegments(between: [neckFrom, neckTo])

            let head = down ? CGPoint(x: 57, y: 28) : CGPoint(x: 51, y: 9)
            let eye = down ? CGPoint(x: 59.6, y: 27.4) : CGPoint(x: 53.4, y: 7.6)
            ctx.addEllipse(in: CGRect(x: head.x - 6.5, y: head.y - 6.5, width: 13, height: 13))
            ctx.addEllipse(in: CGRect(x: eye.x - 1.4, y: eye.y - 1.4, width: 2.8, height: 2.8))
            ctx.fillPath(using: .evenOdd)

            if off { ctx.endTransparencyLayer() }
            return true
        }
        image.isTemplate = true
        return image
    }
}
