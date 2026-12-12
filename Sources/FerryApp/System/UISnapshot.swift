#if DEBUG
import AppKit
import FerryCore
import SwiftUI

/// Debug-only: renders the main UI surfaces to PNG files without showing windows.
/// Uses a throwaway settings directory filled with sample data, never the user's real settings.
///
///     swift run Ferry --ui-snapshot /path/to/output
@MainActor
enum UISnapshot {
    static func runIfRequested() {
        let args = CommandLine.arguments
        guard let flagIndex = args.firstIndex(of: "--ui-snapshot"), args.count > flagIndex + 1 else { return }
        let outputDir = URL(fileURLWithPath: args[flagIndex + 1], isDirectory: true)
        try? FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

        _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)

        let sandbox = FileManager.default.temporaryDirectory.appendingPathComponent("ferry-ui-snapshot-\(UUID().uuidString)")
        let store = SettingsStore(directory: sandbox)
        if let langFlag = args.firstIndex(of: "--lang"), args.count > langFlag + 1 {
            switch args[langFlag + 1].lowercased() {
            case "en", "english":
                store.settings.language = .en
            case "zh", "zh-hans", "zh-cn":
                store.settings.language = .zhHans
            default:
                store.settings.language = .system
            }
        }
        store.setAPIKey("sk-sample-key-for-snapshot", for: .deepseek)
        var profile = store.profile(for: .deepseek)
        profile.fetchedModels = ["deepseek-chat", "deepseek-reasoner"]
        store.updateProfile(profile, for: .deepseek)
        let service = LLMTranslatorService()
        let copyMonitor = GlobalCopyMonitor(settingsStore: store)
        let speechService = SpeechService(settingsStore: store)

        let sampleSource = "The first signal arrived just before dawn. For twelve seconds, every antenna on the station pointed toward the same patch of empty sky."
        let sampleResult = "第一道信号在黎明前抵达。整整十二秒，空间站上所有的天线都指向了同一片空旷的天空。"
        let examples: [(String, String, TargetLanguage)] = [
            ("The quick brown fox jumps over the lazy dog.", "敏捷的棕色狐狸跳过了那只懒狗。", .zhCN),
            ("数据已同步到远程终端。", "The data has been synced to the remote terminal.", .en),
            (sampleSource, sampleResult, .zhCN)
        ]
        for (source, result, target) in examples {
            store.recordTranslation(TranslationRecord(
                sourceText: source, translatedText: result,
                targetLanguage: .auto, resolvedLanguage: target, provider: .deepseek, model: "deepseek-chat"
            ))
            let key = TranslationCacheKey(
                sourceText: source,
                resolvedTarget: target,
                mode: .translate,
                provider: .deepseek,
                model: "deepseek-chat",
                endpoint: ProviderKind.deepseek.defaultBaseURL,
                wordLookup: false
            )
            store.cacheTranslation(result, for: key)
        }

        func session(cached: Bool = false, comparing: Bool = false) -> TranslatorSession {
            let session = TranslatorSession(settingsStore: store, translatorService: service)
            session.sourceText = sampleSource
            session.translatedText = sampleResult
            session.resolvedLanguage = .zhCN
            session.isFromCache = cached
            session.activeResultModel = ModelChoice(provider: .deepseek, model: "deepseek-chat")
            if comparing {
                session.isComparing = true
                session.comparisonModel = ModelChoice(provider: .bailian, model: "qwen-plus")
                session.comparisonText = "第一道信号在破晓前传来。整整十二秒，空间站上所有的天线都对准了同一片空寂的夜空。"
                session.isComparisonFromCache = false
            }
            return session
        }

        let mainState = MainWindowUIState()

