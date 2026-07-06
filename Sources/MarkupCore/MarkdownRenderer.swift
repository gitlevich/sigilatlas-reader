import Foundation

public struct Heading: Equatable, Identifiable {
    public let id: String
    public let level: Int
    public let title: String
    public let line: Int

    public init(id: String, level: Int, title: String, line: Int) {
        self.id = id
        self.level = level
        self.title = title
        self.line = line
    }
}

public struct RenderedMarkdown: Equatable {
    public let html: String
    public let outline: [Heading]

    public init(html: String, outline: [Heading]) {
        self.html = html
        self.outline = outline
    }
}

public struct MarkdownRenderer {
    public init() {}

    public func render(_ markdown: String) -> RenderedMarkdown {
        let lines = markdown.components(separatedBy: .newlines)
        var index = 0
        var outline: [Heading] = []
        var slugCounts: [String: Int] = [:]
        var blocks: [String] = []

        func uniqueSlug(for title: String) -> String {
            let base = slugBase(for: title)
            let count = slugCounts[base, default: 0]
            slugCounts[base] = count + 1
            return count == 0 ? base : "\(base)-\(count + 1)"
        }

        while index < lines.count {
            let line = lines[index]

            if line.trimmingCharacters(in: .whitespaces).isEmpty {
                index += 1
                continue
            }

            if let fence = fenceStart(line) {
                let language = Self.escapeAttribute(fence.language)
                var codeLines: [String] = []
                index += 1

                while index < lines.count {
                    if isFenceEnd(lines[index], marker: fence.marker) {
                        index += 1
                        break
                    }
                    codeLines.append(lines[index])
                    index += 1
                }

                let code = Self.escapeHTML(codeLines.joined(separator: "\n"))
                let classAttribute = language.isEmpty ? "" : #" class="language-\#(language)""#
                blocks.append("<pre><code\(classAttribute)>\(code)</code></pre>")
                continue
            }

            if let heading = heading(in: line) {
                let id = uniqueSlug(for: heading.title)
                outline.append(Heading(id: id, level: heading.level, title: plainText(heading.title), line: index))
                blocks.append("<h\(heading.level) id=\"\(id)\">\(renderInline(heading.title))</h\(heading.level)>")
                index += 1
                continue
            }

            if isHorizontalRule(line) {
                blocks.append("<hr>")
                index += 1
                continue
            }

            if isTableStart(lines, index) {
                let table = parseTable(lines, index)
                blocks.append(table.html)
                index = table.nextIndex
                continue
            }

            if line.trimmingCharacters(in: .whitespaces).hasPrefix(">") {
                var quoteLines: [String] = []
                while index < lines.count {
                    let current = lines[index].trimmingCharacters(in: .whitespaces)
                    guard current.hasPrefix(">") else { break }
                    let content = current.dropFirst().trimmingCharacters(in: .whitespaces)
                    quoteLines.append(String(content))
                    index += 1
                }

                let body = quoteLines.map(renderInline).joined(separator: "<br>")
                blocks.append("<blockquote><p>\(body)</p></blockquote>")
                continue
            }

            if let item = listItem(line) {
                let ordered = item.ordered
                let tag = ordered ? "ol" : "ul"
                var items: [String] = []

                while index < lines.count, let current = listItem(lines[index]), current.ordered == ordered {
                    items.append(renderListItem(current.content))
                    index += 1
                }

                blocks.append("<\(tag)>\(items.joined())</\(tag)>")
                continue
            }

            var paragraphLines = [line.trimmingCharacters(in: .whitespaces)]
            index += 1

            while index < lines.count {
                let current = lines[index]
                if current.trimmingCharacters(in: .whitespaces).isEmpty || startsBlock(current, lines: lines, index: index) {
                    break
                }
                paragraphLines.append(current.trimmingCharacters(in: .whitespaces))
                index += 1
            }

            blocks.append("<p>\(renderInline(paragraphLines.joined(separator: " ")))</p>")
        }

        return RenderedMarkdown(
            html: documentHTML(body: blocks.joined(separator: "\n")),
            outline: outline
        )
    }

