import Foundation
import ImageIO
import UniformTypeIdentifiers
import CryptoKit

enum ConversionSupport {
    static let supportedExtensions = Set(["heic", "heif"])

    static func isSupported(url: URL) -> Bool {
        supportedExtensions.contains(url.pathExtension.lowercased())
    }

    static func isEligibleInput(url: URL) throws -> Bool {
        guard isSupported(url: url) else { return false }
        let values = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
        return values.isRegularFile == true && values.isSymbolicLink != true
    }

    static func outputURL(for inputURL: URL, outputFolder: URL) -> URL {
        let baseName = inputURL.deletingPathExtension().lastPathComponent
        let desired = outputFolder.appendingPathComponent("\(baseName).jpg")
        guard !FileManager.default.fileExists(atPath: desired.path) else {
            return makeUniqueOutputURL(baseName: baseName, outputFolder: outputFolder)
        }
        return desired
    }

    static func makeUniqueOutputURL(baseName: String, outputFolder: URL) -> URL {
        let fileManager = FileManager.default
        var counter = 1
        while true {
            let candidate = outputFolder.appendingPathComponent("\(baseName)-converted-\(counter).jpg")
            if !fileManager.fileExists(atPath: candidate.path) {
                return candidate
            }
            counter += 1
        }
    }

    static func metadata(for url: URL) throws -> (identifier: String, size: Int64, modificationDate: Date) {
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        let size = (attributes[.size] as? NSNumber)?.int64Value ?? 0
        let modificationDate = attributes[.modificationDate] as? Date ?? .distantPast
        let digest = SHA256.hash(data: Data(url.standardizedFileURL.path.utf8))
        let obfuscatedPath = digest.map { String(format: "%02x", $0) }.joined()
        return ("\(obfuscatedPath)#\(size)#\(modificationDate.timeIntervalSince1970)", size, modificationDate)
    }
}

enum HEICConverterError: LocalizedError {
    case failedToCreateSource
    case failedToCreateImage
    case failedToCreateDestination
    case failedToFinalize

    var errorDescription: String? {
        switch self {
        case .failedToCreateSource:
            return "Could not read the HEIC file."
        case .failedToCreateImage:
            return "Could not decode the HEIC image."
        case .failedToCreateDestination:
            return "Could not prepare the JPEG output file."
        case .failedToFinalize:
            return "Could not write the JPEG output file."
        }
    }
}

enum HEICConverter {
    static func convert(inputURL: URL, outputURL: URL, quality: Double) throws {
        guard let source = CGImageSourceCreateWithURL(inputURL as CFURL, nil) else {
            throw HEICConverterError.failedToCreateSource
        }

        guard let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            throw HEICConverterError.failedToCreateImage
        }

        guard let destination = CGImageDestinationCreateWithURL(
            outputURL as CFURL,
            UTType.jpeg.identifier as CFString,
            1,
            nil
        ) else {
            throw HEICConverterError.failedToCreateDestination
        }

        let sourceProperties = (CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]) ?? [:]
        let properties = destinationProperties(sourceProperties: sourceProperties, quality: quality)

        CGImageDestinationAddImage(destination, image, properties as CFDictionary)

        guard CGImageDestinationFinalize(destination) else {
            throw HEICConverterError.failedToFinalize
        }
    }

    static func destinationProperties(sourceProperties: [CFString: Any], quality: Double) -> [CFString: Any] {
        var properties: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: quality
        ]
        if let orientation = sourceProperties[kCGImagePropertyOrientation] {
            properties[kCGImagePropertyOrientation] = orientation
        }
        return properties
    }
}
