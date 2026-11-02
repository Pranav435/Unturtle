// Prints "<windowNumber> <width>x<height> <name>" for every on-screen window owned by Unturtle.
import CoreGraphics
let list = (CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]]) ?? []
for w in list where (w[kCGWindowOwnerName as String] as? String) == "Unturtle" {
    let b = w[kCGWindowBounds as String] as? [String: Double] ?? [:]
    let name = (w[kCGWindowName as String] as? String) ?? ""
    print("\(w[kCGWindowNumber as String] ?? 0) \(Int(b["Width"] ?? 0))x\(Int(b["Height"] ?? 0)) \(name)")
}
