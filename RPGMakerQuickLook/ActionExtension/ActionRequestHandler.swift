import Foundation
import UniformTypeIdentifiers

final class ActionRequestHandler: NSObject, NSExtensionRequestHandling {
    private let supportedTypeIdentifiers = [
        "org.rpgmaker.rpgmvp",
        "org.rpgmaker.png-encrypted"
    ]

    func beginRequest(with context: NSExtensionContext) {
        let group = DispatchGroup()
        let state = ConversionState()

        for inputItem in context.inputItems {
            guard let item = inputItem as? NSExtensionItem,
                  let attachments = item.attachments else {
                continue
            }

            for attachment in attachments {
                guard let typeIdentifier = supportedRPGMakerTypeIdentifier(for: attachment) else {
                    continue
                }

                state.markTaskStarted()
                group.enter()
                attachment.loadInPlaceFileRepresentation(forTypeIdentifier: typeIdentifier) { fileURL, _, error in
                    defer { group.leave() }

                    if let error {
                        state.appendFailure(error.localizedDescription)
                        return
                    }

                    guard let fileURL else {
                        state.appendFailure("Unable to read selected file URL.")
                        return
                    }

                    let didStartAccessing = fileURL.startAccessingSecurityScopedResource()
                    defer {
                        if didStartAccessing {
                            fileURL.stopAccessingSecurityScopedResource()
                        }
                    }

                    do {
                        let pngData = try RPGMakerPNGRestorer.restorePNGData(from: fileURL)
                        let outputURL = Self.uniquePNGOutputURL(for: fileURL)
                        try pngData.write(to: outputURL, options: [.atomic])
                        state.markProcessed()
                    } catch {
                        state.appendFailure("\(fileURL.lastPathComponent): \(error.localizedDescription)")
                    }
                }
            }
        }

        group.notify(queue: .main) {
            let snapshot = state.snapshot()

            guard snapshot.didStartTask else {
                let error = NSError(
                    domain: "local.rpgmaker.quicklook.action",
                    code: 1,
                    userInfo: [NSLocalizedDescriptionKey: "No .rpgmvp or .png_ files were selected."]
                )
                context.cancelRequest(withError: error)
                return
            }

            if snapshot.didProcessFile && snapshot.failures.isEmpty {
                context.completeRequest(returningItems: nil)
                return
            }

            let message = snapshot.failures.isEmpty
                ? "No .rpgmvp or .png_ files were selected."
                : snapshot.failures.joined(separator: "\n")
            let error = NSError(
                domain: "local.rpgmaker.quicklook.action",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: message]
            )
            context.cancelRequest(withError: error)
        }
    }

    private func supportedRPGMakerTypeIdentifier(for attachment: NSItemProvider) -> String? {
        supportedTypeIdentifiers.first { typeIdentifier in
            attachment.hasItemConformingToTypeIdentifier(typeIdentifier)
        }
    }

    private static func uniquePNGOutputURL(for sourceURL: URL) -> URL {
        let directoryURL = sourceURL.deletingLastPathComponent()
        let baseName = sourceURL.deletingPathExtension().lastPathComponent
        var candidateURL = directoryURL
            .appendingPathComponent(baseName)
            .appendingPathExtension("png")

        var index = 2
        while FileManager.default.fileExists(atPath: candidateURL.path) {
            candidateURL = directoryURL
                .appendingPathComponent("\(baseName) \(index)")
                .appendingPathExtension("png")
            index += 1
        }

        return candidateURL
    }
}

private final class ConversionState: @unchecked Sendable {
    private let lock = NSLock()
    private var failures: [String] = []
    private var didStartTask = false
    private var didProcessFile = false

    func markTaskStarted() {
        lock.withLock {
            didStartTask = true
        }
    }

    func appendFailure(_ failure: String) {
        lock.withLock {
            failures.append(failure)
        }
    }

    func markProcessed() {
        lock.withLock {
            didProcessFile = true
        }
    }

    func snapshot() -> (didStartTask: Bool, didProcessFile: Bool, failures: [String]) {
        lock.withLock {
            (didStartTask, didProcessFile, failures)
        }
    }
}
