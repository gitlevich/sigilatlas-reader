import SwiftUI

@main
struct MarkupApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var document = DocumentStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(document)
                .onAppear {
                    appDelegate.documentStore = document
                }
        }
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New") {
                    document.newDocument()
                }
                .keyboardShortcut("n", modifiers: [.command])

                Button("Open...") {
                    document.openPanel()
                }
                .keyboardShortcut("o", modifiers: [.command])
            }

            CommandGroup(replacing: .saveItem) {
                Button("Save") {
                    document.save()
                }
                .keyboardShortcut("s", modifiers: [.command])

                Button("Save As...") {
                    document.saveAs()
                }
                .keyboardShortcut("s", modifiers: [.command, .shift])
            }

            CommandMenu("Format") {
                Button("Bold") {
                    document.format(.bold)
                }
                .keyboardShortcut("b", modifiers: [.command])

                Button("Italic") {
                    document.format(.italic)
                }
                .keyboardShortcut("i", modifiers: [.command])

                Button("Inline Code") {
                    document.format(.inlineCode)
                }
                .keyboardShortcut("`", modifiers: [.command])

                Button("Link") {
                    document.format(.link)
                }
                .keyboardShortcut("k", modifiers: [.command])

                Divider()

                Button("Heading 1") {
                    document.format(.heading(1))
                }
                .keyboardShortcut("1", modifiers: [.command, .option])

                Button("Heading 2") {
                    document.format(.heading(2))
                }
                .keyboardShortcut("2", modifiers: [.command, .option])

                Button("Heading 3") {
                    document.format(.heading(3))
                }
                .keyboardShortcut("3", modifiers: [.command, .option])

                Divider()

                Button("Quote") {
                    document.format(.quote)
                }
                .keyboardShortcut("'", modifiers: [.command])

                Button("Bulleted List") {
                    document.format(.unorderedList)
                }
                .keyboardShortcut("8", modifiers: [.command, .shift])

                Button("Numbered List") {
                    document.format(.orderedList)
                }
                .keyboardShortcut("7", modifiers: [.command, .shift])

                Button("Task List") {
                    document.format(.taskList)
                }

                Button("Code Block") {
                    document.format(.codeBlock)
                }
                .keyboardShortcut("`", modifiers: [.command, .shift])
            }

            CommandMenu("View") {
                Picker("Mode", selection: $document.viewMode) {
                    ForEach(ViewMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }

                Toggle("Outline", isOn: $document.showOutline)
                    .keyboardShortcut("0", modifiers: [.command, .option])
            }
        }
    }
}
