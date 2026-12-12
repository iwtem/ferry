import AppKit
import FerryCore
import SwiftUI
import Testing
@testable import FerryApp

@MainActor
struct HistoryTests {
    @Test("Opening history restores the saved result without translating or rewriting history")
    func restoreHistory() throws {
        _ = NSApplication.shared
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = SettingsStore(directory: directory)
        defer { try? FileManager.default.removeItem(at: directory) }
        let session = TranslatorSession(settingsStore: store, translatorService: LLMTranslatorService())
        let source = "Regular check-ins, real progress."
        let record = TranslationRecord(
            sourceText: source, translatedText: "定期沟通，切实进展",
            targetLanguage: .zhCN, resolvedLanguage: .zhCN, mode: .concise,
            provider: .deepseek, model: "saved-model"
        )
        store.recordTranslation(record)
        let other = TranslationRecord(
            sourceText: source, translatedText: "定期沟通，取得实际进展。",
            targetLanguage: .auto, resolvedLanguage: .zhCN,
            provider: .deepseek, model: "another-model"
        )
        store.recordTranslation(other)
        let choice = store.activeModelChoice
        let key = TranslationCacheKey(
            sourceText: source, resolvedTarget: .zhCN, mode: .concise,
            provider: choice.provider, model: choice.model,
            endpoint: choice.provider.defaultBaseURL, wordLookup: false
        )
        store.cacheTranslation("Cached result", for: key)

        // Mount the actual view so SwiftUI change handlers run during restoration.
        let view = MainWindowView(
            session: session, settingsStore: store, copyMonitor: GlobalCopyMonitor(settingsStore: store),
            speechService: SpeechService(settingsStore: store), uiState: MainWindowUIState(),
            onToggleDesktopWidget: {}, onOpenSettings: {}
        )
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1000, height: 630),
            styleMask: .borderless, backing: .buffered, defer: false
        )
        let host = NSHostingView(rootView: view)
        window.contentView = host
        session.isComparing = true
        session.comparisonText = "Previous comparison"
        host.layoutSubtreeIfNeeded()

        for entry in [record, record, other, record] {
            session.loadRecord(entry)
            host.layoutSubtreeIfNeeded()
            #expect(session.sourceText == entry.sourceText)
            #expect(session.translatedText == entry.translatedText)
            #expect(session.effectiveResultModel.model == entry.model)
            #expect(session.targetLanguage == entry.targetLanguage)
            #expect(session.mode == entry.mode)
            #expect(!session.isComparing)
            #expect(!session.isTranslating)
            #expect(store.cacheHitCount == 0)
            #expect(store.recentRecords == [other, record])
        }
    }

    @Test("Only changing a picker selection with nonempty input translates")
    func pickerActions() {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = SettingsStore(directory: directory)
        defer { try? FileManager.default.removeItem(at: directory) }
        let session = TranslatorSession(settingsStore: store, translatorService: LLMTranslatorService())
        let choice = store.activeModelChoice
        session.modeSelection.wrappedValue = .polish
        #expect(store.recentRecords.isEmpty)
        session.sourceText = "Regular check-ins, real progress."
        for mode in [TranslationMode.polish, .concise] {
            let key = TranslationCacheKey(
                sourceText: session.sourceText, resolvedTarget: .zhCN, mode: mode,
                provider: choice.provider, model: choice.model,
                endpoint: choice.provider.defaultBaseURL, wordLookup: false
            )
            store.cacheTranslation(mode.rawValue, for: key)
        }
        session.targetLanguageSelection.wrappedValue = .zhCN
        #expect(session.translatedText == TranslationMode.polish.rawValue)
        #expect(store.cacheHitCount == 1)
        session.modeSelection.wrappedValue = .concise
        #expect(session.translatedText == TranslationMode.concise.rawValue)
        #expect(store.cacheHitCount == 2)
        session.modeSelection.wrappedValue = .concise
        session.targetLanguageSelection.wrappedValue = .zhCN
        #expect(store.cacheHitCount == 2)
        #expect(store.recentRecords.count == 2)
    }
}
