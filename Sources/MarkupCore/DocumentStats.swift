import Foundation

public struct DocumentStats: Equatable {
    public let words: Int
    public let characters: Int
    public let lines: Int
    public let readingMinutes: Int

    public init(words: Int, characters: Int, lines: Int, readingMinutes: Int) {
        self.words = words
        self.characters = characters
        self.lines = lines
        self.readingMinutes = readingMinutes
    }

    public static func analyze(_ text: String) -> DocumentStats {
        let words = text.split { character in
            !(character.isLetter || character.isNumber || character == "'")
        }.count

        let lineCount: Int
        if text.isEmpty {
            lineCount = 0
        } else {
            lineCount = text.components(separatedBy: .newlines).count
        }

        let minutes = words == 0 ? 0 : max(1, Int(ceil(Double(words) / 225.0)))

        return DocumentStats(
            words: words,
            characters: text.count,
            lines: lineCount,
            readingMinutes: minutes
        )
    }
}
