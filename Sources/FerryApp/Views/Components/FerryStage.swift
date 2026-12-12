import AppKit
import FerryCore
import SwiftUI

// MARK: - Color helpers

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    static func adaptive(light: NSColor, dark: NSColor) -> Color {
        Color(nsColor: .adaptive(light: light, dark: dark))
    }
}

extension NSColor {
    static func adaptive(light: NSColor, dark: NSColor) -> NSColor {
        NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
        }
    }

    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}

private func white(_ alpha: CGFloat) -> NSColor { NSColor(white: 1, alpha: alpha) }
private func black(_ alpha: CGFloat) -> NSColor { NSColor(white: 0, alpha: alpha) }

// MARK: - Hues

struct StageHue: Equatable {
    let top: Color
    let bottom: Color

    var gradient: LinearGradient {
        LinearGradient(colors: [top, bottom], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static let teal = StageHue(top: FerryTheme.accent, bottom: FerryTheme.accent)
    static let coral = StageHue(top: Color(hex: 0xFF8154), bottom: Color(hex: 0xFF4D6D))
    static let azure = StageHue(top: Color(hex: 0x47BCFF), bottom: Color(hex: 0x2F6BFF))
    /// Warm sunlit citrus for keys and warnings.
    static let amber = StageHue(top: Color(hex: 0xFFCA47), bottom: Color(hex: 0xF58B20))
}

// MARK: - Tokens

enum Stage {
    static let windowColor = NSColor.adaptive(light: NSColor(hex: 0xE3EFF2), dark: NSColor(hex: 0x080F16))
    static let background = Color(nsColor: windowColor)
    static let sidebarFill = Color.adaptive(light: NSColor(hex: 0xD6E8ED), dark: NSColor(hex: 0x071219))
    static let resultFill = Color.adaptive(light: NSColor(hex: 0xEEFBFD), dark: NSColor(hex: 0x0B1E26))
    static let glassFill = Color.adaptive(light: NSColor(hex: 0xF7FBFC), dark: NSColor(hex: 0x0D1922))
    static let hairline = Color.adaptive(light: NSColor(hex: 0xB4D0DA), dark: NSColor(hex: 0x213743))
    static let controlFill = Color.adaptive(light: black(0.04), dark: white(0.075))
    static let controlHover = Color.adaptive(light: black(0.075), dark: white(0.13))
    static let controlStroke = Color.adaptive(light: black(0.10), dark: white(0.12))
    static let wellFill = background
    static let selectedFill = background
    static let selectedStroke = controlStroke
    static let textSecondary = Color.adaptive(light: NSColor(hex: 0x345B69), dark: NSColor(hex: 0x9AB8C4))
    static let textTertiary = Color.adaptive(light: NSColor(hex: 0x476C7D), dark: NSColor(hex: 0x89ABBD))

    // Status
    static let ok = FerryTheme.accent
    static let warn = Color.adaptive(light: NSColor(hex: 0xEA6A12), dark: NSColor(hex: 0xFFB057))
    static let danger = Color.adaptive(light: NSColor(hex: 0xE53935), dark: NSColor(hex: 0xFF7B72))
}

// MARK: - Icon badges

/// Crisp modern squircle icon badge (used for empty states and callouts).
struct HueOrb: View {
    let systemName: String
    let hue: StageHue
    var size: CGFloat = 46
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let dark = colorScheme == .dark
        let shape = RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
        ZStack {
            shape.fill(hue.gradient)
            shape.strokeBorder(Color.white.opacity(dark ? 0.16 : 0.28), lineWidth: 0.75)
            Image(systemName: systemName)
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .shadow(color: Color.black.opacity(dark ? 0.28 : 0.12), radius: size * 0.09, y: size * 0.05)
    }
}

/// Clean soft-tinted squircle icon badge used in list rows and status cards.
struct HueTile: View {
    let systemName: String
    let hue: StageHue
    var size: CGFloat = 28
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let dark = colorScheme == .dark
        let shape = RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
        Image(systemName: systemName)
            .font(.system(size: size * 0.48, weight: .semibold))
            .foregroundStyle(dark ? hue.top : hue.bottom)
            .frame(width: size, height: size)
            .background(hue.bottom.opacity(dark ? 0.18 : 0.11), in: shape)
            .overlay(
                shape.strokeBorder(hue.bottom.opacity(dark ? 0.26 : 0.15), lineWidth: 0.75)
            )
    }
}

// MARK: - Glass containers

struct GlassCard<Content: View>: View {
    var cornerRadius: CGFloat = 4
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            content
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .glassSurface(cornerRadius: cornerRadius)
        .overlay(CornerBrackets().stroke(FerryTheme.accent.opacity(0.6)).allowsHitTesting(false))
    }
}

