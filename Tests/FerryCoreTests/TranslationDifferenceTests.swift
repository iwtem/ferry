import FerryCore
import Testing

struct TranslationDifferenceTests {
    private func changes(_ text: String, _ other: String) -> [String] {
        TranslationDifference.ranges(in: text, comparedTo: other).map { String(text[$0]) }
    }

    @Test func wordChangesInBothDirections() {
        let a = "The signal arrived before dawn."
        let b = "The signal arrived after dawn."
        #expect(changes(a, b) == ["before"])
        #expect(changes(b, a) == ["after"])
        #expect(changes(a, a).isEmpty)
        #expect(changes("", a).isEmpty)
        #expect(changes(a, a + "  ").isEmpty)
    }

    @Test func unicodeAndPunctuation() {
        let changed = changes("收到信号。🛰️", "收到信号。")
        #expect(changed.joined().contains("🛰️"))
        #expect(!changed.joined().contains("信号"))
        #expect(changes("收到信号！", "收到信号。") == ["！"])
    }

    @Test func longTextUsesLinesAndLimitsWork() {
        let shared = String(repeating: "data ", count: 1000)
        #expect(changes(shared + "\nnew line", shared + "\nold line") == ["new line"])
        let many = String(repeating: "line\n", count: 2100)
        #expect(changes(many, shared) == [many])
    }
}
