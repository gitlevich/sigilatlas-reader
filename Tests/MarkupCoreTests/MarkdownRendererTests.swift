import MarkupCore
import XCTest

final class MarkdownRendererTests: XCTestCase {
    func testRendersHeadingsOutlineAndEscapedParagraphs() {
        let markdown = """
        # First <Draft>

        Hello **world** and <script>.

        ## First Draft
        """

        let rendered = MarkdownRenderer().render(markdown)

        XCTAssertEqual(rendered.outline.map(\.title), ["First <Draft>", "First Draft"])
        XCTAssertEqual(rendered.outline.map(\.id), ["first-draft", "first-draft-2"])
        XCTAssertTrue(rendered.html.contains("<strong>world</strong>"))
        XCTAssertTrue(rendered.html.contains("&lt;script&gt;"))
        XCTAssertFalse(rendered.html.contains("<script>"))
    }

    func testRendersFencedCodeWithoutApplyingInlineMarkup() {
        let markdown = """
        ```swift
        let text = "**literal**"
        ```
        """

        let html = MarkdownRenderer().render(markdown).html

        XCTAssertTrue(html.contains(#"<pre><code class="language-swift">"#))
        XCTAssertTrue(html.contains(#""**literal**""#))
        XCTAssertFalse(html.contains("<strong>literal</strong>"))
    }

    func testRendersTablesAndTaskLists() {
        let markdown = """
        | Name | Done |
        | --- | ---: |
        | Draft | yes |

        - [x] Ship
        - [ ] Polish
        """

        let html = MarkdownRenderer().render(markdown).html

        XCTAssertTrue(html.contains("<table>"))
        XCTAssertTrue(html.contains(#"<td style="text-align: right">yes</td>"#))
        XCTAssertTrue(html.contains(#"<input type="checkbox" disabled checked>"#))
        XCTAssertTrue(html.contains(#"<input type="checkbox" disabled>"#))
    }
}
