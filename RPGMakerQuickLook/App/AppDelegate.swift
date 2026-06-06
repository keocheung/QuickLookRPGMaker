import Cocoa

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: NSWindow?
    private var statusLabel: NSTextField?
    private var didReceiveFiles = false
    private var pendingStatusMessage: String?
    private var shouldQuitAfterConversion = false

    func applicationWillFinishLaunching(_ notification: Notification) {
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleOpenDocuments(event:replyEvent:)),
            forEventClass: AEEventClass(kCoreEventClass),
            andEventID: AEEventID(kAEOpenDocuments)
        )
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let contentView = NSTextField(labelWithString: "Open .rpgmvp or .png_ files with this app to convert them to PNG.")
        contentView.alignment = .center
        contentView.font = .systemFont(ofSize: 14)
        contentView.translatesAutoresizingMaskIntoConstraints = false
        self.statusLabel = contentView
        if let pendingStatusMessage {
            contentView.stringValue = pendingStatusMessage
        }

        let hostingView = NSView(frame: NSRect(x: 0, y: 0, width: 460, height: 180))
        hostingView.addSubview(contentView)
        NSLayoutConstraint.activate([
            contentView.centerXAnchor.constraint(equalTo: hostingView.centerXAnchor),
            contentView.centerYAnchor.constraint(equalTo: hostingView.centerYAnchor)
        ])

        let window = NSWindow(
            contentRect: hostingView.frame,
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "QuickLookRPGMaker"
        window.contentView = hostingView
        window.center()
        window.makeKeyAndOrderFront(nil)
        self.window = window

        if didReceiveFiles {
            window.orderFrontRegardless()
        }
    }

    @objc
    private func handleOpenDocuments(event: NSAppleEventDescriptor, replyEvent: NSAppleEventDescriptor) {
        didReceiveFiles = true
        shouldQuitAfterConversion = true

        guard let descriptorList = event.paramDescriptor(forKeyword: keyDirectObject) else {
            updateStatus("No files were provided.")
            quitAfterConversionIfNeeded()
            return
        }

        var urls: [URL] = []
        for index in 1...descriptorList.numberOfItems {
            guard let item = descriptorList.atIndex(index) else {
                continue
            }

            if let fileURL = item.fileURLValue {
                urls.append(fileURL)
            } else if let path = item.stringValue {
                urls.append(URL(fileURLWithPath: path))
            }
        }

        convertFiles(at: urls)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    private func convertFiles(at urls: [URL]) {
        let supportedURLs = urls.filter { url in
            let ext = url.pathExtension.lowercased()
            return ext == "rpgmvp" || ext == "png_"
        }

        guard !supportedURLs.isEmpty else {
            updateStatus("No .rpgmvp or .png_ files were provided.")
            quitAfterConversionIfNeeded()
            return
        }

        var convertedCount = 0
        var failures: [String] = []

        for sourceURL in supportedURLs {
            let didAccess = sourceURL.startAccessingSecurityScopedResource()
            defer {
                if didAccess {
                    sourceURL.stopAccessingSecurityScopedResource()
                }
            }

            do {
                let outputURL = availableOutputURL(for: sourceURL)
                let pngData = try RPGMakerPNGRestorer.restorePNGData(from: sourceURL)
                try pngData.write(to: outputURL, options: [.atomic])
                convertedCount += 1
            } catch {
                failures.append("\(sourceURL.lastPathComponent): \(error.localizedDescription)")
            }
        }

        var message = "Converted \(convertedCount) file"
        if convertedCount != 1 {
            message += "s"
        }

        if !failures.isEmpty {
            message += "\nFailed:\n" + failures.joined(separator: "\n")
        }

        updateStatus(message)
        quitAfterConversionIfNeeded()
    }

    private func availableOutputURL(for sourceURL: URL) -> URL {
        let directoryURL = sourceURL.deletingLastPathComponent()
        let baseName = sourceURL.deletingPathExtension().lastPathComponent
        let preferredURL = directoryURL.appendingPathComponent(baseName).appendingPathExtension("png")

        guard FileManager.default.fileExists(atPath: preferredURL.path) else {
            return preferredURL
        }

        var index = 1
        while true {
            let suffix = index == 1 ? "-converted" : "-converted-\(index)"
            let candidateURL = directoryURL.appendingPathComponent(baseName + suffix).appendingPathExtension("png")
            if !FileManager.default.fileExists(atPath: candidateURL.path) {
                return candidateURL
            }
            index += 1
        }
    }

    private func updateStatus(_ message: String) {
        pendingStatusMessage = message

        DispatchQueue.main.async { [weak self] in
            self?.statusLabel?.stringValue = message
            self?.window?.orderFrontRegardless()
        }
    }

    private func quitAfterConversionIfNeeded() {
        guard shouldQuitAfterConversion else {
            return
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            NSApplication.shared.terminate(nil)
        }
    }
}