    private func renderListItem(_ content: String) -> String {
        if content.hasPrefix("[ ] ") || content.hasPrefix("[x] ") || content.hasPrefix("[X] ") {
            let checked = content.hasPrefix("[x] ") || content.hasPrefix("[X] ")
            let label = String(content.dropFirst(4))
            let check = checked ? " checked" : ""
            return #"<li class="task"><input type="checkbox" disabled\#(check)> \#(renderInline(label))</li>"#
        }

        return "<li>\(renderInline(content))</li>"
    }

    private func renderInline(_ source: String) -> String {
        let stashed = stashCodeSpans(in: source)
        var output = Self.escapeHTML(stashed.text)

        output = replacingMatches(#"!\[([^\]]*)\]\(([^)\s]+)(?:\s+&quot;([^&]+)&quot;)?\)"#, in: output) { match, nsText in
            let alt = group(1, in: match, from: nsText)
            let url = sanitizedURL(group(2, in: match, from: nsText))
            let title = group(3, in: match, from: nsText)
            let titleAttribute = title.isEmpty ? "" : #" title="\#(Self.escapeAttribute(title))""#
            return #"<img src="\#(url)" alt="\#(Self.escapeAttribute(alt))"\#(titleAttribute) loading="lazy">"#
        }

        output = replacingMatches(#"(?<!!)\[([^\]]+)\]\(([^)\s]+)(?:\s+&quot;([^&]+)&quot;)?\)"#, in: output) { match, nsText in
            let label = group(1, in: match, from: nsText)
            let url = sanitizedURL(group(2, in: match, from: nsText))
            let title = group(3, in: match, from: nsText)
            let titleAttribute = title.isEmpty ? "" : #" title="\#(Self.escapeAttribute(title))""#
            return #"<a href="\#(url)"\#(titleAttribute)>\#(label)</a>"#
        }

        output = replacingMatches(#"\*\*([^*\n]+)\*\*"#, in: output) { match, nsText in
            "<strong>\(group(1, in: match, from: nsText))</strong>"
        }
        output = replacingMatches(#"__([^_\n]+)__"#, in: output) { match, nsText in
            "<strong>\(group(1, in: match, from: nsText))</strong>"
        }
        output = replacingMatches(#"~~([^~\n]+)~~"#, in: output) { match, nsText in
            "<del>\(group(1, in: match, from: nsText))</del>"
        }
        output = replacingMatches(#"(?<!\*)\*([^*\n]+)\*(?!\*)"#, in: output) { match, nsText in
            "<em>\(group(1, in: match, from: nsText))</em>"
        }
        output = replacingMatches(#"(?<!_)_([^_\n]+)_(?!_)"#, in: output) { match, nsText in
            "<em>\(group(1, in: match, from: nsText))</em>"
        }

        for token in stashed.tokens {
            output = output.replacingOccurrences(of: token.placeholder, with: token.html)
        }

        return output
    }

    private func stashCodeSpans(in source: String) -> (text: String, tokens: [(placeholder: String, html: String)]) {
        var tokens: [(placeholder: String, html: String)] = []
        let text = replacingMatches(#"`([^`\n]+)`"#, in: source) { match, nsText in
            let code = group(1, in: match, from: nsText)
            let placeholder = "\u{E000}CODE\(tokens.count)\u{E001}"
            tokens.append((placeholder, "<code>\(Self.escapeHTML(code))</code>"))
            return placeholder
        }
        return (text, tokens)
    }

