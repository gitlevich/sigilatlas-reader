import MarkupCore
import XCTest

final class DocumentStatsTests: XCTestCase {
    func testAnalyzesEmptyDocument() {
        XCTAssertEqual(
            DocumentStats.analyze(""),
            DocumentStats(words: 0, characters: 0, lines: 0, readingMinutes: 0)
        )
    }

    func testAnalyzesWordsCharactersLinesAndReadingTime() {
        let text = "One small document.\nIt has two lines."

        XCTAssertEqual(
            DocumentStats.analyze(text),
            DocumentStats(words: 7, characters: 37, lines: 2, readingMinutes: 1)
        )
    }
}