/// Glass background for arbitrary views.
struct GlassSurface: ViewModifier {
    var cornerRadius: CGFloat = 4
    var fill: Color = Stage.glassFill

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(fill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Stage.hairline, lineWidth: 1)
            )
    }
}

extension View {
    func glassSurface(cornerRadius: CGFloat = 4, fill: Color = Stage.glassFill) -> some View {
        modifier(GlassSurface(cornerRadius: cornerRadius, fill: fill))
    }
}

/// One row of a GlassCard: label on the left, control on the right.
struct GlassRow<Trailing: View>: View {
    let title: String
    var caption: String? = nil
    var divider: Bool = true
    @ViewBuilder var trailing: Trailing

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.primary)
                    if let caption {
                        Text(caption)
                            .font(.system(size: 11))
                            .foregroundStyle(Stage.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 8)
                trailing
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 48)
            .padding(.vertical, caption == nil ? 0 : 4)

            if divider {
                Rectangle().fill(Stage.hairline).frame(height: 1).padding(.leading, 16)
            }
        }
    }
}

/// Small section label above a card.
struct GlassLabel: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Stage.textTertiary)
            .padding(.leading, 4)
    }
}

// MARK: - Buttons

struct GlassButtonStyle: ButtonStyle {
    enum Kind { case glass, glow, destructive }
    var kind: Kind = .glass
    var hue: StageHue = .teal
    var height: CGFloat = 28

    func makeBody(configuration: Configuration) -> some View {
        GlassButtonBody(configuration: configuration, kind: kind, hue: hue, height: height)
    }
}

private struct GlassButtonBody: View {
    let configuration: ButtonStyle.Configuration
    let kind: GlassButtonStyle.Kind
    let hue: StageHue
    let height: CGFloat
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.colorScheme) private var colorScheme
    @ViewState private var hovering = false

    var body: some View {
        configuration.label
            .font(.system(size: height < 26 ? 11.5 : 12.5, weight: kind == .glow ? .semibold : .medium))
            .foregroundStyle(foreground)
            .padding(.horizontal, height < 26 ? 9 : 12)
            .frame(minWidth: height, minHeight: height)
            .background(background)
            .overlay(
                CircuitShape(cut: 7)
                    .strokeBorder(
                        kind == .glow ? Color.white.opacity(0.20) : (hovering ? Stage.controlStroke.opacity(1.6) : Stage.controlStroke),
                        lineWidth: 1
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(isEnabled ? 1 : 0.4)
            .contentShape(CircuitShape(cut: 7))
            .onHover { hovering = $0 && isEnabled }
            .animation(FerryMotion.animation(FerryMotion.quick), value: hovering)
            .animation(FerryMotion.animation(FerryMotion.quick), value: configuration.isPressed)
    }

    private var foreground: Color {
        switch kind {
        case .glass: return .primary
        case .glow: return hue == .teal ? FerryTheme.onAccent : .white
        case .destructive: return Stage.danger
        }
    }

    @ViewBuilder
    private var background: some View {
        let shape = CircuitShape(cut: 7)
        switch kind {
        case .glow:
            shape.fill(hue.bottom).brightness(configuration.isPressed ? -0.06 : (hovering ? 0.05 : 0))
        case .glass:
            shape.fill(hovering ? Stage.controlHover : Stage.background)
        case .destructive:
            shape.fill(Stage.danger.opacity(hovering ? 0.2 : 0.11))
        }
    }
}

/// Square glass icon button.
struct GlassIconButton: View {
    let icon: LucideIcon.Name
    let help: String
    var isOn: Bool = false
    var size: CGFloat = 28
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            LucideIcon(icon, size: (size * 0.52).rounded())
        }
        .buttonStyle(GlassIconStyle(isOn: isOn, size: size))
        .help(help)
        .accessibilityLabel(help)
    }
}

