import Foundation

public enum MarkupFormatCommand: Equatable {
    case bold
    case italic
    case inlineCode
    case link
    case heading(Int)
    case quote
    case unorderedList
    case orderedList
    case taskList
    case codeBlock
}

public struct FormattingResult: Equatable {
    public let text: String
    public let selection: NSRange

    public init(text: String, selection: NSRange) {
        self.text = text
        self.selection = selection
    }
}

public struct MarkupFormatter {
    public init() {}

    public func apply(_ command: MarkupFormatCommand, to text: String, selection: NSRange) -> FormattingResult {
        switch command {
        case .bold:
            return wrapSelection(in: text, selection: selection, prefix: "**", suffix: "**", placeholder: "bold text")
        case .italic:
            return wrapSelection(in: text, selection: selection, prefix: "_", suffix: "_", placeholder: "italic text")
        case .inlineCode:
            return wrapSelection(in: text, selection: selection, prefix: "`", suffix: "`", placeholder: "code")
        case .link:
            return insertLink(in: text, selection: selection)
        case let .heading(level):
            return applyLinePrefix(in: text, selection: selection) { line, _, _ in
                let clamped = min(max(level, 1), 6)
                let title = line.replacingOccurrences(
                    of: #"^\s{0,3}#{1,6}\s+"#,
                    with: "",
                    options: .regularExpression
                )
                return String(repeating: "#", count: clamped) + " " + title
            }
        case .quote:
            return applyLinePrefix(in: text, selection: selection) { line, _, _ in
                line.hasPrefix("> ") ? line : "> " + line
            }
        case .unorderedList:
            return applyLinePrefix(in: text, selection: selection) { line, _, _ in
                line.hasPrefix("- ") ? line : "- " + line
            }
        case .orderedList:
            return applyLinePrefix(in: text, selection: selection) { line, index, _ in
                line.replacingOccurrences(
                    of: #"^\d+\.\s+"#,
                    with: "\(index + 1). ",
                    options: .regularExpression
                ).addingOrderedPrefixIfNeeded(index: index)
            }
        case .taskList:
            return applyLinePrefix(in: text, selection: selection) { line, _, _ in
                line.hasPrefix("- [ ] ") || line.hasPrefix("- [x] ") ? line : "- [ ] " + line
            }
        case .codeBlock:
            return wrapSelection(in: text, selection: selection, prefix: "```\n", suffix: "\n```", placeholder: "code")
        }
    }

    private func wrapSelection(
        in text: String,
        selection: NSRange,
        prefix: String,
        suffix: String,
        placeholder: String
    ) -> FormattingResult {
        guard let range = Range(selection, in: text) else {
            return FormattingResult(text: text, selection: selection)
        }

        let selectedText = String(text[range])
        let replacementBody = selectedText.isEmpty ? placeholder : selectedText
        let replacement = prefix + replacementBody + suffix
        var updated = text
        updated.replaceSubrange(range, with: replacement)

        let replacementLocation = selection.location + (prefix as NSString).length
        let replacementLength = (replacementBody as NSString).length
        return FormattingResult(
            text: updated,
            selection: NSRange(location: replacementLocation, length: replacementLength)
        )
    }

    private func insertLink(in text: String, selection: NSRange) -> FormattingResult {
        guard let range = Range(selection, in: text) else {
            return FormattingResult(text: text, selection: selection)
        }

        let selectedText = String(text[range])
        let title = selectedText.isEmpty ? "link text" : selectedText
        let url = "https://example.com"
        let replacement = "[\(title)](\(url))"

        var updated = text
        updated.replaceSubrange(range, with: replacement)

        if selectedText.isEmpty {
            return FormattingResult(
                text: updated,
                selection: NSRange(location: selection.location + 1, length: (title as NSString).length)
            )
        }

        let urlStart = selection.location + (title as NSString).length + 3
        return FormattingResult(
            text: updated,
            selection: NSRange(location: urlStart, length: (url as NSString).length)
        )
    }

    private func applyLinePrefix(
        in text: String,
        selection: NSRange,
        transform: (String, Int, Int) -> String
    ) -> FormattingResult {
        let nsText = text as NSString
        let fullLength = nsText.length
        let start = min(selection.location, fullLength)
        let end = min(selection.location + selection.length, fullLength)

        let lineStart = nsText.lineRange(for: NSRange(location: start, length: 0)).location
        var lineEnd = nsText.lineRange(for: NSRange(location: end, length: 0)).upperBound
        if selection.length > 0, end > 0, nsText.substring(with: NSRange(location: end - 1, length: 1)) == "\n" {
            lineEnd = end
        }

        let selectedRange = NSRange(location: lineStart, length: max(0, lineEnd - lineStart))
        let selectedText = nsText.substring(with: selectedRange)
        let hasTrailingNewline = selectedText.hasSuffix("\n")
        var lines = selectedText.components(separatedBy: "\n")
        if hasTrailingNewline {
            lines.removeLast()
        }

        let transformed = lines.enumerated()
            .map { index, line in transform(line, index, lines.count) }
            .joined(separator: "\n") + (hasTrailingNewline ? "\n" : "")

        var updated = text
        if let range = Range(selectedRange, in: text) {
            updated.replaceSubrange(range, with: transformed)
        }

        return FormattingResult(
            text: updated,
            selection: NSRange(location: selectedRange.location, length: (transformed as NSString).length)
        )
    }
}

private extension String {
    func addingOrderedPrefixIfNeeded(index: Int) -> String {
        range(of: #"^\d+\.\s+"#, options: .regularExpression) == nil ? "\(index + 1). " + self : self
    }
}
