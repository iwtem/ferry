import Foundation

package enum TranslationDifference {
    /// Changed spans in the original text. Compare long documents by line to bound diff work.
    package static func ranges(in text: String, comparedTo other: String) -> [Range<String.Index>] {
        guard text != other, !text.isEmpty else { return [] }
        let byLine = text.utf8.count + other.utf8.count > 4096
        func segments(_ value: String) -> [Substring] {
            if byLine { return value.split(separator: "\n", omittingEmptySubsequences: false) }
            var result: [Substring] = []
            func appendPunctuation(_ span: Substring) {
                result.append(contentsOf: span.split(whereSeparator: { $0.isWhitespace }))
            }
            var start = value.startIndex
            value.enumerateSubstrings(in: value.startIndex..., options: [.byWords, .substringNotRequired]) { _, range, _, _ in
                if start < range.lowerBound { appendPunctuation(value[start..<range.lowerBound]) }
                result.append(value[range])
                start = range.upperBound
            }
            if start < value.endIndex { appendPunctuation(value[start...]) }
            return result
        }
        let a = segments(text)
        let b = segments(other)
        guard a.count + b.count <= 2048 else { return [text.startIndex..<text.endIndex] }
        return a.difference(from: b).insertions.compactMap { change in
            guard case .insert(_, let part, _) = change,
                  part.contains(where: { !$0.isWhitespace }) else { return nil }
            return part.startIndex..<part.endIndex
        }
    }
}