struct GlassIconStyle: ButtonStyle {
    var isOn: Bool = false
    var size: CGFloat = 28

    func makeBody(configuration: Configuration) -> some View {
        GlassIconBody(configuration: configuration, isOn: isOn, size: size)
    }
}

private struct GlassIconBody: View {
    let configuration: ButtonStyle.Configuration
    let isOn: Bool
    let size: CGFloat
    @Environment(\.isEnabled) private var isEnabled
    @ViewState private var hovering = false

    var body: some View {
        configuration.label
            .foregroundStyle(isOn ? FerryTheme.accentText : (hovering ? Color.primary : Stage.textSecondary))
            .frame(width: size, height: size)
            .background(
                RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                    .fill(isOn ? FerryTheme.accent.opacity(0.2) : (hovering ? Stage.controlHover : Stage.controlFill))
            )
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                    .strokeBorder(isOn ? FerryTheme.accent.opacity(0.35) : Stage.controlStroke, lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .opacity(isEnabled ? 1 : 0.35)
            .contentShape(Rectangle())
            .onHover { hovering = $0 && isEnabled }
            .animation(FerryMotion.animation(FerryMotion.quick), value: hovering)
            .animation(FerryMotion.animation(FerryMotion.quick), value: configuration.isPressed)
            .animation(FerryMotion.animation(FerryMotion.quick), value: isOn)
    }
}

/// Borderless icon button: no chrome until hovered. For dense toolbars inside cards.
struct GhostIconStyle: ButtonStyle {
    var isOn: Bool = false
    var size: CGFloat = 26

    func makeBody(configuration: Configuration) -> some View {
        GhostIconBody(configuration: configuration, isOn: isOn, size: size)
    }
}

private struct GhostIconBody: View {
    let configuration: ButtonStyle.Configuration
    let isOn: Bool
    let size: CGFloat
    @Environment(\.isEnabled) private var isEnabled
    @ViewState private var hovering = false

    var body: some View {
        configuration.label
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(isOn ? FerryTheme.accentText : (hovering ? Color.primary : Stage.textSecondary))
            .frame(width: size, height: size)
            .background(
                RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                    .fill(isOn ? FerryTheme.accent.opacity(0.16) : (hovering ? Stage.controlFill : .clear))
            )
            .scaleEffect(configuration.isPressed ? 0.9 : 1)
            .opacity(isEnabled ? 1 : 0.35)
            .contentShape(Rectangle())
            .onHover { hovering = $0 && isEnabled }
            .animation(FerryMotion.animation(FerryMotion.quick), value: hovering)
            .animation(FerryMotion.animation(FerryMotion.quick), value: configuration.isPressed)
    }
}

// MARK: - Inputs

/// Recessed text field with a hue focus ring; optionally secure with a reveal toggle.
struct GlassField: View {
    let placeholder: String
    @Binding var text: String
    var secure: Bool = false
    var monospaced: Bool = true

    @FocusState private var focused: Bool
    @ViewState private var revealed = false
    @Environment(\.appLanguage) private var appLanguage

    var body: some View {
        let l10n = L10n(appLanguage)
        HStack(spacing: 6) {
            Group {
                if secure && !revealed {
                    SecureField("", text: $text, prompt: prompt)
                } else {
                    TextField("", text: $text, prompt: prompt)
                }
            }
            .textFieldStyle(.plain)
            .font(monospaced ? .system(size: 12, design: .monospaced) : .system(size: 12.5))
            .foregroundStyle(.primary)
            .focused($focused)

            if secure {
                Button {
                    revealed.toggle()
                } label: {
                    LucideIcon(revealed ? .eyeOff : .eye, size: 13)
                        .foregroundStyle(Stage.textTertiary)
                        .frame(width: 20, height: 20)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(revealed ? l10n.hide : l10n.show)
            }
        }
        .padding(.leading, 10)
        .padding(.trailing, secure ? 5 : 10)
        .frame(height: 28)
        .background(Stage.wellFill, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(focused ? FerryTheme.accent : Stage.controlStroke, lineWidth: focused ? 1.5 : 1)
        )
        .animation(FerryMotion.animation(FerryMotion.quick), value: focused)
    }

    private var prompt: Text {
        Text(placeholder).foregroundStyle(Stage.textTertiary)
    }
}

/// Label for a `Menu` that looks like a glass pop-up button.
struct GlassMenuLabel: View {
    let text: String
    var monospaced: Bool = false
    var systemImage: String? = nil
    var height: CGFloat = 28

