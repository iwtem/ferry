import FerryCore
import SwiftUI

struct DesktopAssistant: View {
    static let size = CGSize(width: 156, height: 186)
    let session: TranslatorSession
    let settingsStore: SettingsStore
    let speechService: SpeechService
    let expand: () -> Void
    let hide: () -> Void
    @ViewState private var hovering = false

    var body: some View {
        let strings = L10n(settingsStore.resolvedLanguage)
        let state = AssistantState(session, speechService, prefix: "widget-")
        VStack(spacing: 8) {
            Button(action: expand) {
                Hologram(size: 132, state: state, orbit: true)
                    .overlay(alignment: .bottom) {
                        SignalWave(state: state).frame(width: 40, height: 14).padding(.bottom, 10)
                    }
                    .scaleEffect(hovering ? 1.045 : 1)
                    .animation(FerryMotion.animation(FerryMotion.spring), value: hovering)
                    .contentShape(Circle())
            }
            .buttonStyle(PressScaleStyle())
            .onHover { hovering = $0 }
            .accessibilityLabel(strings.expandWidget)
            .help(strings.expandWidget)
            .contextMenu {
                Button(strings.expandWidget, action: expand)
                Button(strings.statusHideMiniWidget, action: hide)
            }
            Text(state == .idle ? strings.brandName : state.title(strings))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white)
                .padding(.horizontal, 12).padding(.vertical, 5)
                .background(Color(hex: 0x06151E, opacity: 0.9), in: Capsule())
                .background(WindowDragArea())
                .help(strings.dragToMoveTooltip)
        }
        .frame(width: Self.size.width, height: Self.size.height)
    }
}
