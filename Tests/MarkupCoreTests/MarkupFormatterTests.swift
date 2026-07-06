import MarkupCore
import XCTest

final class MarkupFormatterTests: XCTestCase {
    private let formatter = MarkupFormatter()

    func testBoldWrapsSelectionAndKeepsBodySelected() {
        let result = formatter.apply(
            .bold,
            to: "hello world",
            selection: NSRange(location: 6, length: 5)
        )

        XCTAssertEqual(result.text, "hello **world**")
        XCTAssertEqual(result.selection, NSRange(location: 8, length: 5))
    }

    func testLinkInsertsPlaceholderForEmptySelection() {
        let result = formatter.apply(
            .link,
            to: "See ",
            selection: NSRange(location: 4, length: 0)
        )

        XCTAssertEqual(result.text, "See [link text](https://example.com)")
        XCTAssertEqual(result.selection, NSRange(location: 5, length: 9))
    }

    func testLineCommandsApplyAcrossSelectedLines() {
        let result = formatter.apply(
            .unorderedList,
            to: "one\ntwo\nthree",
            selection: NSRange(location: 0, length: 7)
        )

        XCTAssertEqual(result.text, "- one\n- two\nthree")
        XCTAssertEqual(result.selection, NSRange(location: 0, length: 12))
    }

    func testHeadingReplacesExistingHeadingLevel() {
        let result = formatter.apply(
            .heading(3),
            to: "## Title",
            selection: NSRange(location: 0, length: 8)
        )

        XCTAssertEqual(result.text, "### Title")
    }
}
