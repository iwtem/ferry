import AppKit
import FerryCore
import Observation
import SwiftUI

@MainActor
@Observable
public final class MainWindowUIState {
    public var showHistory: Bool = true
    var sideBySide = false
    public var focusTrigger: Int = 1
    /// Accumulated rotation of the swap button's arrows (animates on every swap).
    public var swapRotation: Double = 0

    public init() {}
}

public struct MainWindowView: View {
    @Bindable public var session: TranslatorSession
    public var settingsStore: SettingsStore
    public var copyMonitor: GlobalCopyMonitor
    public var speechService: SpeechService
    public var updateService: AppUpdateService?
    public var uiState: MainWindowUIState
    public var onScreenshotOCR: () -> Void
    public var onPasteImageOCR: (CGImage) -> Void
    public var onToggleDesktopWidget: () -> Void
    public var onOpenSettings: () -> Void
    public var onOpenScreenRecordingSettings: () -> Void

    public init(
        session: TranslatorSession,
        settingsStore: SettingsStore,
        copyMonitor: GlobalCopyMonitor,
        speechService: SpeechService,
        updateService: AppUpdateService? = nil,
        uiState: MainWindowUIState,
        onScreenshotOCR: @escaping () -> Void = {},
        onPasteImageOCR: @escaping (CGImage) -> Void = { _ in },
        onToggleDesktopWidget: @escaping () -> Void,
        onOpenSettings: @escaping () -> Void,
        onOpenScreenRecordingSettings: @escaping () -> Void = {}
    ) {
        self.session = session
        self.settingsStore = settingsStore
        self.copyMonitor = copyMonitor
        self.speechService = speechService
        self.updateService = updateService
        self.uiState = uiState
        self.onScreenshotOCR = onScreenshotOCR
        self.onPasteImageOCR = onPasteImageOCR
        self.onToggleDesktopWidget = onToggleDesktopWidget
        self.onOpenSettings = onOpenSettings
        self.onOpenScreenRecordingSettings = onOpenScreenRecordingSettings
    }

