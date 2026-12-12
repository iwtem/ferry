import FerryCore
import SwiftUI

/// Compact floating mini-window that rests on the desktop for direct typing and instant translation.
public struct DesktopMiniWidgetView: View {
    @Bindable public var session: TranslatorSession
    public var settingsStore: SettingsStore
    public var speechService: SpeechService
    public var onToggleAlwaysOnTop: (Bool) -> Void
    public var onOpenInMainWindow: () -> Void
    public var onOpenSettings: () -> Void
    public var onClose: () -> Void

    static let size = CGSize(width: 332, height: 348)
    private let focusTrigger: Int = 1

    public init(
        session: TranslatorSession,
        settingsStore: SettingsStore,
        speechService: SpeechService,
        onToggleAlwaysOnTop: @escaping (Bool) -> Void,
        onOpenInMainWindow: @escaping () -> Void,
        onOpenSettings: @escaping () -> Void,
        onClose: @escaping () -> Void
    ) {
        self.session = session
        self.settingsStore = settingsStore
        self.speechService = speechService
        self.onToggleAlwaysOnTop = onToggleAlwaysOnTop
        self.onOpenInMainWindow = onOpenInMainWindow
        self.onOpenSettings = onOpenSettings
        self.onClose = onClose
    }

    private var hasSource: Bool {
        !session.sourceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var lang: ResolvedAppLanguage { settingsStore.resolvedLanguage }
    private var l10n: L10n { L10n(lang) }

    public var body: some View {
        VStack(spacing: 8) {
            // Draggable top bar
            HStack(spacing: 6) {
                FerryMark()
                LanguagePickerControl(selection: $session.targetLanguage, compact: true)

                Spacer()

                Button {
                    let next = !settingsStore.settings.desktopWidgetAlwaysOnTop
                    settingsStore.settings.desktopWidgetAlwaysOnTop = next
                    onToggleAlwaysOnTop(next)
                } label: {
                    LucideIcon(.pin, size: 13, filled: settingsStore.settings.desktopWidgetAlwaysOnTop)
                }
                .buttonStyle(HoverIconButtonStyle(isOn: settingsStore.settings.desktopWidgetAlwaysOnTop, size: 24))
                .help(settingsStore.settings.desktopWidgetAlwaysOnTop ? l10n.widgetPinnedTooltip : l10n.widgetUnpinnedTooltip)

                Button(action: onOpenInMainWindow) {
                    LucideIcon(.maximize2, size: 13)
                }
                .buttonStyle(HoverIconButtonStyle(size: 24))
                .help(l10n.expandMainWindowTooltip)

                Button(action: onClose) {
                    LucideIcon(.x, size: 13.5)
                }
                .buttonStyle(HoverIconButtonStyle(size: 24))
                .help(l10n.hideMiniWidgetTooltip)
            }

            .padding(.horizontal, 4)
            .padding(.bottom, 7)
            .background(WindowDragArea())
            .overlay(alignment: .bottom) { Stage.hairline.frame(height: 1) }

            // Input box
            SmartTextView(
                text: $session.sourceText,
                placeholder: l10n.widgetInputPlaceholder,
                submitOnEnter: true,
                fontSize: 14.5,
                focusTrigger: focusTrigger,
                preserveFormatting: settingsStore.settings.preserveFormattingEnabled,
                onPasteContent: { captured in
                    session.sourceFormat = captured.format
                },
                onSubmit: {
                    session.translate()
                }
            )
            .frame(height: 85)
            HStack(spacing: 4) {
                SpeakButton(speechService: speechService, id: "widget-source", text: session.speakableSourceText,
                            help: l10n.speakSource, size: 24)
                PasteTranslationButton(session: session, preserveFormatting: settingsStore.settings.preserveFormattingEnabled)
                if hasSource {
                    IconButton(icon: .circleX, help: l10n.clear, size: 24) { session.clear() }
                }
                Spacer()
                Text(l10n.characterCount(session.sourceText.count))
                    .font(.system(size: 11))
                    .foregroundStyle(Stage.textTertiary)
                if session.isTranslating {
                    Button(l10n.stop) { session.cancel() }
                        .buttonStyle(GlassButtonStyle(height: 26))
                } else {
                    Button(l10n.runActionLabel(for: session.mode)) { session.translate() }
                        .buttonStyle(GlassButtonStyle(kind: .glow, height: 26))
                        .disabled(!hasSource)
                }
            }
            .padding(.horizontal, 4)

            // Translation output
            let hasOutput = !session.translatedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            if let error = session.errorMessage {
                ErrorBannerView(
                    message: error,
                    showSettingsAction: error.contains("API Key") || error.contains("401"),
                    onOpenSettings: onOpenSettings
                )
            } else {
                VStack(spacing: 0) {
                    HStack {
                        ResultHeading(mode: session.mode)
                        Spacer()
                        if session.isFromCache && hasOutput && !session.isTranslating {
                            CachedResultBadge(compact: true)
                        }
                    }
                    .padding(.horizontal, 11)
                    .padding(.top, 9)
                    ScrollView {
                        VStack(alignment: .leading, spacing: 4) {
                            if session.translatedText.isEmpty && session.isTranslating {
                                HStack(spacing: 6) {
                                    ProgressView()
                                        .controlSize(.mini)
                                    Text(l10n.translatingEllipsis)
                                        .font(.system(size: 12))
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 4)
                            } else if session.translatedText.isEmpty {
                                Text(l10n.widgetEmptyOutput)
                                    .font(.system(size: 12))
                                    .foregroundStyle(.tertiary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            } else {
                                StructuredResultView(
                                    text: session.translatedText,
                                    fontSize: 14.5,
                                    lineSpacing: 3,
                                    showRawMarkdown: session.showRawMarkdown
                                )
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 11)
                        .padding(.top, 8)
                        .padding(.bottom, 2)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    HStack(spacing: 2) {
                        if hasOutput && !session.isTranslating {
                            QuickModelSwitchMenu(
                                session: session,
                                settingsStore: settingsStore,
                                showCompareOption: false,
                                chipStyle: true,
                                size: 24,
                                onOpenSettings: onOpenSettings
                            )
                        }
                        Spacer(minLength: 2)
                        if hasOutput && !session.isTranslating {
                            RetranslateButton(size: 24, bypassCache: session.isFromCache) {
                                session.retranslate(bypassCache: true)
                            }
                        }
                        if hasOutput && session.hasStructuredOutput {
                            MarkdownModeToggleButton(showRawMarkdown: $session.showRawMarkdown, size: 24)
                        }
                        SpeakButton(
                            speechService: speechService,
                            id: "widget-result",
                            text: session.speakableTranslatedText,
                            languageHint: session.outputLanguageHint,
                            help: l10n.speakTranslation,
                            size: 24
                        )
                        CopyResultButton(
                            copied: session.copiedRecently,
                            disabled: !hasOutput,
                            size: 24,
                            autoFormat: session.resolvedAutoCopyFormat,
                            isStructured: session.hasStructuredOutput,
                            onCopyFormat: { format in
                                session.copyTranslation(as: format)
                            }
                        ) {
                            session.copyTranslation()
                        }
                    }
                    .padding(.horizontal, 5)
                    .padding(.bottom, 5)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .modifier(ResultSurface())
            }

            SpeechErrorBanner(speechService: speechService)

            // Compact footer
            HStack(spacing: 6) {
                ModePickerControl(selection: $session.mode, compact: true)

                Spacer()

                IconButton(icon: .settings, help: l10n.settings, action: onOpenSettings)
            }
        }
        .padding(9)
        .frame(width: Self.size.width, height: Self.size.height)
        .background(Stage.background)
        .tint(FerryTheme.accent)
        .ferryLocalized(lang)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .onChange(of: session.targetLanguage) { _, _ in
            if hasSource {
                session.translate()
            }
        }
        .onChange(of: session.mode) { _, _ in
            if hasSource {
                session.translate()
            }
        }
        .onChange(of: hasSource) { wasNonEmpty, isNowNonEmpty in
            if wasNonEmpty && !isNowNonEmpty {
                speechService.stop()
            }
        }
    }
}

#if DEBUG
#Preview("桌面迷你小窗") {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("FerryPreview", isDirectory: true)
    let store = SettingsStore(directory: dir)
    let service = LLMTranslatorService()
    let session = TranslatorSession(settingsStore: store, translatorService: service)
    let speech = SpeechService(settingsStore: store)
    DesktopMiniWidgetView(
        session: session,
        settingsStore: store,
        speechService: speech,
        onToggleAlwaysOnTop: { _ in },
        onOpenInMainWindow: {},
        onOpenSettings: {},
        onClose: {}
    )
}
#endif
