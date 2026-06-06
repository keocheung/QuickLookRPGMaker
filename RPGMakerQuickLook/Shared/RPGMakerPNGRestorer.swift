import AppKit
import CoreGraphics
import Foundation
import ImageIO

enum RPGMakerPNGRestorer {
    enum RestoreError: Error {
        case fileTooSmall
        case notDecodablePNG
    }

    private static let defaultHeaderLength = 16
    private static let pngHeader = Data([
        0x89, 0x50, 0x4E, 0x47,
        0x0D, 0x0A, 0x1A, 0x0A,
        0x00, 0x00, 0x00, 0x0D,
        0x49, 0x48, 0x44, 0x52
    ])

    static func restorePNGData(from fileURL: URL) throws -> Data {
        let encryptedData = try Data(contentsOf: fileURL, options: [.mappedIfSafe])
        return try restorePNGData(from: encryptedData)
    }

    static func restorePNGData(from encryptedData: Data, headerLength: Int = defaultHeaderLength) throws -> Data {
        let headerLength = min(max(headerLength, 0), pngHeader.count)
        let bytesToDrop = headerLength * 2

        guard encryptedData.count > bytesToDrop else {
            throw RestoreError.fileTooSmall
        }

        var restoredData = Data()
        restoredData.reserveCapacity(encryptedData.count - headerLength)
        restoredData.append(pngHeader.prefix(headerLength))
        restoredData.append(encryptedData.dropFirst(bytesToDrop))

        guard imageSize(forPNGData: restoredData) != nil else {
            throw RestoreError.notDecodablePNG
        }

        return restoredData
    }

    static func imageSize(forPNGData data: Data) -> CGSize? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? CGFloat,
              let height = properties[kCGImagePropertyPixelHeight] as? CGFloat else {
            return nil
        }

        return CGSize(width: width, height: height)
    }
}
