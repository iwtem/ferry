import AppKit
import FerryCore
import SwiftUI
import Testing
@testable import FerryApp

@MainActor
struct MenuBarPopoverTests {
    @Test("The quick panel opens at its natural size and only expands for results, activity or errors")
    func expansion() {
        _ = NSApplication.shared
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = SettingsStore(directory: directory)
        defer { try? FileManager.default.removeItem(at: directory) }
        store.setAPIKey("sk-sample-key-for-snapshot", for: .deepseek)
        let session = TranslatorSession(settingsStore: store, translatorService: LLMTranslatorService())
        let panel = MenuBarPanelController()
        let view = MenuBarPopoverView(
            session: session, settingsStore: store, speechService: SpeechService(settingsStore: store),
            onOpenMainWindow: {}, onToggleDesktopWidget: {}, onOpenSettings: {}, onQuit: {}
        )
        let host = panel.host(AnyView(view))
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 465, height: 440),
                              styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        #expect(host.fittingSize == NSSize(width: 465, height: 280))
        #expect(!view.showsOutput)
        session.sourceText = "Input only"
        #expect(!view.showsOutput)
        session.isTranslating = true
        #expect(view.showsOutput)
        session.isTranslating = false
        session.translatedText = "原文"
        #expect(view.showsOutput)
        session.isComparing = true
        session.comparisonText = "输入"
        session.clear()
        #expect(!view.showsOutput)
        session.errorMessage = "Missing API Key"
        #expect(view.showsOutput)
        session.errorMessage = nil
        session.isComparing = true
        session.isComparisonTranslating = true
        #expect(view.showsOutput)
        session.isComparisonTranslating = false
        session.comparisonErrorMessage = "Comparison failed"
        #expect(view.showsOutput)
    }

    @Test("Long results split the available height and leave room for both toolbars")
    func viewportLimits() {
        let room: CGFloat = 510 - MenuBarPopoverView.idleHeight
        let one = MenuBarPopoverView.resultBodyLimit(room: room, comparing: false)
        let two = MenuBarPopoverView.resultBodyLimit(room: room, comparing: true)
        #expect(one + 44 <= room)
        #expect(2 * (two + 44) <= room)
        #expect(two >= 40)
        #expect(MenuBarPopoverView.resultBodyLimit(room: 900, comparing: true) == 145)
        #expect(MenuBarPopoverView.resultBodyLimit(room: 900, comparing: false) == 290)
    }
}