    private func documentHTML(body: String) -> String {
        """
        <!doctype html>
        <html>
        <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <style>
        :root {
          color-scheme: light dark;
          --body: light-dark(#232323, #f3f1ed);
          --muted: light-dark(#6b6760, #aaa39a);
          --rule: light-dark(#ded8ce, #3c3935);
          --panel: light-dark(#fffdf9, #1f1e1c);
          --code: light-dark(#f4efe7, #2b2824);
          --accent: light-dark(#236a8f, #79b8d6);
        }
        html { background: var(--panel); }
        body {
          margin: 0;
          padding: 34px 44px 54px;
          color: var(--body);
          font: 16px/1.62 -apple-system, BlinkMacSystemFont, "SF Pro Text", "Helvetica Neue", sans-serif;
        }
        main { max-width: 840px; margin: 0 auto; }
        h1, h2, h3, h4, h5, h6 {
          line-height: 1.18;
          margin: 1.45em 0 0.45em;
          letter-spacing: 0;
        }
        h1 { font-size: 2.2rem; margin-top: 0; }
        h2 { font-size: 1.55rem; border-bottom: 1px solid var(--rule); padding-bottom: 0.25em; }
        h3 { font-size: 1.22rem; }
        p { margin: 0.85em 0; }
        a { color: var(--accent); text-decoration-thickness: 0.08em; text-underline-offset: 0.16em; }
        blockquote {
          margin: 1.1em 0;
          padding: 0.1em 1em;
          border-left: 4px solid var(--rule);
          color: var(--muted);
        }
        code {
          font-family: "SF Mono", Menlo, ui-monospace, monospace;
          font-size: 0.92em;
          background: var(--code);
          padding: 0.12em 0.34em;
          border-radius: 5px;
        }
        pre {
          overflow: auto;
          padding: 1em;
          background: var(--code);
          border-radius: 8px;
          border: 1px solid var(--rule);
        }
        pre code { background: transparent; padding: 0; border-radius: 0; }
        ul, ol { padding-left: 1.55em; }
        li { margin: 0.25em 0; }
        li.task { list-style: none; margin-left: -1.35em; }
        li.task input { margin-right: 0.45em; }
        table {
          width: 100%;
          border-collapse: collapse;
          margin: 1.1em 0;
          font-size: 0.96em;
        }
        th, td {
          border: 1px solid var(--rule);
          padding: 0.48em 0.62em;
          vertical-align: top;
        }
        th { background: var(--code); text-align: left; }
        hr { border: 0; border-top: 1px solid var(--rule); margin: 1.8em 0; }
        img { max-width: 100%; height: auto; border-radius: 6px; }
        </style>
        </head>
        <body><main>\(body)</main></body>
        </html>
        """
    }

    private func startsBlock(_ line: String, lines: [String], index: Int) -> Bool {
        fenceStart(line) != nil ||
        heading(in: line) != nil ||
        isHorizontalRule(line) ||
        line.trimmingCharacters(in: .whitespaces).hasPrefix(">") ||
        listItem(line) != nil ||
        isTableStart(lines, index)
    }

    private func heading(in line: String) -> (level: Int, title: String)? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        var level = 0
        for character in trimmed {
            if character == "#" {
                level += 1
            } else {
                break
            }
        }