    var body: some View {
        HStack(spacing: 6) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Stage.textSecondary)
            }
            Text(text)
                .font(monospaced ? .system(size: 12, design: .monospaced) : .system(size: 12.5, weight: .medium))
                .lineLimit(1)
                .truncationMode(.middle)
            LucideIcon(.chevronsUpDown, size: 11, strokeWidth: 2.1)
                .foregroundStyle(Stage.textTertiary)
        }
        .foregroundStyle(.primary)
        .padding(.horizontal, 10)
        .frame(height: height)
        .background(Stage.controlFill, in: RoundedRectangle(cornerRadius: height * 0.3, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: height * 0.3, style: .continuous)
                .strokeBorder(Stage.controlStroke, lineWidth: 1)
        )
        .contentShape(Rectangle())
    }
}

/// Pop-up menu with a glass label.
struct GlassPicker<Item: Hashable>: View {
    let items: [Item]
    @Binding var selection: Item
    let title: (Item) -> String
    var monospaced: Bool = false

    var body: some View {
        Menu {
            ForEach(items, id: \.self) { item in
                Button {
                    selection = item
                } label: {
                    if item == selection {
                        Label(title(item), systemImage: "checkmark")
                    } else {
                        Text(title(item))
                    }
                }
            }
        } label: {
            GlassMenuLabel(text: title(selection), monospaced: monospaced)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
    }
}

/// Segmented control: a recessed track with a sliding pill.
struct GlassSegmented<Item: Hashable>: View {
    let items: [Item]
    @Binding var selection: Item
    let title: (Item) -> String
    var systemImage: ((Item) -> String)? = nil
    @Namespace private var pill

    var body: some View {
        HStack(spacing: 2) {
            ForEach(items, id: \.self) { item in
                let selected = item == selection
                Button {
                    withAnimation(FerryMotion.animation(FerryMotion.spring)) {
                        selection = item
                    }
                } label: {
                    HStack(spacing: 5) {
                        if let systemImage {
                            Image(systemName: systemImage(item))
                                .font(.system(size: 11, weight: .medium))
                        }
                        Text(title(item))
                    }
                    .font(.system(size: 12, weight: selected ? .semibold : .medium))
                    .foregroundStyle(selected ? Color.primary : Stage.textSecondary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 26)
                    .background {
                        if selected {
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(Stage.selectedFill)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .strokeBorder(Stage.selectedStroke, lineWidth: 1)
                                )
                                .matchedGeometryEffect(id: "pill", in: pill)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Stage.hairline, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

struct GlassToggle: View {
    @Binding var isOn: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.appLanguage) private var appLanguage

    var body: some View {
        let l10n = L10n(appLanguage)
        Button {
            withAnimation(FerryMotion.animation(FerryMotion.spring)) {
                isOn.toggle()
            }
        } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Stage.background)
                    .overlay(RoundedRectangle(cornerRadius: 2).strokeBorder(isOn ? FerryTheme.accent.opacity(0.5) : Stage.controlStroke))
                HStack(spacing: 2) {
                    ForEach(0..<3, id: \.self) { _ in
                        Rectangle().frame(width: 4, height: 13).rotationEffect(.degrees(10))
                    }
                }
                .foregroundStyle(isOn ? FerryTheme.accent : Stage.textTertiary)
                .shadow(color: FerryTheme.accent.opacity(isOn ? 0.45 : 0), radius: 3)
                .padding(5)
            }
            .frame(width: 45, height: 23)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : 0.4)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(isOn ? l10n.toggleOn : l10n.toggleOff)
    }
}

/// Status pill: a colored dot and a short word.
struct StatusPill: View {
    let text: String
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 6, height: 6)
                .shadow(color: color.opacity(0.8), radius: 3)
            Text(text)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(color)
        }
        .padding(.horizontal, 8)
        .frame(height: 20)
        .background(color.opacity(0.14), in: Capsule())
    }
}
