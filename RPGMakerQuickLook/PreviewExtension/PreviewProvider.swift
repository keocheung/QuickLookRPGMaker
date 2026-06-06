import AppKit
import Foundation
import Quartz
import UniformTypeIdentifiers

final class PreviewProvider: QLPreviewProvider, QLPreviewingController {
    func providePreview(for request: QLFilePreviewRequest) async throws -> QLPreviewReply {
        let pngData = try RPGMakerPNGRestorer.restorePNGData(from: request.fileURL)
        let contentSize = RPGMakerPNGRestorer.imageSize(forPNGData: pngData) ?? CGSize(width: 800, height: 600)

        return QLPreviewReply(dataOfContentType: .png, contentSize: contentSize) { _ in
            pngData
        }
    }
}
