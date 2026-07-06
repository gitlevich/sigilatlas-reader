import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    weak var documentStore: DocumentStore? {
        didSet { openQueuedURLsIfNeeded() }
    }

    private var queuedURLs: [URL] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard let documentStore else {
            queuedURLs.append(contentsOf: urls)
            return
        }

        documentStore.openFirstURL(urls)
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let documentStore else { return .terminateNow }
        return documentStore.confirmCloseForTermination() ? .terminateNow : .terminateCancel
    }

    private func openQueuedURLsIfNeeded() {
        guard let documentStore, !queuedURLs.isEmpty else { return }
        let urls = queuedURLs
        queuedURLs.removeAll()
        documentStore.openFirstURL(urls)
    }
}
