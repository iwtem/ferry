import FerryCore
import SwiftUI

/// Shared selection and hover behavior for provider and appearance previews.
struct PreviewTile<Preview: View, Label: View>: View {
    var tint: Color = FerryTheme.accent
    let selected: Bool
    let action: () -> Void
    @ViewBuilder let preview: Preview
    @ViewBuilder let label: Label
    @ViewState private var hovering = false
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                preview
                    .frame(maxWidth: .infinity)
                    .offset(y: hovering && !reduced ? -3 : 0)
                    .accessibilityHidden(true)
                HStack(spacing: 7) {
                    label
                    Spacer(minLength: 2)
                    ZStack {
                        Circle().strokeBorder(selected ? tint : Stage.textTertiary)
                        Circle().fill(tint).padding(3).scaleEffect(selected ? 1 : 0)
                    }
                    .frame(width: 14, height: 14)
                }
                .font(.system(size: 14, weight: .semibold))
                .padding(.horizontal, 14)
            }
            .padding(.vertical, 12)
            .background(Stage.glassFill)
            .overlay {
                LinearGradient(colors: [.clear, tint.opacity(selected ? 0.14 : hovering ? 0.08 : 0)],
                               startPoint: .top, endPoint: .bottom)
                    .allowsHitTesting(false)
            }
            .clipShape(CircuitShape())
            .overlay(CircuitShape().strokeBorder(selected ? tint : hovering ? tint.opacity(0.6) : Stage.controlStroke))
            .contentShape(CircuitShape())
        }
        .buttonStyle(PressScaleStyle())
        .onHover { hovering = $0 }
        .accessibilityAddTraits(selected ? .isSelected : [])
        .animation(FerryMotion.animation(FerryMotion.quick), value: hovering)
        .animation(FerryMotion.animation(FerryMotion.spring), value: selected)
    }
}

struct ProviderDiagram: View {
    let kind: ProviderKind

    var body: some View {
        let tint = kind.tint
        Canvas { context, size in
            context.translateBy(x: size.width / 2, y: size.height / 2)
            func trace(_ points: [(CGFloat, CGFloat)], stroke: Double = 1, fill: Double = 0, width: CGFloat = 1) {
                var path = Path()
                path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
                if fill > 0 {
                    path.closeSubpath()
                    context.fill(path, with: .color(tint.opacity(fill)))
                }
                context.stroke(path, with: .color(tint.opacity(stroke)), lineWidth: width)
            }
            func plate(_ y: CGFloat, radius r: CGFloat, stroke: Double, fill: Double) {
                trace([(0, y-r*0.42), (r, y), (0, y+r*0.42), (-r, y)], stroke: stroke, fill: fill)
            }
            for i in -5...5 {
                let x = CGFloat(i * 17)
                trace([(x-56,-7), (x+56,41)], stroke: 0.1)
                trace([(x+56,-7), (x-56,41)], stroke: 0.1)
            }
            plate(15, radius: 66, stroke: 0.22, fill: 0.04)
            plate(15, radius: 54, stroke: 0.4, fill: 0.05)
            for sign: CGFloat in [-1, 1] {
                trace([(sign*53, 8), (sign*72, 8), (sign*83, -3), (sign*106, -3)], stroke: 0.48)
                trace([(sign*100, -4), (sign*100, -2)], width: 2)
            }
            switch kind {
            case .deepseek:
                for y: CGFloat in [12, -2, -16] {
                    trace([(-41,y), (-41,y+6), (0,y+23), (41,y+6), (41,y)], stroke: 0.75, fill: 0.14)
                    plate(y, radius: 41, stroke: 1, fill: 0.3)
                }
                plate(-16, radius: 21, stroke: 1, fill: 0.82)
                plate(-16, radius: 10, stroke: 1, fill: 1)
            case .bailian:
                trace([(-37,22), (0,-37), (37,22)], fill: 0.08, width: 2)
                trace([(-21,-8), (21,-8), (0,28)], stroke: 0.72, fill: 0.13)
                trace([(-11,9), (0,-9), (11,9)], fill: 0.92)
            case .custom:
                for y: CGFloat in [-20, -10, 0, 10] {
                    plate(y, radius: 40, stroke: y == -20 || y == 10 ? 1 : 0.45, fill: 0.08)
                }
                for x: CGFloat in [-40, 0, 40] {
                    let y: CGFloat = x == 0 ? -3 : -20
                    trace([(x,y), (x,y+30)])
                }
                trace([(11,-7), (29,-15)], width: 2)
                trace([(20,-21), (20,-1)], width: 2)
            }
        }
        .frame(height: 87)
        .background(RadialGradient(colors: [tint.opacity(0.2), .clear], center: .center, startRadius: 5, endRadius: 87))
        .clipped()
    }
}

struct ThemePreview: View {
    let mode: AppearanceMode

