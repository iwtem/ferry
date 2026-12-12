import FerryCore
import SwiftUI

struct ComparisonText: View {
    let session: TranslatorSession
    var secondary = false
    let highlight: Bool
    let fontSize: CGFloat
    let lineSpacing: CGFloat

    private struct Pair: Equatable {
        let text: String
        let other: String
        let provider: ProviderKind?
    }

    @ViewState private var marked: (Pair, AttributedString)?

    var body: some View {
        let text = secondary ? session.comparisonText : session.translatedText
        let other = secondary ? session.translatedText : session.comparisonText
        let kind = secondary ? session.comparisonModel?.provider : session.effectiveResultModel.provider
        let color = kind?.tint ?? FerryTheme.accent
        let pair = Pair(text: text, other: other, provider: kind)
        if highlight && session.canHighlight {
            Group {
                if let marked, marked.0 == pair {
                    Text(marked.1)
                } else {
                    Text(verbatim: text)
                }
            }
            .font(.system(size: fontSize))
            .lineSpacing(lineSpacing)
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
            .task(id: pair) {
                let ranges = await Task.detached(priority: .userInitiated) {
                    TranslationDifference.ranges(in: text, comparedTo: other)
                }.value
                guard !Task.isCancelled else { return }
                var value = AttributedString(text)
                for range in ranges {
                    if let span = Range(range, in: value) {
                        value[span].foregroundColor = color
                        value[span].backgroundColor = color.opacity(0.13)
                    }
                }
                marked = (pair, value)
            }
        } else {
            StructuredResultView(text: text, fontSize: fontSize, lineSpacing: lineSpacing,
                                 showRawMarkdown: session.showRawMarkdown)
        }
    }
}

extension TranslatorSession {
    var canHighlight: Bool {
        isComparing && !isTranslating && !isComparisonTranslating &&
        !translatedText.isEmpty && !comparisonText.isEmpty &&
        !hasStructuredOutput && !hasStructuredComparisonOutput && !showRawMarkdown
    }
}

struct DifferenceToggle: View {
    @Binding var enabled: Bool
    @Environment(\.appLanguage) private var language

    var body: some View {
        IconButton(icon: enabled ? .eye : .eyeOff, help: L10n(language).highlightChanges, isOn: enabled) {
            withAnimation(FerryMotion.animation(FerryMotion.quick)) { enabled.toggle() }
        }
    }
}
