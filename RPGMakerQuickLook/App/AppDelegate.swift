import Cocoa

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: NSWindow?
    private var statusLabel: NSTextField?
    private var didReceiveFiles = false
    private var pendingStatusMessage: String?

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
        window.title = "RPG Maker Quick Look"
        window.contentView = hostingView
        window.center()
        window.makeKeyAndOrderFront(nil)
        self.window = window

        if didReceiveFiles {
            window.orderFrontRegardless()
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        log("open urls: \(urls.map(\.path).joined(separator: ", "))")
        didReceiveFiles = true
        convertFiles(at: urls)
    }

    func application(_ sender: NSApplication, openFile filename: String) -> Bool {
        log("openFile: \(filename)")
        didReceiveFiles = true
        convertFiles(at: [URL(fileURLWithPath: filename)])
        return true
    }

    func application(_ sender: NSApplication, openFiles filenames: [String]) {
        log("openFiles: \(filenames.joined(separator: ", "))")
        didReceiveFiles = true
        convertFiles(at: filenames.map { URL(fileURLWithPath: $0) })
        sender.reply(toOpenOrPrint: .success)
    }

    @objc
    private func handleOpenDocuments(event: NSAppleEventDescriptor, replyEvent: NSAppleEventDescriptor) {
        log("AppleEvent open documents received")
        didReceiveFiles = true

        guard let descriptorList = event.paramDescriptor(forKeyword: keyDirectObject) else {
            log("AppleEvent has no direct object")
            updateStatus("No files were provided.")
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

        log("AppleEvent urls: \(urls.map(\.path).joined(separator: ", "))")
        convertFiles(at: urls)
    }

    private func convertFiles(at urls: [URL]) {
        log("convertFiles input: \(urls.map(\.path).joined(separator: ", "))")
        let supportedURLs = urls.filter { url in
            let ext = url.pathExtension.lowercased()
            return ext == "rpgmvp" || ext == "png_"
        }

        guard !supportedURLs.isEmpty else {
            log("no supported urls")
            updateStatus("No .rpgmvp or .png_ files were provided.")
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
                log("converted \(sourceURL.path) -> \(outputURL.path)")
                convertedCount += 1
            } catch {
                log("failed \(sourceURL.path): \(error)")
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

    private func log(_ message: String) {
        let line = "\(Date()) \(message)\n"
        let logURL = URL(fileURLWithPath: "/tmp/RPGMakerQuickLook.log")
        if let data = line.data(using: .utf8) {
            if FileManager.default.fileExists(atPath: logURL.path),
               let handle = try? FileHandle(forWritingTo: logURL) {
                try? handle.seekToEnd()
                try? handle.write(contentsOf: data)
                try? handle.close()
            } else {
                try? data.write(to: logURL, options: [.atomic])
            }
        }
    }
}
