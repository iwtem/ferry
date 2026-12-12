import AppKit
@testable import FerryApp
import Testing

@MainActor
struct DesktopAssistantTests {
    @Test func expandAndCollapsePreserveTopRight() {
        let screen = NSRect(x: -1440, y: 20, width: 1440, height: 800)
        let start = NSRect(origin: NSPoint(x: -400, y: 420), size: DesktopAssistant.size)
        let expanded = DesktopMiniWidgetController.anchoredFrame(from: start, size: DesktopMiniWidgetView.size, visible: screen)
        #expect(expanded.maxX == start.maxX)
        #expect(expanded.maxY == start.maxY)
        #expect(DesktopMiniWidgetController.anchoredFrame(from: expanded, size: start.size, visible: screen) == start)
    }

    @Test func expansionFitsScreenAtEdges() {
        let screen = NSRect(x: 20, y: 40, width: 1080, height: 680)
        for origin in [screen.origin, NSPoint(x: screen.maxX - 5, y: screen.maxY - 5)] {
            let start = NSRect(origin: origin, size: DesktopAssistant.size)
            let frame = DesktopMiniWidgetController.anchoredFrame(from: start, size: DesktopMiniWidgetView.size, visible: screen)
            #expect(screen.contains(frame))
        }
    }
}
