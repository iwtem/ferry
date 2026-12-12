import AppKit
import FerryCore
import SwiftUI

enum FerryTheme {
    static let accent = Color.adaptive(light: NSColor(hex: 0x087C79), dark: NSColor(hex: 0x66D4C6))
    static let accentText = accent
    static let onAccent = Color.adaptive(light: .white, dark: NSColor(hex: 0x102D30))
    static let chipFill = Stage.glassFill
}

/// Borderless icon button used in toolbars and headers.
struct IconButton: View {
    let icon: LucideIcon.Name
    let help: String
    var isOn: Bool = false
    var size: CGFloat = 26
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            LucideIcon(icon, size: max(13, (size * 0.58).rounded()))
        }
        .buttonStyle(HoverIconButtonStyle(isOn: isOn, size: size))
        .help(help)
        .accessibilityLabel(help)
    }
}

/// Applies the 外观 setting app-wide; every window, panel and menu follows `NSApp.appearance`.
@MainActor
enum FerryAppearance {
    static func apply(_ mode: AppearanceMode) {
        switch mode {
        case .system: NSApp.appearance = nil
        case .light: NSApp.appearance = NSAppearance(named: .aqua)
        case .dark: NSApp.appearance = NSAppearance(named: .darkAqua)
        }
    }
}
