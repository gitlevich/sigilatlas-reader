import MarkupCore
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var document: DocumentStore

    var body: some View {
        VStack(spacing: 0) {
            HSplitView {
                if document.showOutline {
                    OutlinePane()
                        .frame(minWidth: 170, idealWidth: 220, maxWidth: 300)
                }

                switch document.viewMode {
                case .editor:
                    EditorPane()
                        .frame(minWidth: 360)
                case .split:
                    HSplitView {
                        EditorPane()
                            .frame(minWidth: 320)
                        PreviewPane()
                            .frame(minWidth: 320)
                    }
                case .preview:
                    PreviewPane()
                        .frame(minWidth: 360)
                }
            }

            Divider()
            StatusBar()
        }
        .frame(minWidth: 760, minHeight: 500)
        .navigationTitle(document.windowTitle)
        .toolbar { appToolbar }
    }

    @ToolbarContentBuilder
    private var appToolbar: some ToolbarContent {
        ToolbarItemGroup {
            Button {
                document.format(.heading(2))
            } label: {
                Label("Heading", systemImage: "textformat.size")
            }
            .help("Heading")

            Button {
                document.format(.bold)
            } label: {
                Label("Bold", systemImage: "bold")
            }
            .help("Bold")

            Button {
                document.format(.italic)
            } label: {
                Label("Italic", systemImage: "italic")
            }
            .help("Italic")

            Button {
                document.format(.link)
            } label: {
                Label("Link", systemImage: "link")
            }
            .help("Link")
        }

        ToolbarItemGroup {
            Button {
                document.format(.unorderedList)
            } label: {
                Label("List", systemImage: "list.bullet")
            }
            .help("List")

            Button {
                document.format(.taskList)
            } label: {
                Label("Task", systemImage: "checklist")
            }
            .help("Task")

            Button {
                document.format(.codeBlock)
            } label: {
                Label("Code Block", systemImage: "curlybraces")
            }
            .help("Code Block")
        }

        ToolbarItemGroup {
            Button {
                document.showOutline.toggle()
            } label: {
                Label("Outline", systemImage: "sidebar.left")
            }
            .help("Outline")

            Picker("View", selection: $document.viewMode) {
                ForEach(ViewMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 210)
        }
    }
}

private struct EditorPane: View {
    @EnvironmentObject private var document: DocumentStore

    var body: some View {
        MarkdownTextView(
            text: $document.text,
            selectedRange: $document.selectedRange,
            selectionRequest: document.selectionRequest
        )
        .background(Color(nsColor: .textBackgroundColor))
    }
}

private struct PreviewPane: View {
    @EnvironmentObject private var document: DocumentStore

    var body: some View {
        MarkdownPreviewView(
            html: document.rendered.html,
            baseURL: document.fileURL?.deletingLastPathComponent()
        )
        .background(Color(nsColor: .textBackgroundColor))
    }
}

private struct OutlinePane: View {
    @EnvironmentObject private var document: DocumentStore

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Outline")
                    .font(.headline)
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            Divider()

            if document.rendered.outline.isEmpty {
                Spacer()
                Text("No headings")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Spacer()
            } else {
                List(document.rendered.outline) { heading in
                    Button {
                        document.goToLine(heading.line)
                    } label: {
                        Text(heading.title)
                            .lineLimit(2)
                            .padding(.leading, CGFloat(max(0, heading.level - 1)) * 12)
                    }
                    .buttonStyle(.plain)
                    .help(heading.title)
                }
                .listStyle(.sidebar)
            }
        }
        .background(Color(nsColor: .controlBackgroundColor))
    }
}

private struct StatusBar: View {
    @EnvironmentObject private var document: DocumentStore

    var body: some View {
        HStack(spacing: 14) {
            Text(document.statusLocation)
                .lineLimit(1)
                .truncationMode(.middle)

            Spacer()

            Text("\(document.stats.words) words")
            Text("\(document.stats.characters) chars")
            Text("\(document.stats.lines) lines")
            if document.stats.readingMinutes > 0 {
                Text("\(document.stats.readingMinutes) min read")
            }
            Text(document.isModified ? "Edited" : "Saved")
                .foregroundStyle(document.isModified ? .orange : .secondary)
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color(nsColor: .windowBackgroundColor))
    }
}
