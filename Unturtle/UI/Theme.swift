import SwiftUI
import AppKit

/// Design tokens for Unturtle. A namespace, deliberately not extensions on `Color`,
/// so nothing clashes with Xcode's generated asset symbols.
enum Theme {
    // MARK: Colours (asset catalog, light / dark / high contrast)
    static let paper = Color("paper")
    static let paper2 = Color("paper2")
    static let ink = Color("ink")
    static let muted = Color("muted")
    static let line = Color("line")
    /// Button fill; white text sits on it in every appearance.
    static let green = Color("green")
    /// Green for text and links on paper (darker in light, lighter in dark).
    static let accent = Color("accent")
    static let shell = Color("shell")
    static let shellLine = Color("shellLine")
    static let skin = Color("skin")
    static let coral = Color("coral")
    static let coralInk = Color("coralInk")
    static let card = Color("card")

    /// AppKit equivalents, for drawing in `NSView`s and layers.
    enum NS {
        static let paper = NSColor(named: "paper")!
        static let paper2 = NSColor(named: "paper2")!
        static let ink = NSColor(named: "ink")!
        static let muted = NSColor(named: "muted")!
        static let line = NSColor(named: "line")!
        static let green = NSColor(named: "green")!
        static let accent = NSColor(named: "accent")!
        static let shell = NSColor(named: "shell")!
        static let shellLine = NSColor(named: "shellLine")!
        static let skin = NSColor(named: "skin")!
        static let coral = NSColor(named: "coral")!
        static let coralInk = NSColor(named: "coralInk")!
        static let card = NSColor(named: "card")!
    }

    // MARK: Fonts (Bricolage Grotesque, loaded via ATSApplicationFontsPath)
    enum FontName {
        static let extraBold = "BricolageGrotesque-ExtraBold"
        static let bold = "BricolageGrotesque-Bold"
        static let medium = "BricolageGrotesque-Medium"
        static let regular = "BricolageGrotesque-Regular"
    }

    static func title(_ size: CGFloat = 22) -> Font { .custom(FontName.extraBold, size: size) }
    static func heading(_ size: CGFloat = 16) -> Font { .custom(FontName.bold, size: size) }
    static func body(_ size: CGFloat = 14) -> Font { .custom(FontName.regular, size: size) }
    static func medium(_ size: CGFloat = 14) -> Font { .custom(FontName.medium, size: size) }
    static func mono(_ size: CGFloat = 12, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    // MARK: Spacing and shape
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 24
    static let cornerRadius: CGFloat = 14
    static let panelInset: CGFloat = 20
    static let buttonRadius: CGFloat = 8
}

// MARK: - Button styles

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.medium(14))
            .foregroundStyle(Color.white)
            .padding(.horizontal, Theme.l)
            .padding(.vertical, Theme.s)
            .background(Theme.green, in: RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous))
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
            .contentShape(RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous))
    }
}

struct QuietButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.medium(14))
            .foregroundStyle(Theme.muted)
            .padding(.horizontal, Theme.m)
            .padding(.vertical, Theme.s)
            .opacity(isEnabled ? (configuration.isPressed ? 0.6 : 1) : 0.4)
            .contentShape(Rectangle())
    }
}

struct LinkButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.medium(14))
            .foregroundStyle(Theme.accent)
            .opacity(isEnabled ? (configuration.isPressed ? 0.6 : 1) : 0.4)
            .contentShape(Rectangle())
    }
}

extension View {
    /// On macOS a Button drawn with a custom ButtonStyle reaches the accessibility tree with its role
    /// only (no AXTitle, no children; seen with System Events on the running app). Restating the
    /// visible title keeps VoiceOver's label equal to the text on screen.
    func a11yTitle(_ title: String) -> some View { accessibilityLabel(Text(title)) }
}