    var body: some View {
        ZStack {
            miniature(dark: mode != .light)
            if mode == .system {
                miniature(dark: false).mask {
                    Rectangle().scaleEffect(y: 2).rotationEffect(.degrees(19)).offset(x: 93)
                }
            }
        }
        .frame(width: 182, height: 91)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Stage.controlStroke))
    }

    private func miniature(dark: Bool) -> some View {
        HStack(spacing: 0) {
            VStack(spacing: 8) {
                HStack(spacing: 3) {
                    ForEach([Color.red, .yellow, .green], id: \.self) { Circle().fill($0).frame(width: 4) }
                }
                .frame(height: 5)
                Hologram(size: 37)
                Spacer()
            }
            .padding(8)
            .background(Color(hex: dark ? 0x0D232D : 0xC5E2EB))
            VStack(spacing: 6) {
                ForEach([0.08, 0.18], id: \.self) { alpha in
                    VStack(alignment: .leading, spacing: 4) {
                        Rectangle().frame(width: 76, height: 3)
                        Rectangle().frame(width: 56, height: 3).opacity(0.6)
                    }
                    .foregroundStyle(Color(hex: dark ? 0x79B4C2 : 0x5A97A5))
                    .padding(.leading, 9)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .background(Color(hex: 0x23B4C3).opacity(alpha), in: CircuitShape(cut: 6))
                    .overlay(CircuitShape(cut: 6).strokeBorder(Color(hex: 0x52ABB6).opacity(0.35)))
                }
            }
            .padding(9)
        }
        .background(Color(hex: dark ? 0x071119 : 0xE0F0F5))
    }
}

struct KeyboardPreview: View {
    let settings: AppSettings
    @Binding var action: GlobalHotkeyAction
    @Environment(\.appLanguage) private var language

    private func title(_ action: GlobalHotkeyAction) -> String {
        let strings = L10n(language)
        switch action {
        case .quickTranslate: return strings.quickTranslateHotkeyTitle
        case .mainWindow: return strings.mainWindowHotkeyTitle
        case .selectionTranslate: return strings.selectionShortcutToggle
        case .screenshotOCR: return strings.screenshotOCRToggle
        }
    }

    private static let rows = [
        ["`", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=", "⌫"],
        ["⇥", "Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P", "[", "]", "\\"],
        ["Caps", "A", "S", "D", "F", "G", "H", "J", "K", "L", ";", "'", "↩"],
        ["⇧", "Z", "X", "C", "V", "B", "N", "M", ",", ".", "/", "⇧"],
        ["fn", "⌃", "⌥", "⌘", "Space", "⌘", "⌥", "←", "↑", "↓", "→"]
    ]

    var body: some View {
        let shortcut = settings.hotkeyShortcut(for: action)
        let keys = shortcut.displayTokens
        GlassCard {
            VStack(spacing: 6) {
                HStack {
                    Image(systemName: "keyboard").foregroundStyle(FerryTheme.accent)
                    Menu {
                        ForEach(GlobalHotkeyAction.allCases) { item in
                            Button(title(item)) { action = item }
                        }
                    } label: {
                        Text(title(action))
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                    Spacer()
                    Text(shortcut.displayString)
                        .foregroundStyle(FerryTheme.accent)
                        .font(.system(size: 13, weight: .medium, design: .monospaced))
                }
                .padding(.bottom, 4)
                if shortcut.keyLabel.hasPrefix("F"), Int(shortcut.keyLabel.dropFirst()) != nil {
                    keycap(shortcut.keyLabel, active: true)
                }
                ForEach(Self.rows.indices, id: \.self) { row in
                    HStack(spacing: 5) {
                        ForEach(Self.rows[row].indices, id: \.self) { column in
                            let key = Self.rows[row][column]
                            keycap(key, active: keys.contains(key) && (column < 5 || !["⌥", "⇧", "⌘"].contains(key)))
                        }
                    }
                    .accessibilityHidden(true)
                }
            }
            .padding(16)
            .animation(FerryMotion.animation(FerryMotion.quick), value: keys)
        }
    }

    private func keycap(_ key: String, active: Bool) -> some View {
        let tint = active ? FerryTheme.accent : Stage.textSecondary
        let capWidth: CGFloat = ["⇧", "⌫", "↩", "Caps"].contains(key) ? 85 : 48
        return Text(key)
            .font(.system(size: 11.5, weight: .medium, design: .monospaced))
            .foregroundStyle(tint)
            .frame(maxWidth: key == "Space" ? .infinity : capWidth)
            .frame(height: 25)
            .background(active ? tint.opacity(0.17) : Stage.background, in: RoundedRectangle(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(active ? tint : Stage.controlStroke))
            .shadow(color: tint.opacity(active ? 0.3 : 0), radius: 5)
            .offset(y: active ? 1 : -1)
    }
}

struct SegmentedMeter: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let label: String
    @FocusState private var focused: Bool

    var body: some View {
        let count = Int(((range.upperBound - range.lowerBound) / step).rounded()) * 2
        let index = Int(((value - range.lowerBound) / step).rounded()) * 2
        Slider(value: $value, in: range, step: step)
            .controlSize(.small)
            .accessibilityLabel(label)
            .focused($focused)
            .opacity(0.02)
            .frame(width: 220, height: 22)
            .overlay {
                HStack(spacing: 2) {
                    ForEach(0...count, id: \.self) { i in
                        Rectangle()
                            .fill(i <= index ? FerryTheme.accent : Stage.controlStroke)
                            .frame(height: i == index ? 19 : 10)
                    }
                }
                .padding(.horizontal, 5)
                .allowsHitTesting(false)
                .animation(FerryMotion.animation(FerryMotion.quick), value: index)
            }
            .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(focused ? FerryTheme.accent : .clear))
    }
}