    private var hasSource: Bool {
        !session.sourceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var hasResult: Bool {
        !session.translatedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var hasComparisonResult: Bool {
        !session.comparisonText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var lang: ResolvedAppLanguage { settingsStore.resolvedLanguage }
    private var l10n: L10n { L10n(lang) }

    public var body: some View {
        HStack(spacing: 0) {
            if uiState.showHistory {
                historySidebar
                    .frame(width: 214)
                Rectangle().fill(Stage.hairline).frame(width: 1)
            }

            VStack(spacing: 0) {
                header
                Rectangle().fill(Stage.hairline).frame(height: 1)
                languageBar
                workspace
                    .padding(.horizontal, 14)
                    .padding(.bottom, 14)
                if let updateService {
                    UpdateBannerView(updateService: updateService)
                        .padding(.horizontal, 14)
                }
                if settingsStore.settings.doubleCopyEnabled && !copyMonitor.isAccessibilityTrusted {
                    permissionNotice
                        .padding(.horizontal, 14)
                        .padding(.bottom, 10)
                }
                SpeechErrorBanner(speechService: speechService)
            }
        }
        .frame(minWidth: 760, minHeight: 460)
        .background(Stage.background)
        .ignoresSafeArea(.container, edges: .top)
        .tint(FerryTheme.accent)
        .ferryLocalized(lang)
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

    // MARK: - Header

    static let headerHeight: CGFloat = 55

    private var workspace: some View {
        let layout = split ? AnyLayout(HStackLayout(spacing: 12)) : AnyLayout(VStackLayout(spacing: 14))
        return layout {
            sourceCard
            VStack(spacing: 0) {
                resultHeader
                HStack(spacing: 0) {
                    resultCard
                    if session.isComparing {
                        Rectangle().fill(Stage.hairline).frame(width: 1)
                        comparisonCard
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .modifier(ResultSurface())
        }
    }

    private var split: Bool { uiState.sideBySide && !session.isComparing }

    private var sidebarButton: some View {
        Button {
            uiState.showHistory.toggle()
        } label: {
            Image(systemName: "sidebar.left")
        }
        .buttonStyle(HoverIconButtonStyle())
        .help(l10n.historyTooltip)
        .accessibilityLabel(l10n.historyTooltip)
    }

    private var header: some View {
        HStack(spacing: 5) {
            if !uiState.showHistory {
                sidebarButton
                Button(action: newTranslation) { Image(systemName: "plus") }
                    .buttonStyle(HoverIconButtonStyle())
                    .keyboardShortcut("n", modifiers: .command)
                    .help(l10n.newTranslation)
                    .accessibilityLabel(l10n.newTranslation)
            }
            ModePillStrip(selection: $session.mode)
            Spacer(minLength: 4)
            if !session.isComparing {
                let help = split ? l10n.stacked : l10n.sideBySide
                Button {
                    uiState.sideBySide.toggle()
                } label: {
                    Image(systemName: split ? "rectangle.split.1x2" : "rectangle.split.2x1")
                }
                .buttonStyle(HoverIconButtonStyle(isOn: split))
                .help(help)
                .accessibilityLabel(help)
                Rectangle().fill(Stage.hairline).frame(width: 1, height: 16)
            }
            IconButton(
                icon: .scanText,
                help: settingsStore.settings.screenshotOCREnabled
                    ? l10n.screenshotOCRShortcutTooltip(settingsStore.settings.screenshotOCRShortcut.displayString)
                    : l10n.screenshotOCRTooltip,
                size: 29, action: onScreenshotOCR
            )
            IconButton(icon: .pictureInPicture2, help: l10n.miniWidgetTooltip, size: 29, action: onToggleDesktopWidget)
            IconButton(icon: .settings, help: l10n.settingsShortcutHelp, size: 29, action: onOpenSettings)
        }
        .padding(.leading, uiState.showHistory ? 18 : 84)
        .padding(.trailing, 16)
        .frame(height: Self.headerHeight)
        .background(WindowDragArea())
    }

    private var languageBar: some View {
        HStack(spacing: 6) {
            if let detected = LanguageDetection.displayName(for: session.sourceText, in: lang) {
                Text(detected)
                    .font(.system(size: 14, weight: .semibold))
                    .help(l10n.detectedSourceLanguage(detected))
                ViewThatFits(in: .horizontal) {
                    Text(l10n.autoDetectLanguage)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Stage.textTertiary)
                        .fixedSize()
                    Color.clear.frame(width: 0, height: 0)
                }
                .layoutPriority(-1)
            } else {
                Text(l10n.autoDetectLanguage)
                    .font(.system(size: 14, weight: .semibold))
            }
            Button {
                withAnimation(FerryMotion.animation(FerryMotion.spring)) {
                    uiState.swapRotation += 180
                    session.swapWithTranslation()
                }
            } label: {
                LucideIcon(.arrowLeftRight, size: 15)
                    .rotationEffect(.degrees(uiState.swapRotation))
            }
            .buttonStyle(HoverIconButtonStyle(size: 30))
            .disabled(!hasResult || session.isTranslating)
            .help(l10n.swapMainTooltip)
            LanguagePickerControl(selection: $session.targetLanguage)
                .resolvedLabel(autoTargetLabel)
            Spacer(minLength: 2)
            ModelMenu(settingsStore: settingsStore, onOpenSettings: onOpenSettings)
        }
        .lineLimit(1)
        .padding(.horizontal, 26)
        .padding(.vertical, 12)
    }

    private var autoTargetLabel: String? {
        guard session.targetLanguage == .auto else { return nil }
        if session.mode.preservesSourceLanguage(for: session.targetLanguage) {
            return l10n.keepSourceLanguageLabel
        }
        guard hasResult || session.isTranslating else { return nil }
        return session.resolvedLanguage.displayName(in: lang)
    }

    private var resultHeader: some View {
        HStack(spacing: 9) {
            ResultHeading(mode: session.mode)
            Spacer(minLength: 2)
            if hasResult && session.hasStructuredOutput {
                MarkdownModeToggleButton(showRawMarkdown: $session.showRawMarkdown, size: 26)
            }
            if hasResult && !session.isTranslating {
                QuickModelSwitchMenu(
                    session: session,
                    settingsStore: settingsStore,
                    showCompareOption: !session.isComparing,
                    size: 26,
                    onOpenSettings: onOpenSettings
                )
                CompareToggleButton(session: session, settingsStore: settingsStore)
                    .withLabel(!split)
                RetranslateButton(size: 26, bypassCache: session.isFromCache) {
                    session.retranslate(bypassCache: true)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
    }

    // MARK: - Source

    private var sourceCard: some View {
        VStack(spacing: 0) {
            SmartTextView(
                text: $session.sourceText,
                placeholder: l10n.mainInputPlaceholder,
                submitOnEnter: false,
                fontSize: 18,
                focusTrigger: uiState.focusTrigger,
                preserveFormatting: settingsStore.settings.preserveFormattingEnabled,
                onPasteContent: { captured in
                    session.sourceFormat = captured.format
                },
                onSubmit: {
                    session.translate()
                }
            )
            .padding(.horizontal, 8)
            .padding(.top, 6)

            HStack(spacing: split ? 3 : 8) {
                SpeakButton(
                    speechService: speechService,
                    id: "main-source",
                    text: session.speakableSourceText,
                    help: l10n.speakSource
                )

                PasteTranslationButton(
                    session: session,
                    preserveFormatting: settingsStore.settings.preserveFormattingEnabled,
                    onImage: onPasteImageOCR
                )
                if !session.sourceText.isEmpty {
                    IconButton(icon: .circleX, help: l10n.clear) {
                        session.clear()
                    }
                }

                Spacer(minLength: 2)
                if session.sourceFormat == .richText && hasSource && !split {
                    StructuredFormatBadge(compact: true)
                }
                ViewThatFits(in: .horizontal) {
                    Text(l10n.characterCount(session.sourceText.count)).fixedSize()
                    Text(session.sourceText.count.formatted()).fixedSize()
                    Color.clear.frame(width: 0, height: 0)
                }
                .font(.system(size: 11.5))
                .monospacedDigit()
                .foregroundStyle(Stage.textTertiary)
                .layoutPriority(-1)

                Group {
                    if session.isTranslating {
                        Button(role: .cancel) {
                            session.cancel()
                        } label: {
                            HStack(spacing: 6) {
                                LucideIcon(.square, size: 10.5, filled: true)
                                Text(l10n.stop)
                            }
                        }
                        .buttonStyle(GlassButtonStyle(height: 30))
                    } else {
                        Button {
                            session.translate()
                        } label: {
                            HStack(spacing: 6) {
                                Text(l10n.runActionLabel(for: session.mode))
                                if !split { Text("⌘ ↵").font(.system(size: 11)).opacity(0.85) }
                            }
                            .padding(.horizontal, 4)
                        }
                        .buttonStyle(GlassButtonStyle(kind: .glow, hue: .teal, height: 33))
                        .keyboardShortcut(.return, modifiers: .command)
                        .disabled(!hasSource)
                        .help(l10n.runActionShortcutHelp(for: session.mode))
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 5)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(FerryMotion.animation(FerryMotion.quick), value: session.isTranslating)
        .animation(FerryMotion.animation(FerryMotion.quick), value: session.sourceText.isEmpty)
    }

    // MARK: - Result

    private var resultCard: some View {
        VStack(spacing: 0) {
            if session.isComparing {
                HStack(spacing: 6) {
                    Circle()
                        .fill(FerryTheme.accent)
                        .frame(width: 5.5, height: 5.5)
                    Text(session.effectiveResultModel.displayLabel(in: lang))
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .frame(height: 36)

                Rectangle().fill(Stage.hairline).frame(height: 1)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if let error = session.errorMessage {
                        if session.needsScreenRecordingPermission {
                            ErrorBannerView(
                                message: error,
                                actionTitle: l10n.openScreenRecordingSettings,
                                onAction: onOpenScreenRecordingSettings
                            )
                        } else {
                            ErrorBannerView(
                                message: error,
                                showSettingsAction: error.contains("API Key") || error.contains("401"),
                                onOpenSettings: onOpenSettings
                            )
                        }
                    } else if session.isRecognizingOCR {
                        HStack(spacing: 8) {
                            ProgressView().controlSize(.small)
                            Text(l10n.recognizingOCREllipsis)
                                .font(.system(size: 13.5))
                                .foregroundStyle(.secondary)
                        }
                    } else if !hasResult && !session.isTranslating {
                        emptyResult
                    } else if !hasResult && session.isTranslating {
                        HStack(spacing: 8) {
                            ProgressView().controlSize(.small)
                            Text(l10n.providerTranslating(session.effectiveResultModel.provider))
                                .font(.system(size: 13.5))
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        StructuredResultView(
                            text: session.translatedText,
                            fontSize: session.isComparing ? 16 : 19,
                            lineSpacing: 6,
                            showRawMarkdown: session.showRawMarkdown
                        )
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, session.isComparing ? 10 : 12)
                .padding(.bottom, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .animation(FerryMotion.animation(FerryMotion.quick), value: hasResult)
                .animation(FerryMotion.animation(FerryMotion.quick), value: session.errorMessage)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if hasResult || session.isTranslating {
                resultFooter
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var resultFooter: some View {
        HStack(spacing: 8) {
            if session.isComparing && hasResult && !session.isTranslating {
                Button(l10n.adoptComparisonButton) { session.closeComparison() }
                    .buttonStyle(GlassButtonStyle(height: 24))
            }
            if session.isTranslating {
                ProgressView().controlSize(.mini)
                Text(l10n.generating)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            } else if hasResult {
                if session.isFromCache {
                    CachedResultBadge()
                }
                if session.isModelOverridden && !session.isComparing {
                    ModelOverrideBadge(model: session.effectiveResultModel.model)
                }
            }
            Spacer()
            HStack(spacing: 4) {
                SpeakButton(
                    speechService: speechService,
                    id: "main-result",
                    text: session.speakableTranslatedText,
                    languageHint: session.outputLanguageHint,
                    help: l10n.speakTranslation
                )
                CopyResultButton(
                    copied: session.copiedRecently,
                    disabled: !hasResult,
                    autoFormat: session.resolvedAutoCopyFormat,
                    isStructured: session.hasStructuredOutput,
                    onCopyFormat: { format in
                        session.copyTranslation(as: format)
                    }
                ) {
                    session.copyTranslation()
                }
                .withLabel(!session.isComparing && !split)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
    }

    private var comparisonCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                ComparisonModelPicker(
                    session: session,
                    settingsStore: settingsStore,
                    onOpenSettings: onOpenSettings
                )
                Spacer(minLength: 4)
                Button {
                    withAnimation(FerryMotion.animation(FerryMotion.spring)) {
                        session.closeComparison()
                    }
                } label: {
                    LucideIcon(.x, size: 12.5)
                }
                .buttonStyle(HoverIconButtonStyle(size: 22))
                .help(l10n.closeCompareTooltip)
                .accessibilityLabel(l10n.closeCompareTooltip)
            }
            .padding(.horizontal, 12)
            .frame(height: 36)

            Rectangle().fill(Stage.hairline).frame(height: 1)

            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    if let error = session.comparisonErrorMessage {
                        ErrorBannerView(
                            message: error,
                            showSettingsAction: error.contains("API Key") || error.contains("401"),
                            onOpenSettings: onOpenSettings
                        )
                    } else if !hasComparisonResult && session.isComparisonTranslating {
                        HStack(spacing: 8) {
                            ProgressView().controlSize(.small)
                            Text(l10n.providerTranslating(session.comparisonModel?.provider ?? settingsStore.settings.activeProvider))
                                .font(.system(size: 13))
                                .foregroundStyle(.secondary)
                        }
                    } else if hasComparisonResult {
                        StructuredResultView(
                            text: session.comparisonText,
                            fontSize: 16,
                            lineSpacing: 6,
                            showRawMarkdown: session.showRawMarkdown
                        )
                    } else {
                        Text(l10n.translationPlaceholder)
                            .font(.system(size: 14.5))
                            .foregroundStyle(.tertiary)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 10)
                .padding(.bottom, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack(spacing: 8) {
                if session.isComparisonTranslating {
                    ProgressView().controlSize(.mini)
                    Text(l10n.generating)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                } else if hasComparisonResult {
                    Button(l10n.adoptComparisonButton) {
                        session.adoptComparisonResult()
                    }
                    .buttonStyle(GlassButtonStyle(height: 24))
                    .help(l10n.adoptComparisonTooltip)
                    if session.isComparisonFromCache {
                        CachedResultBadge()
                    }
                }
                Spacer()
                HStack(spacing: 4) {
                    if session.isComparisonTranslating {
                        Button(l10n.stop) {
                            session.cancelComparison()
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.red)
                    } else {
                        RetranslateButton(
                            size: 26,
                            bypassCache: session.isComparisonFromCache,
                            disabled: !hasSource
                        ) {
                            session.retranslateComparison(bypassCache: true)
                        }
                    }
                    if hasComparisonResult && session.hasStructuredComparisonOutput {
                        MarkdownModeToggleButton(showRawMarkdown: $session.showRawMarkdown, size: 26)
                    }
                    SpeakButton(
                        speechService: speechService,
                        id: "main-compare-result",
                        text: session.speakableComparisonText,
                        languageHint: session.outputLanguageHint,
                        help: l10n.speakTranslation
                    )
                    CopyResultButton(
                        copied: session.comparisonCopiedRecently,
                        disabled: !hasComparisonResult,
                        autoFormat: session.resolvedComparisonCopyFormat,
                        isStructured: session.hasStructuredComparisonOutput,
                        onCopyFormat: { format in
                            session.copyComparisonTranslation(as: format)
                        }
                    ) {
                        session.copyComparisonTranslation()
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var emptyResult: some View {
        if settingsStore.hasActiveAPIKey {
            VStack(spacing: 7) {
                Image(systemName: "sailboat").font(.system(size: 25))
                    .foregroundStyle(FerryTheme.accent.opacity(0.6))
                Text(l10n.emptyTranslation)
                    .font(.system(size: 13))
                    .foregroundStyle(Stage.textTertiary)
            }
            .frame(maxWidth: .infinity)
        } else {
            VStack(spacing: 9) {
                Label(l10n.missingAPIKeyTitle, systemImage: "key")
                    .font(.system(size: 14, weight: .medium))
                Button(l10n.openSettings, action: onOpenSettings)
                    .buttonStyle(GlassButtonStyle(kind: .glow, height: 30))
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var permissionNotice: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            Text(l10n.permissionNoticeText)
                .font(.system(size: 12))
            Spacer()
            Button(l10n.permissionNoticeAction) {
                copyMonitor.openAccessibilitySettings()
            }
            .buttonStyle(GlassButtonStyle(height: 24))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .glassSurface(cornerRadius: 10, fill: Stage.glassFill)
        .transition(.opacity.combined(with: .move(edge: .bottom)))
    }

    // MARK: - History

    private func newTranslation() {
        session.closeComparison()
        session.clear()
        uiState.focusTrigger += 1
    }

    private var historySidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Spacer()
                sidebarButton
            }
            .frame(height: Self.headerHeight)
            .background(WindowDragArea())
            SidebarBrand()
                .padding(.top, 10)
            Button(action: newTranslation) {
                HStack(spacing: 8) {
                    Image(systemName: "plus")
                    Text(l10n.newTranslation)
                    Spacer(minLength: 0)
                    Text("⌘N").font(.system(size: 11)).foregroundStyle(Stage.textSecondary)
                }
                .foregroundStyle(FerryTheme.accentText)
            }
            .buttonStyle(GlassButtonStyle(height: 36))
            .keyboardShortcut("n", modifiers: .command)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 3) {
                    if settingsStore.recentRecords.isEmpty {
                        Text(l10n.historyEmpty)
                            .font(.system(size: 12))
                            .foregroundStyle(Stage.textSecondary)
                            .padding(8)
                    }
                    let groups = Dictionary(grouping: settingsStore.recentRecords) {
                        Calendar.current.startOfDay(for: $0.createdAt)
                    }
                    ForEach(groups.keys.sorted(by: >), id: \.self) { date in
                        HStack {
                            Text(historyDay(date))
                            Spacer()
                            if date == groups.keys.max() {
                                Button(l10n.clearHistory) { settingsStore.clearRecentRecords() }
                                    .buttonStyle(.plain)
                                    .help(l10n.translationHistory)
                            }
                        }
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Stage.textTertiary)
                        .padding(.horizontal, 8)
                        .padding(.top, 14)
                        .padding(.bottom, 4)
                        ForEach(groups[date] ?? []) { record in
                            historyRow(record)
                        }
                    }
                }
            }
            FerryLandscape().padding(.horizontal, -13)
        }
        .padding(.horizontal, 13)
        .background(Stage.sidebarFill)
    }

    private func historyDay(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) { return l10n.today }
        if Calendar.current.isDateInYesterday(date) { return l10n.yesterday }
        return date.formatted(.dateTime.month().day().locale(lang.locale))
    }

    private func preview(_ text: String) -> String {
        let prefix = String(text.prefix(160))
        return MarkdownDocument.hasStructure(prefix) ? MarkdownDocument.toPlainText(prefix) : prefix
    }

    private func historyRow(_ record: TranslationRecord) -> some View {
        let selected = session.mode == record.mode && session.sourceText == record.sourceText
            && session.translatedText == record.translatedText
        return Button {
            session.loadRecord(record)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(preview(record.sourceText))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(selected ? FerryTheme.accentText : .primary)
                Text(preview(record.translatedText))
                    .font(.system(size: 12))
                    .foregroundStyle(selected ? FerryTheme.accentText : Stage.textSecondary)
            }
            .lineLimit(1)
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(selected ? FerryTheme.accent.opacity(0.11) : .clear, in: RoundedRectangle(cornerRadius: 9))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("\(record.mode.displayName(in: lang)) · \(record.createdAt.formatted(.relative(presentation: .named).locale(lang.locale)))")
    }
}

/// Provider + model chip with a menu to switch providers; shared by the main window and the popover.
struct ModelMenu: View {
    var settingsStore: SettingsStore
    var onOpenSettings: () -> Void
    var compact: Bool = false

    private var lang: ResolvedAppLanguage { settingsStore.resolvedLanguage }
    private var l10n: L10n { L10n(lang) }

    var body: some View {
        Menu {
            ForEach(ProviderKind.allCases) { kind in
                Button {
                    settingsStore.settings.activeProvider = kind
                } label: {
                    if settingsStore.settings.activeProvider == kind {
                        Label("\(kind.shortName(in: lang)) · \(settingsStore.profile(for: kind).effectiveModel)", systemImage: "checkmark")
                    } else {
                        Text("\(kind.shortName(in: lang)) · \(settingsStore.profile(for: kind).effectiveModel)")
                    }
                }
            }
            Divider()
            Button(l10n.modelSettingsItem, action: onOpenSettings)
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "square.3.layers.3d")
                    .foregroundStyle(settingsStore.hasActiveAPIKey ? FerryTheme.accentText : Stage.warn)
                Text(settingsStore.settings.activeProfile.effectiveModel)
                    .font(.system(size: compact ? 11.5 : 12, weight: .medium))
                    .lineLimit(1)
                    .truncationMode(.middle)
                LucideIcon(.chevronDown, size: 10.5, strokeWidth: 2.1)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, compact ? 9 : 11)
            .padding(.vertical, compact ? 5 : 7)
            .background(FerryTheme.chipFill, in: RoundedRectangle(cornerRadius: 8))
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .frame(maxWidth: compact ? 152 : 175, alignment: .trailing)
        .help(settingsStore.hasActiveAPIKey ? l10n.switchProviderHelp : l10n.missingProviderKeyHelp)
    }
}

#if DEBUG
#Preview("主窗口") {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("FerryPreview", isDirectory: true)
    let store = SettingsStore(directory: dir)
    let service = LLMTranslatorService()
    let session = TranslatorSession(settingsStore: store, translatorService: service)
    let monitor = GlobalCopyMonitor(settingsStore: store)
    let speech = SpeechService(settingsStore: store)
    let uiState = MainWindowUIState()
    MainWindowView(
        session: session,
        settingsStore: store,
        copyMonitor: monitor,
        speechService: speech,
        uiState: uiState,
        onToggleDesktopWidget: {},
        onOpenSettings: {}
    )
    .frame(width: 920, height: 580)
}
#endif
