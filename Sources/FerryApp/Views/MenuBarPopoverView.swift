import FerryCore
import SwiftUI

/// Dropdown panel under the menu bar icon: type, press Enter, read the result.
public struct MenuBarPopoverView: View {
    @Bindable public var session: TranslatorSession
    public var settingsStore: SettingsStore
    public var speechService: SpeechService
    public var updateService: AppUpdateService? = nil
    public var onScreenshotOCR: () -> Void = {}
    var onCheckForUpdates: (() -> Void)?
    var availableHeight: CGFloat = 800
    public var onOpenMainWindow: () -> Void
    public var onToggleDesktopWidget: () -> Void
    public var onOpenSettings: () -> Void
    public var onQuit: () -> Void
    public var onHeightChange: (CGFloat) -> Void = { _ in }

    static let width: CGFloat = 465
    static let idleHeight: CGFloat = 280
    @ViewState private var controlsHeight = Self.idleHeight
    @ViewState private var highlight = true
    @ViewState private var focusTrigger = 0

    private var lang: ResolvedAppLanguage { settingsStore.resolvedLanguage }
    private var l10n: L10n { L10n(lang) }
    private var hasSource: Bool { !session.sourceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    private var hasResult: Bool { !session.translatedText.isEmpty }
    private var state: AssistantState { AssistantState(session, speechService, prefix: "popover-") }

    var showsOutput: Bool {
        hasResult || session.isTranslating || session.errorMessage != nil ||
            (session.isComparing && (session.isComparisonTranslating || !session.comparisonText.isEmpty ||
                                     session.comparisonErrorMessage != nil))
    }

    public var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                PopoverHeader(
                    settingsStore: settingsStore, state: state,
                    onOpenMainWindow: onOpenMainWindow, onToggleDesktopWidget: onToggleDesktopWidget,
                    onScreenshotOCR: onScreenshotOCR, onOpenSettings: onOpenSettings,
                    onCheckForUpdates: onCheckForUpdates, onQuit: onQuit
                )
                if let updateService, updateService.shouldShowUpdateBanner {
                    UpdateBannerView(updateService: updateService, compact: true)
                        .padding(.horizontal, 16).padding(.top, 10)
                }
                PopoverLanguageBar(session: session, hasSource: hasSource, canSwap: hasResult && !session.isTranslating)
                input
                if !settingsStore.hasActiveAPIKey && !showsOutput {
                    HStack {
                        Label(l10n.missingAPIKeyTitle, systemImage: "key.fill")
                        Spacer()
                        Button(l10n.openSettings, action: onOpenSettings).buttonStyle(.link)
                    }
                    .foregroundStyle(Stage.textSecondary).font(.system(size: 12))
                    .padding(.horizontal, 18).padding(.bottom, 14)
                }
                if speechService.lastErrorMessage != nil {
                    SpeechErrorBanner(speechService: speechService)
                }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { controlsHeight = $0 }

            if showsOutput {
                results.transition(.opacity.combined(with: .offset(y: -8)))
            }
        }
        .frame(width: Self.width)
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self) { $0.size.height.rounded(.up) } action: { onHeightChange($0) }
        .background(Color.adaptive(light: NSColor(hex: 0xFDFEFE), dark: NSColor(hex: 0x0C1823)))
        .clipShape(RoundedRectangle(cornerRadius: 17))
        .tint(FerryTheme.accent)
        .animation(FerryMotion.animation(.easeOut(duration: 0.22)), value: showsOutput)
        .animation(FerryMotion.animation(.easeInOut(duration: 0.23)), value: session.isComparing)
        .ferryLocalized(lang)
        .onChange(of: hasSource) { wasNonEmpty, isNowNonEmpty in
            if wasNonEmpty && !isNowNonEmpty {
                speechService.stop()
                if session.isComparing { session.closeComparison() }
            }
        }
    }

    private var input: some View {
        VStack(spacing: 0) {
            SmartTextView(
                text: $session.sourceText, placeholder: l10n.popoverInputPlaceholder,
                submitOnEnter: true, fontSize: 16, focusTrigger: focusTrigger,
                preserveFormatting: settingsStore.settings.preserveFormattingEnabled,
                onPasteContent: { session.sourceFormat = $0.format },
                onSubmit: { session.translate() }
            )
            .popoverColors()
            .frame(height: 96)
            .padding(.top, 9)
            .padding(.horizontal, 9)
            .help(l10n.shiftReturnHint)

            HStack(spacing: 5) {
                if hasSource {
                    SpeakButton(speechService: speechService, id: "popover-source", text: session.speakableSourceText,
                                help: l10n.speakSource, size: 28)
                    IconButton(icon: .x, help: l10n.clear, size: 28) {
                        session.clear()
                        focusTrigger += 1
                    }
                    if session.sourceFormat == .richText { StructuredFormatBadge(compact: true) }
                } else {
                    PasteTranslationButton(
                        session: session, preserveFormatting: settingsStore.settings.preserveFormattingEnabled,
                        showsLabel: true
                    )
                    PopoverShortcut(icon: .scanText, title: l10n.screenshotAction, help: ocrHelp,
                                    action: onScreenshotOCR)
                }
                Spacer(minLength: 2)
                runButton
            }
            .padding(.leading, 11).padding(.trailing, 16).padding(.bottom, 16)
        }
    }

    private var ocrHelp: String {
        settingsStore.settings.screenshotOCREnabled
            ? l10n.screenshotOCRShortcutTooltip(settingsStore.settings.screenshotOCRShortcut.displayString)
            : l10n.screenshotOCRTooltip
    }

    private var runButton: some View {
        let busy = session.isTranslating
        let enabled = busy || hasSource
        return HStack(spacing: 0) {
            Button {
                if busy { session.cancel() } else { session.translate() }
            } label: {
                HStack(spacing: 10) {
                    Text(busy ? l10n.stop : l10n.runActionLabel(for: session.mode))
                    if busy {
                        LucideIcon(.square, size: 10, filled: true)
                    } else {
                        Image(systemName: "return").font(.system(size: 12)).opacity(0.8)
                    }
                }
                .padding(.leading, 14).padding(.trailing, 10)
                .frame(height: 33).contentShape(Rectangle())
            }
            .disabled(!enabled)
            .buttonStyle(PressScaleStyle())
            Rectangle().frame(width: 1, height: 15).opacity(0.29)
            Menu {
                ModeMenuItems(selection: session.modeSelection)
            } label: {
                LucideIcon(.chevronDown, size: 14)
                    .frame(width: 32, height: 33).contentShape(Rectangle())
            }
            .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
            .disabled(busy)
            .accessibilityLabel(l10n.modePickerTooltip).help(l10n.modePickerTooltip)
        }
        .font(.system(size: 13, weight: .semibold))
        .foregroundStyle(enabled ? FerryTheme.onAccent : FerryTheme.accent)
        .background(enabled ? FerryTheme.accent : FerryTheme.accent.opacity(0.11), in: RoundedRectangle(cornerRadius: 9))
        .animation(FerryMotion.animation(FerryMotion.quick), value: enabled)
    }

    // MARK: - Results

    private var results: some View {
        let comparing = session.isComparing
        let room = availableHeight - controlsHeight
        let height = Self.resultBodyLimit(room: room, comparing: comparing)
        return VStack(spacing: 0) {
            resultSection(secondary: false, limit: height)
            if comparing {
                resultSection(secondary: true, limit: height)
                    .transition(.opacity.combined(with: .offset(y: -8)))
            }
        }
    }

    // Reserve the 44 pt section header and cap the text viewport before enabling scrolling.
    static func resultBodyLimit(room: CGFloat, comparing: Bool) -> CGFloat {
        let section = comparing ? room / 2 : room
        return max(32, min(comparing ? 145 : 290, floor(section) - 44))
    }

    private func resultSection(secondary: Bool, limit: CGFloat) -> some View {
        let error = secondary ? session.comparisonErrorMessage : session.errorMessage
        let busy = secondary ? session.isComparisonTranslating : session.isTranslating
        let hasText = secondary ? !session.comparisonText.isEmpty : hasResult
        let cached = secondary ? session.isComparisonFromCache : session.isFromCache
        let tint = secondary ? (session.comparisonModel?.provider.tint ?? FerryTheme.accent) : FerryTheme.accent
        return VStack(spacing: 6) {
            HStack(spacing: 3) {
                if secondary {
                    ComparisonModelPicker(session: session, settingsStore: settingsStore, compact: true,
                                          onOpenSettings: onOpenSettings)
                        .frame(maxWidth: 120, alignment: .leading)
                } else if session.isComparing || session.isModelOverridden {
                    ProviderSymbol(kind: session.effectiveResultModel.provider)
                    Text(session.effectiveResultModel.model)
                        .font(.system(size: 12, weight: .medium))
                        .lineLimit(1).truncationMode(.middle)
                } else {
                    ResultHeading(mode: session.mode)
                }
                if cached && !busy && hasText { CachedResultBadge(compact: true) }
                Spacer(minLength: 1)
                if secondary {
                    if busy {
                        Button(l10n.stop) { session.cancelComparison() }.buttonStyle(.plain)
                    } else if hasText {
                        Button(l10n.adoptComparisonButton) { session.adoptComparisonResult() }
                            .buttonStyle(GlassButtonStyle(height: 22))
                            .help(l10n.adoptComparisonTooltip)
                    }
                } else if session.canHighlight {
                    DifferenceToggle(enabled: $highlight)
                }
                if hasText && error == nil {
                    resultActions(secondary: secondary, busy: busy, cached: cached)
                } else if secondary && !busy {
                    retry(secondary: true, cached: cached)
                }
                if secondary {
                    IconButton(icon: .x, help: l10n.closeCompareTooltip, size: 22) { session.closeComparison() }
                }
            }
            .frame(height: 26)
            .padding(.top, 12)
            .padding(.horizontal, 18)

            PopoverResultBody(limit: limit) {
                if let error {
                    ErrorBannerView(message: error, showSettingsAction: error.contains("API Key") || error.contains("401"),
                                    onOpenSettings: onOpenSettings)
                } else if hasText {
                    ComparisonText(session: session, secondary: secondary, highlight: highlight,
                                   fontSize: 16, lineSpacing: 4)
                } else if busy {
                    HStack(spacing: 6) {
                        ProgressView().controlSize(.small)
                        Text(l10n.translatingEllipsis)
                    }
                    .font(.system(size: 12.5))
                    .foregroundStyle(Stage.textSecondary)
                } else {
                    Text(l10n.emptyTranslation).foregroundStyle(Stage.textSecondary)
                }
            }
        }
        .background(LinearGradient(colors: [tint.opacity(0.065), tint.opacity(0.015)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .overlay(alignment: .topLeading) {
            ZStack(alignment: .topLeading) {
                Rectangle().fill(Stage.controlStroke).frame(height: 1)
                Rectangle().fill(tint.opacity(0.75))
                    .frame(width: busy ? 84 : 43, height: 2).padding(.leading, 18)
                    .animation(FerryMotion.animation(FerryMotion.quick), value: busy)
            }
        }
    }

    @ViewBuilder private func resultActions(secondary: Bool, busy: Bool, cached: Bool) -> some View {
        if !busy {
            if !secondary {
                if !session.isComparing {
                    CompareToggleButton(session: session, settingsStore: settingsStore, size: 24)
                }
                QuickModelSwitchMenu(session: session, settingsStore: settingsStore, showCompareOption: !session.isComparing,
                                     size: 24, onOpenSettings: onOpenSettings)
            }
            retry(secondary: secondary, cached: cached)
        }
        if !secondary && (session.hasStructuredOutput || session.hasStructuredComparisonOutput) {
            MarkdownModeToggleButton(showRawMarkdown: $session.showRawMarkdown, size: 24)
        }
        SpeakButton(
            speechService: speechService, id: secondary ? "popover-compare-result" : "popover-result",
            text: secondary ? session.speakableComparisonText : session.speakableTranslatedText,
            languageHint: session.outputLanguageHint, help: l10n.speakTranslation, size: 24
        )
        CopyResultButton(
            copied: secondary ? session.comparisonCopiedRecently : session.copiedRecently,
            disabled: false, size: 24,
            autoFormat: secondary ? session.resolvedComparisonCopyFormat : session.resolvedAutoCopyFormat,
            isStructured: secondary ? session.hasStructuredComparisonOutput : session.hasStructuredOutput,
            onCopyFormat: { copy(secondary: secondary, format: $0) }
        ) {
            copy(secondary: secondary, format: .auto)
        }
        .withLabel(!secondary, inline: true)
    }

    private func retry(secondary: Bool, cached: Bool) -> some View {
        RetranslateButton(size: 24, bypassCache: cached, disabled: !hasSource) {
            if secondary { session.retranslateComparison(bypassCache: true) }
            else { session.retranslate(bypassCache: true) }
        }
    }

    private func copy(secondary: Bool, format: OutputCopyFormat) {
        if secondary { session.copyComparisonTranslation(as: format) }
        else { session.copyTranslation(as: format) }
    }
}

// Only the source and picker state affect language detection, not each streamed token.
private struct PopoverLanguageBar: View {
    let session: TranslatorSession
    let hasSource: Bool
    let canSwap: Bool
    @Environment(\.appLanguage) private var lang
    private var l10n: L10n { L10n(lang) }

    private var targetName: String {
        if session.mode.preservesSourceLanguage(for: session.targetLanguage) {
            return l10n.keepSourceLanguageLabel
        }
        if !hasSource && session.targetLanguage == .auto {
            return l10n.automaticLanguagePair
        }
        return session.targetLanguage.resolvedTarget(for: session.sourceText).displayName(in: lang)
    }

    var body: some View {
        HStack(spacing: 6) {
            Text(LanguageDetection.displayName(for: session.sourceText, in: lang) ?? l10n.autoDetectLanguage)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Stage.textSecondary)
            if canSwap {
                IconButton(icon: .arrowLeftRight, help: l10n.swapPopoverTooltip, size: 27) {
                    session.swapWithTranslation()
                }
            } else {
                LucideIcon(.arrowRight, size: 16).foregroundStyle(Stage.textTertiary)
                    .frame(width: 27, height: 27).accessibilityHidden(true)
            }
            LanguagePickerControl(selection: session.targetLanguageSelection, compact: true)
                .resolvedLabel(targetName)
            Spacer(minLength: 2)
            if hasSource {
                Text(l10n.characterCount(session.sourceText.count))
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(Stage.textTertiary)
            }
        }
        .lineLimit(1)
        .frame(height: 50)
        .overlay(alignment: .bottom) { Rectangle().fill(Stage.controlStroke).frame(height: 1) }
        .padding(.horizontal, 18)
    }
}

private struct PopoverResultBody<Content: View>: View {
    let limit: CGFloat
    @ViewBuilder var content: Content
    @ViewState private var measured: CGFloat = 40

    var body: some View {
        ScrollView {
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 18)
                .padding(.bottom, 16)
                .onGeometryChange(for: CGFloat.self) { $0.size.height.rounded(.up) } action: { measured = $0 }
        }
        .scrollDisabled(measured <= limit)
        .frame(height: min(max(40, measured), limit))
    }
}

#if DEBUG
#Preview("菜单栏快译") {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("FerryPreview", isDirectory: true)
    let store = SettingsStore(directory: dir)
    let service = LLMTranslatorService()
    let session = TranslatorSession(settingsStore: store, translatorService: service)
    let speech = SpeechService(settingsStore: store)
    MenuBarPopoverView(
        session: session,
        settingsStore: store,
        speechService: speech,
        onOpenMainWindow: {},
        onToggleDesktopWidget: {},
        onOpenSettings: {},
        onQuit: {}
    )
}
#endif
