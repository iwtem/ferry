import FerryCore
import SwiftUI

enum AssistantState: Equatable {
    case idle, reading, translating, scanning

    @MainActor
    init(_ session: TranslatorSession, _ speech: SpeechService, prefix: String) {
        if session.isRecognizingOCR { self = .scanning }
        else if session.isTranslating || session.isComparisonTranslating { self = .translating }
        else if speech.activeSpeakingID?.hasPrefix(prefix) == true { self = .reading }
        else { self = .idle }
    }

    func title(_ strings: L10n) -> String {
        switch self {
        case .idle: strings.ready
        case .reading: strings.speaking
        case .translating: strings.generating
        case .scanning: strings.recognizingOCREllipsis
        }
    }
}

struct CircuitShape: InsettableShape {
    var cut: CGFloat = 13
    var insetAmount: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: insetAmount, dy: insetAmount)
        let d = max(0, min(cut, r.height / 2, r.width / 2))
        var path = Path()
        path.addLines([CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.maxX - d, y: r.minY),
                       CGPoint(x: r.maxX, y: r.minY + d), CGPoint(x: r.maxX, y: r.maxY),
                       CGPoint(x: r.minX + d, y: r.maxY), CGPoint(x: r.minX, y: r.maxY - d)])
        path.closeSubpath()
        return path
    }

    func inset(by amount: CGFloat) -> Self {
        Self(cut: cut, insetAmount: insetAmount + amount)
    }
}

struct CircuitGrid: View {
    var body: some View {
        Canvas { context, size in
            var path = Path()
            for x in stride(from: CGFloat.zero, to: size.width, by: 26) {
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: size.height))
            }
            for y in stride(from: CGFloat.zero, to: size.height, by: 26) {
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
            }
            context.stroke(path, with: .color(Stage.textSecondary.opacity(0.065)), lineWidth: 0.6)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct CornerBrackets: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for x in [rect.minX, rect.maxX] {
            for y in [rect.minY, rect.maxY] {
                path.move(to: CGPoint(x: x, y: y + (y == rect.minY ? 11 : -11)))
                path.addLine(to: CGPoint(x: x, y: y))
                path.addLine(to: CGPoint(x: x + (x == rect.minX ? 11 : -11), y: y))
            }
        }
        return path
    }
}

struct Hologram: View {
    static let portrait: NSImage = {
        let resources = Bundle.main.url(forResource: "Ferry_FerryApp", withExtension: "bundle")
            .flatMap(Bundle.init(url:)) ?? Bundle.module
        guard let url = resources.url(forResource: "VT-Hologram", withExtension: "png"),
              let image = NSImage(contentsOf: url) else {
            preconditionFailure("Missing VT-Hologram.png")
        }
        return image
    }()

    var size: CGFloat
    var state: AssistantState = .idle
    var orbit = false
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        ZStack {
            Circle().fill(Color(hex: 0x05131D))
            Image(nsImage: Self.portrait)
                .resizable().interpolation(.high)
                .clipShape(Circle())
            Circle().stroke(FerryTheme.accent.opacity(0.45), lineWidth: 1)
            if orbit {
                Circle().inset(by: 3)
                    .stroke(FerryTheme.accent, style: StrokeStyle(lineWidth: 5, dash: [1, 5]))
                    .phaseAnimator(reduced ? [true] : [false, true]) { ring, bright in
                        ring.opacity(bright ? 0.9 : 0.3)
                    } animation: { _ in .easeInOut(duration: state == .idle ? 1.65 : 0.55) }
                if state != .idle && !reduced {
                    Rectangle()
                        .fill(LinearGradient(colors: [.clear, FerryTheme.accent, .clear], startPoint: .leading, endPoint: .trailing))
                        .frame(height: 1.5)
                        .shadow(color: FerryTheme.accent, radius: 4)
                        .phaseAnimator([false, true]) { beam, down in
                            beam.offset(y: size * (down ? 0.36 : -0.36))
                        } animation: { _ in .easeInOut(duration: 1) }
                }
            }
        }
        .frame(width: size, height: size)
        .shadow(color: FerryTheme.accent.opacity(orbit ? 0.2 : 0.08), radius: orbit ? 12 : 3)
        .accessibilityHidden(true)
    }
}

struct SidebarBrand: View {
    var state: AssistantState?
    var small = false
    @Environment(\.appLanguage) private var language