        guard (1...6).contains(level) else { return nil }
        let afterMarks = trimmed.dropFirst(level)
        guard afterMarks.first?.isWhitespace == true else { return nil }
        let rawTitle = String(afterMarks).trimmingCharacters(in: .whitespaces)
        let title = rawTitle.replacingOccurrences(
            of: #"\s+#{1,6}\s*$"#,
            with: "",
            options: .regularExpression
        )
        return (level, title)
    }

    private func fenceStart(_ line: String) -> (marker: String, language: String)? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") else { return nil }
        let marker = String(trimmed.prefix(3))
        let language = trimmed.dropFirst(3).trimmingCharacters(in: .whitespaces)
        return (marker, language)
    }

    private func isFenceEnd(_ line: String, marker: String) -> Bool {
        line.trimmingCharacters(in: .whitespaces).hasPrefix(marker)
    }

    private func isHorizontalRule(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard trimmed.count >= 3 else { return false }
        let collapsed = trimmed.replacingOccurrences(of: " ", with: "")
        guard let first = collapsed.first, first == "-" || first == "*" || first == "_" else { return false }
        return collapsed.allSatisfy { $0 == first }
    }

    private func listItem(_ line: String) -> (ordered: Bool, content: String)? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        for marker in ["- ", "* ", "+ "] where trimmed.hasPrefix(marker) {
            return (false, String(trimmed.dropFirst(marker.count)))
        }

        guard let dot = trimmed.firstIndex(of: ".") else { return nil }
        let number = trimmed[..<dot]
        guard !number.isEmpty, number.allSatisfy(\.isNumber) else { return nil }
        let afterDot = trimmed[trimmed.index(after: dot)...]
        guard afterDot.first?.isWhitespace == true else { return nil }
        return (true, afterDot.trimmingCharacters(in: .whitespaces))
    }

    private func isTableStart(_ lines: [String], _ index: Int) -> Bool {
        guard index + 1 < lines.count else { return false }
        guard lines[index].contains("|") else { return false }
        return isTableDelimiter(lines[index + 1])
    }

    private func parseTable(_ lines: [String], _ start: Int) -> (html: String, nextIndex: Int) {
        let headers = splitTableRow(lines[start])
        let alignments = splitTableRow(lines[start + 1]).map(tableAlignment)
        var index = start + 2
        var rows: [[String]] = []

        while index < lines.count, lines[index].contains("|"), !lines[index].trimmingCharacters(in: .whitespaces).isEmpty {
            rows.append(splitTableRow(lines[index]))
            index += 1
        }

        let headerHTML = headers.enumerated().map { column, header in
            let style = alignmentStyle(alignments[safe: column] ?? "")
            return "<th\(style)>\(renderInline(header))</th>"
        }.joined()

        let bodyHTML = rows.map { row in
            let cells = row.enumerated().map { column, cell in
                let style = alignmentStyle(alignments[safe: column] ?? "")
                return "<td\(style)>\(renderInline(cell))</td>"
            }.joined()
            return "<tr>\(cells)</tr>"
        }.joined()

        return ("<table><thead><tr>\(headerHTML)</tr></thead><tbody>\(bodyHTML)</tbody></table>", index)
    }

    private func isTableDelimiter(_ line: String) -> Bool {
        let cells = splitTableRow(line)
        guard !cells.isEmpty else { return false }
        return cells.allSatisfy { cell in
            let trimmed = cell.trimmingCharacters(in: .whitespaces)
            return trimmed.contains("-") && trimmed.allSatisfy { "-: ".contains($0) }
        }
    }

    private func splitTableRow(_ line: String) -> [String] {
        var trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("|") { trimmed.removeFirst() }
        if trimmed.hasSuffix("|") { trimmed.removeLast() }
        return trimmed.split(separator: "|", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
    }

    private func tableAlignment(_ cell: String) -> String {
        let trimmed = cell.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix(":") && trimmed.hasSuffix(":") { return "center" }
        if trimmed.hasSuffix(":") { return "right" }
        return ""
    }

    private func alignmentStyle(_ alignment: String) -> String {
        alignment.isEmpty ? "" : #" style="text-align: \#(alignment)""#
    }

    private func plainText(_ source: String) -> String {
        source
            .replacingOccurrences(of: #"`([^`]+)`"#, with: "$1", options: .regularExpression)
            .replacingOccurrences(of: #"[*_~\[\]\(\)#]"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func slugBase(for title: String) -> String {
        let lowered = plainText(title).lowercased()
        let allowed = lowered.map { character -> Character in
            character.isLetter || character.isNumber ? character : "-"
        }
        let collapsed = String(allowed)
            .replacingOccurrences(of: #"-+"#, with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        return collapsed.isEmpty ? "section" : collapsed
    }

    private func sanitizedURL(_ value: String) -> String {
        let decoded = value.replacingOccurrences(of: "&amp;", with: "&")
        let trimmed = decoded.trimmingCharacters(in: .whitespacesAndNewlines)
        let lowered = trimmed.lowercased()
        if lowered.hasPrefix("javascript:") || lowered.hasPrefix("data:text/html") {
            return "#"
        }
        return Self.escapeAttribute(trimmed)
    }

    private func replacingMatches(
        _ pattern: String,
        in text: String,
        transform: (NSTextCheckingResult, NSString) -> String
    ) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return text }
        let nsText = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: nsText.length))
        var output = text

        for match in matches.reversed() {
            guard let range = Range(match.range, in: output) else { continue }
            output.replaceSubrange(range, with: transform(match, nsText))
        }

        return output
    }

    private func group(_ index: Int, in match: NSTextCheckingResult, from text: NSString) -> String {
        let range = match.range(at: index)
        guard range.location != NSNotFound else { return "" }
        return text.substring(with: range)
    }

    public static func escapeHTML(_ value: String) -> String {
        value
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }

    public static func escapeAttribute(_ value: String) -> String {
        escapeHTML(value)
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&#39;")
    }
}

private extension Array {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