        for (appearanceName, appearance) in [("light", NSAppearance.Name.aqua), ("dark", NSAppearance.Name.darkAqua)] {
            render(
                MainWindowView(session: session(cached: true), settingsStore: store, copyMonitor: copyMonitor, speechService: speechService, uiState: mainState,
                               onToggleDesktopWidget: {}, onOpenSettings: {}),
                size: NSSize(width: 1100, height: 692), appearance: appearance,
                to: outputDir.appendingPathComponent("main-\(appearanceName).png")
            )
            render(
                MainWindowView(session: TranslatorSession(settingsStore: store, translatorService: service),
                               settingsStore: store, copyMonitor: copyMonitor, speechService: speechService, uiState: mainState,
                               onToggleDesktopWidget: {}, onOpenSettings: {}),
                size: NSSize(width: 760, height: 460), appearance: appearance,
                to: outputDir.appendingPathComponent("main-empty-\(appearanceName).png")
            )
            let streaming = session()
            streaming.translatedText = String(sampleResult.prefix(13))
            streaming.isTranslating = true
            render(
                MainWindowView(session: streaming, settingsStore: store, copyMonitor: copyMonitor, speechService: speechService, uiState: mainState,
                               onToggleDesktopWidget: {}, onOpenSettings: {}),
                size: NSSize(width: 1100, height: 692), appearance: appearance,
                to: outputDir.appendingPathComponent("main-streaming-\(appearanceName).png")
            )
            let splitState = MainWindowUIState()
            splitState.sideBySide = true
            render(
                MainWindowView(session: session(cached: true), settingsStore: store, copyMonitor: copyMonitor, speechService: speechService, uiState: splitState,
                               onToggleDesktopWidget: {}, onOpenSettings: {}),
                size: NSSize(width: 760, height: 460), appearance: appearance,
                to: outputDir.appendingPathComponent("main-split-\(appearanceName).png")
            )
            let compareMainState = MainWindowUIState()
            render(
                MainWindowView(session: session(cached: true, comparing: true), settingsStore: store, copyMonitor: copyMonitor, speechService: speechService, uiState: compareMainState,
                               onToggleDesktopWidget: {}, onOpenSettings: {}),
                size: NSSize(width: 940, height: 600), appearance: appearance,
                to: outputDir.appendingPathComponent("main-compare-\(appearanceName).png")
            )
            render(
                MenuBarPopoverView(session: session(cached: true), settingsStore: store, speechService: speechService,
                                   onOpenMainWindow: {}, onToggleDesktopWidget: {}, onOpenSettings: {}, onQuit: {}),
                size: nil, appearance: appearance,
                to: outputDir.appendingPathComponent("popover-\(appearanceName).png")
            )
            render(
                MenuBarPopoverView(session: session(cached: true, comparing: true), settingsStore: store, speechService: speechService,
                                   onOpenMainWindow: {}, onToggleDesktopWidget: {}, onOpenSettings: {}, onQuit: {}),
                size: nil, appearance: appearance,
                to: outputDir.appendingPathComponent("popover-compare-\(appearanceName).png")
            )
            render(
                MenuBarPopoverView(session: TranslatorSession(settingsStore: store, translatorService: service), settingsStore: store,
                                   speechService: speechService,
                                   onOpenMainWindow: {}, onToggleDesktopWidget: {}, onOpenSettings: {}, onQuit: {}),
                size: nil, appearance: appearance,
                to: outputDir.appendingPathComponent("popover-empty-\(appearanceName).png")
            )
            render(
                MenuBarPopoverView(session: streaming, settingsStore: store, speechService: speechService,
                                   onOpenMainWindow: {}, onToggleDesktopWidget: {}, onOpenSettings: {}, onQuit: {}),
                size: nil, appearance: appearance,
                to: outputDir.appendingPathComponent("popover-streaming-\(appearanceName).png")
            )
            let popupState = QuickPopupUIState()
            popupState.sourceAppName = "Safari"
            render(
                QuickPopupView(session: session(cached: true), settingsStore: store, speechService: speechService, uiState: popupState,
                               onTogglePin: { _ in }, onOpenInMainWindow: {}, onOpenSettings: {},
                               onReplaceInSourceApp: {}, onClose: {}),
                size: nil, appearance: appearance,
                to: outputDir.appendingPathComponent("popup-\(appearanceName).png")
            )
            render(
                QuickPopupView(session: session(cached: true, comparing: true), settingsStore: store, speechService: speechService, uiState: popupState,
                               onTogglePin: { _ in }, onOpenInMainWindow: {}, onOpenSettings: {},
                               onReplaceInSourceApp: {}, onClose: {}),
                size: nil, appearance: appearance,
                to: outputDir.appendingPathComponent("popup-compare-\(appearanceName).png")
            )
            let structuredSession = TranslatorSession(settingsStore: store, translatorService: service)
            structuredSession.sourceFormat = .richText
            structuredSession.sourceText = """
            ## Release Highlights

            Virtual Translator now preserves **rich formatting** and *document structure* with `zero` third-party dependencies.

            - Headings, **bold**, and [clickable links](https://github.com/iwtem/ferry)
              - Nested list items stay aligned
            - [x] Automatic HTML & RTF clipboard capture

            > Copy or replace back into Notion, Feishu, Word, or Apple Notes with formatting intact.

            | Feature | Status |
            | :--- | :---: |
            | Rich Clipboard | Done |
            | Markdown Preview | Done |
            """
            structuredSession.translatedText = """
            ## 更新亮点

            虚拟翻译官现已支持保留 **富文本格式** 与 *文档结构*，全程 `零` 第三方依赖。

            - 标题、**加粗** 与 [可点击链接](https://github.com/iwtem/ferry)
              - 嵌套列表缩进保持对齐
            - [x] 自动捕获 HTML 与 RTF 剪贴板结构

            > 复制或替换回飞书、Notion、Word 或备忘录时可自动保留排版格式。

            | 能力 | 状态 |
            | :--- | :---: |
            | 富文本剪贴板 | 已支持 |
            | 排版视图预览 | 已支持 |
            """
            structuredSession.resolvedLanguage = .zhCN
            structuredSession.activeResultModel = ModelChoice(provider: .deepseek, model: "deepseek-chat")
            let structuredMainState = MainWindowUIState()
            structuredMainState.showHistory = false
            render(
                MainWindowView(session: structuredSession, settingsStore: store, copyMonitor: copyMonitor, speechService: speechService, uiState: structuredMainState,
                               onToggleDesktopWidget: {}, onOpenSettings: {}),
                size: NSSize(width: 940, height: 600), appearance: appearance,
                to: outputDir.appendingPathComponent("main-structured-\(appearanceName).png")
            )
            render(
                QuickPopupView(session: structuredSession, settingsStore: store, speechService: speechService, uiState: popupState,
                               onTogglePin: { _ in }, onOpenInMainWindow: {}, onOpenSettings: {},
                               onReplaceInSourceApp: {}, onClose: {}),
                size: nil, appearance: appearance,
                to: outputDir.appendingPathComponent("popup-structured-\(appearanceName).png")
            )
            render(
                DesktopMiniWidgetView(session: session(cached: true), settingsStore: store, speechService: speechService,
                                      onToggleAlwaysOnTop: { _ in }, onOpenInMainWindow: {}, onOpenSettings: {}, onClose: {}).onCollapseWidget {},
                size: nil, appearance: appearance,
                to: outputDir.appendingPathComponent("widget-\(appearanceName).png")
            )
            render(
                DesktopAssistant(session: session(), settingsStore: store, speechService: speechService,
                                 expand: {}, hide: {}),
                size: nil, appearance: appearance,
                to: outputDir.appendingPathComponent("assistant-\(appearanceName).png")
            )
            for pane in SettingsPane.allCases {
                let state = SettingsUIState(initialProvider: .deepseek)
                state.selectedPane = pane
                render(
                    SettingsView(settingsStore: store, copyMonitor: copyMonitor, translatorService: service, speechService: speechService, uiState: state),
                    size: nil, appearance: appearance,
                    to: outputDir.appendingPathComponent("settings-\(pane.rawValue)-\(appearanceName).png")
                )
            }
        }

        try? FileManager.default.removeItem(at: sandbox)
        print("UI snapshots written to \(outputDir.path)")
        exit(0)
    }

    private static func render<V: View>(_ view: V, size: NSSize?, appearance: NSAppearance.Name, to url: URL) {
        let hosting = NSHostingView(rootView: view)
        let fitting = size ?? hosting.fittingSize
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: fitting),
            styleMask: [.borderless], backing: .buffered, defer: false
        )
        window.appearance = NSAppearance(named: appearance)
        window.backgroundColor = .windowBackgroundColor
        window.contentView = hosting
        hosting.frame = NSRect(origin: .zero, size: fitting)
        hosting.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))
        hosting.layoutSubtreeIfNeeded()

        guard let rep = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) else { return }
        hosting.cacheDisplay(in: hosting.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }
}
#endif