    var body: some View {
        let strings = L10n(language)
        VStack(spacing: small ? 3 : 6) {
            if !small {
                Hologram(size: 184, state: state ?? .idle, orbit: true)
                    .frame(maxWidth: .infinity)
                    .overlay(CornerBrackets().stroke(FerryTheme.accent.opacity(0.4)))
                    .overlay(alignment: .bottom) {
                        if let state {
                            HStack(spacing: 5) {
                                SignalWave(state: state).frame(width: 24, height: 12)
                                Text(state.title(strings)).font(.system(size: 11))
                            }
                            .padding(.horizontal, 9).padding(.vertical, 4)
                            .background(Stage.background, in: Capsule())
                            .overlay(Capsule().strokeBorder(FerryTheme.accent.opacity(0.35)))
                            .foregroundStyle(FerryTheme.accent)
                            .animation(FerryMotion.animation(FerryMotion.quick), value: state)
                        }
                    }
            }
            Text(strings.brandName)
                .font(.system(size: language == .en ? 17 : 19, weight: .semibold))
                .tracking(language == .en ? 0 : 2)
                .lineLimit(1).minimumScaleFactor(0.8)
            if language == .zhHans {
                Text(L10n(.en).brandName.uppercased())
                    .font(.system(size: 10, design: .monospaced)).tracking(2)
                    .foregroundStyle(FerryTheme.accent)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, small ? 6 : 15)
    }
}

struct SignalWave: View {
    let state: AssistantState
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        let active = state != .idle && !reduced
        TimelineView(.animation(minimumInterval: 1.0 / 24, paused: !active)) { timeline in
            let time = active ? timeline.date.timeIntervalSinceReferenceDate : 0
            Canvas { context, size in
                let n = max(1, Int(size.width / 3.5))
                let mid = size.height / 2
                var path = Path()
                for i in 0..<n {
                    let x = (Double(i) + 0.5) / Double(n)
                    let envelope = 1 - abs(x * 2 - 1)
                    let phase = time * (state == .reading ? 12 : 6)
                    let pulse = abs(sin(x * 47 + phase) * cos(x * 21 - phase * 0.5))
                    let h = min(mid, 1.1 + (0.14 + 0.86 * pulse) * mid * envelope)
                    path.move(to: CGPoint(x: x * size.width, y: mid - h))
                    path.addLine(to: CGPoint(x: x * size.width, y: mid + h))
                }
                context.stroke(path, with: .color(FerryTheme.accent.opacity(active ? 1 : 0.61)), lineWidth: 1.35)
            }
        }
        .accessibilityHidden(true).allowsHitTesting(false)
    }
}

struct ProviderSymbol: View {
    let kind: ProviderKind
    var body: some View {
        Image(systemName: kind == .deepseek ? "square.3.layers.3d" : kind == .bailian ? "triangle" : "cube")
            .foregroundStyle(kind.tint)
    }
}

extension ProviderKind {
    var tint: Color {
        switch self {
        case .deepseek: FerryTheme.accent
        case .bailian: .adaptive(light: NSColor(hex: 0x7048CA), dark: NSColor(hex: 0xC6A3FF))
        case .custom: .adaptive(light: NSColor(hex: 0xAD4A12), dark: NSColor(hex: 0xFFAC70))
        }
    }
}

struct LanguageCode: View {
    let code: String

    var body: some View {
        Text(code.uppercased())
            .font(.system(size: 11, weight: .semibold, design: .monospaced))
            .foregroundStyle(FerryTheme.accent)
            .padding(.horizontal, 5).padding(.vertical, 3)
            .background(FerryTheme.accent.opacity(0.09))
            .overlay(Rectangle().strokeBorder(FerryTheme.accent.opacity(0.26)))
    }
}

extension TargetLanguage {
    var code: String { String(rawValue.prefix(while: { $0 != "-" })).uppercased() }
}

struct LanguagePair: View {
    let session: TranslatorSession
    @Environment(\.appLanguage) private var language
    var body: some View {
        let target = session.targetLanguage == .auto ? session.resolvedLanguage : session.targetLanguage
        let hasOutput = !session.translatedText.isEmpty
        HStack(spacing: 3) {
            if let code = LanguageDetection.code(for: session.sourceText) {
                LanguageCode(code: code)
            }
            if hasOutput || !session.sourceText.isEmpty {
                IconButton(icon: .arrowLeftRight, help: L10n(language).swapPopoverTooltip, size: 23) {
                    withAnimation(FerryMotion.animation(FerryMotion.spring)) { session.swapWithTranslation() }
                }
                .disabled(!hasOutput || session.isTranslating)
            }
            LanguagePickerControl(selection: session.targetLanguageSelection, compact: true)
                .resolvedLabel(target == .auto || (!hasOutput && session.targetLanguage == .auto) ? nil : target.code)
        }
        .lineLimit(1)
        .padding(.horizontal, 4)
        .padding(.vertical, 2)
        .background(Stage.controlFill, in: RoundedRectangle(cornerRadius: 4))
    }
}
