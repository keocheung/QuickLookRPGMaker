import Foundation
import QuickLookThumbnailing

final class ThumbnailProvider: QLThumbnailProvider {
    override func provideThumbnail(for request: QLFileThumbnailRequest, _ handler: @escaping (QLThumbnailReply?, Error?) -> Void) {
        do {
            let pngData = try RPGMakerPNGRestorer.restorePNGData(from: request.fileURL)
            let temporaryURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
                .appendingPathExtension("png")
            try pngData.write(to: temporaryURL, options: [.atomic])
            handler(QLThumbnailReply(imageFileURL: temporaryURL), nil)
        } catch {
            handler(nil, error)
        }
    }
}
