import AppKit
import Foundation
import MarkupCore
import UniformTypeIdentifiers

enum ViewMode: String, CaseIterable, Identifiable {
    case editor
    case split
    case preview

    var id: String { rawValue }

    var title: String {
        switch self {
        case .editor: "Edit"
        case .split: "Split"
        case .preview: "Preview"
        }
    }
}

struct SelectionRequest: Equatable {
    let id = UUID()
    let range: NSRange
}

@MainActor
final class DocumentStore: ObservableObject {
    @Published var text: String {
        didSet { updateDerivedState() }
    }

    @Published private(set) var fileURL: URL?
    @Published private(set) var isModified: Bool
    @Published private(set) var rendered: RenderedMarkdown
    @Published private(set) var stats: DocumentStats
    @Published var selectedRange = NSRange(location: 0, length: 0)
    @Published var selectionRequest: SelectionRequest?
    @Published var viewMode: ViewMode = .split
    @Published var showOutline = true

    private let renderer = MarkdownRenderer()
    private let formatter = MarkupFormatter()
    private var savedText: String

    var displayName: String {
        fileURL?.lastPathComponent ?? "Untitled"
    }

    var windowTitle: String {
        isModified ? "\(displayName) - Edited" : displayName
    }

    var statusLocation: String {
        fileURL?.path(percentEncoded: false) ?? "Unsaved document"
    }

    init() {
        let initialText = Self.defaultDocument
        text = initialText
        savedText = initialText
        isModified = false
        rendered = renderer.render(initialText)
        stats = DocumentStats.analyze(initialText)
    }

    func newDocument() {
        guard confirmSaveIfNeeded() else { return }
        load(text: Self.defaultDocument, from: nil)
    }

    func openPanel() {
        guard confirmSaveIfNeeded() else { return }

        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = Self.editableContentTypes

        if panel.runModal() == .OK, let url = panel.url {
            open(url)
        }
    }

    func openFirstURL(_ urls: [URL]) {
        guard let url = urls.first else { return }
        guard confirmSaveIfNeeded() else { return }
        open(url)
    }

    func open(_ url: URL) {
        do {
            let data = try Data(contentsOf: url)
            guard let loadedText = String(data: data, encoding: .utf8)
                ?? String(data: data, encoding: .unicode)
                ?? String(data: data, encoding: .isoLatin1)
            else {
                showError(title: "Cannot Open File", detail: "The file encoding is not supported.")
                return
            }

            load(text: loadedText, from: url)
        } catch {
            showError(title: "Cannot Open File", detail: error.localizedDescription)
        }
    }

    @discardableResult
    func save() -> Bool {
        guard let fileURL else { return saveAs() }
        return write(to: fileURL)
    }

    @discardableResult
    func saveAs() -> Bool {
        let panel = NSSavePanel()
        panel.allowedContentTypes = Self.saveContentTypes
        panel.nameFieldStringValue = fileURL?.lastPathComponent ?? "Untitled.md"

        guard panel.runModal() == .OK, let url = panel.url else {
            return false
        }

        return write(to: url)
    }

    func format(_ command: MarkupFormatCommand) {
        let result = formatter.apply(command, to: text, selection: selectedRange)
        text = result.text
        selectedRange = result.selection
        selectionRequest = SelectionRequest(range: result.selection)
    }

    func goToLine(_ line: Int) {
        let location = locationForLine(line)
        let range = NSRange(location: location, length: 0)
        selectedRange = range
        selectionRequest = SelectionRequest(range: range)
        viewMode = viewMode == .preview ? .split : viewMode
    }

    func confirmCloseForTermination() -> Bool {
        confirmSaveIfNeeded()
    }

    private func load(text loadedText: String, from url: URL?) {
        text = loadedText
        savedText = loadedText
        fileURL = url
        isModified = false
        selectedRange = NSRange(location: 0, length: 0)
        selectionRequest = SelectionRequest(range: selectedRange)
    }

    private func write(to url: URL) -> Bool {
        do {
            try text.write(to: url, atomically: true, encoding: .utf8)
            fileURL = url
            savedText = text
            isModified = false
            return true
        } catch {
            showError(title: "Cannot Save File", detail: error.localizedDescription)
            return false
        }
    }

    private func confirmSaveIfNeeded() -> Bool {
        guard isModified else { return true }

        let alert = NSAlert()
        alert.messageText = "Save changes to \(displayName)?"
        alert.informativeText = "Your changes will be lost if you do not save them."
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Don't Save")
        alert.alertStyle = .warning

        switch alert.runModal() {
        case .alertFirstButtonReturn:
            return save()
        case .alertSecondButtonReturn:
            return false
        default:
            return true
        }
    }

    private func updateDerivedState() {
        rendered = renderer.render(text)
        stats = DocumentStats.analyze(text)
        isModified = text != savedText
    }

    private func locationForLine(_ line: Int) -> Int {
        guard line > 0 else { return 0 }
        let lines = text.components(separatedBy: .newlines)
        let target = min(line, max(0, lines.count - 1))

        return lines.prefix(target).reduce(0) { location, line in
            location + (line as NSString).length + 1
        }
    }

    private func showError(title: String, detail: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        alert.alertStyle = .critical
        alert.runModal()
    }

    private static let defaultDocument = """
    # Untitled

    Start writing Markdown.

    - Use the toolbar or keyboard shortcuts for common markup.
    - Switch between Edit, Split, and Preview.
    - Save as `.md` and make Markup the default app for Markdown files.
    """

    private static let editableContentTypes: [UTType] = [
        "md",
        "markdown",
        "mdown",
        "mkd",
        "txt"
    ].compactMap { UTType(filenameExtension: $0) }

    private static let saveContentTypes: [UTType] = [
        "md",
        "markdown",
        "txt"
    ].compactMap { UTType(filenameExtension: $0) }
}
