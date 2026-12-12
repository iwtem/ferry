import FerryCore
import SwiftUI

struct PopoverHeader: View {
    let settingsStore: SettingsStore
    let state: AssistantState
    let onOpenMainWindow: () -> Void
    let onToggleDesktopWidget: () -> Void
    let onScreenshotOCR: () -> Void
    let onOpenSettings: () -> Void
    let onCheckForUpdates: (() -> Void)?
    let onQuit: () -> Void
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduced

    private var strings: L10n { L10n(language) }

    var body: some View {
        HStack(spacing: 0) {
            Hologram(size: 48, state: state)
                .overlay {
                    Circle().trim(from: 0.03, to: 0.22)
                        .stroke(Color(hex: 0x5BE9FB), lineWidth: 1)
                        .overlay(Circle().trim(from: 0.53, to: 0.72).stroke(Color(hex: 0x5BE9FB)))
                        .padding(-3)
                        .rotationEffect(.degrees(-110))
                        .phaseAnimator(state == .idle || reduced ? [false] : [false, true]) { arcs, rotated in
                            arcs.rotationEffect(.degrees(rotated ? 180 : 0))
                        } animation: { _ in .easeInOut(duration: 1.4) }
                }
                .contentShape(Circle())
                .contextMenu {
                    Button(strings.openInMainWindowTooltip, action: onOpenMainWindow)
                    Button(strings.miniWidgetTooltip, action: onToggleDesktopWidget)
                    moreOptions
                }
                .padding(.trailing, 13)

            VStack(alignment: .leading, spacing: 5) {
                Menu {
                    ProviderMenuItems(settingsStore: settingsStore, onOpenSettings: onOpenSettings)
                } label: {
                    HStack(spacing: 5) {
                        Text(settingsStore.settings.activeProfile.effectiveModel)
                            .font(.system(size: 15, weight: .semibold))
                            .lineLimit(1).truncationMode(.middle)
                        LucideIcon(.chevronDown, size: 12).foregroundStyle(Color(hex: 0xA3C7D4))
                    }
                    .foregroundStyle(Color(hex: 0xEAF9FF))
                    .contentShape(Rectangle())
                }
                .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
                .help(settingsStore.hasActiveAPIKey ? strings.switchProviderHelp : strings.missingProviderKeyHelp)

                HStack(spacing: 6) {
                    Circle().fill(Color(hex: 0x55EBD2)).frame(width: 6, height: 6)
                        .shadow(color: Color(hex: 0x43FFDD, opacity: 0.55), radius: 4)
                    Text(state.title(strings))
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(Color(hex: 0xAED6DF))
                        .contentTransition(.opacity)
                }
                .animation(FerryMotion.animation(FerryMotion.quick), value: state)
            }
            .frame(maxWidth: 174, alignment: .leading)

            Spacer(minLength: 0)
            HStack(spacing: 3) {
                tool(.pictureInPicture2, strings.miniWidgetTooltip, onToggleDesktopWidget)
                tool(.maximize2, strings.openInMainWindowTooltip, onOpenMainWindow)
                Menu { moreOptions } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(width: 30, height: 31).contentShape(Rectangle())
                }
                .menuStyle(.button).menuIndicator(.hidden).buttonStyle(.plain)
                .accessibilityLabel(strings.moreOptions).help(strings.moreOptions)
            }
            .foregroundStyle(Color(hex: 0xD2E7F2))
        }
        .padding(.leading, 17).padding(.trailing, 14)
        .frame(height: 76)
        .background {
            ZStack {
                LinearGradient(colors: [Color(hex: 0x081F2D), Color(hex: 0x081829), Color(hex: 0x102434)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(colors: [Color(hex: 0x0F394B), .clear],
                               center: UnitPoint(x: 0.1, y: 0.6), startRadius: 0, endRadius: 145)
                PopoverWave(state: state)
            }
        }
    }

    @ViewBuilder private var moreOptions: some View {
        Button(strings.statusScreenshotOCR, action: onScreenshotOCR)
        Divider()
        Button(strings.menuSettings, action: onOpenSettings)
        if let onCheckForUpdates {
            Button(strings.statusCheckForUpdates, action: onCheckForUpdates)
        }
        Divider()
        Button(strings.menuQuitApp, action: onQuit)
    }

    private func tool(_ icon: LucideIcon.Name, _ title: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            LucideIcon(icon, size: 17).foregroundStyle(Color(hex: 0xD2E7F2))
        }
        .buttonStyle(GhostIconStyle(size: 30))
        .help(title).accessibilityLabel(title)
    }
}

/// Limit redraws to the wave and pause the timeline when the translator is idle.
private struct PopoverWave: View {
    let state: AssistantState
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        let active = !reduced && state != .idle
        TimelineView(.animation(minimumInterval: 1.0 / 24, paused: !active)) { timeline in
            let time = active ? timeline.date.timeIntervalSinceReferenceDate : 0
            Canvas { context, size in
                let speed: Double = state == .reading ? 2.8 : 1.5
                let phase = time * speed
                let fade = Gradient(stops: [
                    .init(color: .clear, location: 0),
                    .init(color: Color(hex: 0x1189C4, opacity: 0.22), location: 0.26),
                    .init(color: Color(hex: 0x00DFFF, opacity: 0.58), location: 0.44),
                    .init(color: Color(hex: 0x61F9FF, opacity: 0.82), location: 0.58),
                    .init(color: Color(hex: 0x498DF7, opacity: 0.48), location: 0.78),
                    .init(color: .clear, location: 1)
                ])
                let light = GraphicsContext.Shading.linearGradient(fade, startPoint: .zero,
                    endPoint: CGPoint(x: size.width, y: 0))
                for i in 0..<36 {
                    let k = Double(i) / 35
                    var path = Path()
                    for step in 0...76 {
                        let x = Double(step) * 2.5
                        let dx = x - 102
                        let envelope = exp(-dx * dx / 7200)
                        let ripple = 15 * sin(dx * 0.046 + phase + k * 3.9)
                            - 11 * cos(dx * 0.035 + phase * 0.6 - k * 2.4)
                        let y = 41 + 8 * sin(dx * 0.04 + phase * 0.7) + envelope * ripple + (k - 0.5) * 14
                        let point = CGPoint(x: x, y: y)
                        if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
                    }
                    let bright = i.isMultiple(of: 9)
                    context.opacity = bright ? 0.92 : 0.46
                    context.stroke(path, with: light, lineWidth: bright ? 0.9 : 0.5)
                }
            }
        }
        .frame(width: 190).offset(x: 28)
        .accessibilityHidden(true).allowsHitTesting(false)
    }
}
