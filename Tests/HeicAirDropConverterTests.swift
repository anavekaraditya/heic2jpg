import XCTest
import ImageIO
@testable import HeicAirDropConverter

final class HeicAirDropConverterTests: XCTestCase {
    func testSupportedExtensionsAreDetectedCaseInsensitively() {
        XCTAssertTrue(ConversionSupport.isSupported(url: URL(fileURLWithPath: "/tmp/photo.HEIC")))
        XCTAssertTrue(ConversionSupport.isSupported(url: URL(fileURLWithPath: "/tmp/photo.heif")))
        XCTAssertFalse(ConversionSupport.isSupported(url: URL(fileURLWithPath: "/tmp/photo.jpg")))
    }

    func testOutputURLUsesCollisionSuffixes() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let base = directory.appendingPathComponent("IMG_0001.jpg")
        FileManager.default.createFile(atPath: base.path, contents: Data())

        let result = ConversionSupport.outputURL(
            for: URL(fileURLWithPath: "/tmp/IMG_0001.heic"),
            outputFolder: directory
        )

        XCTAssertEqual(result.lastPathComponent, "IMG_0001-converted-1.jpg")
    }

    func testMetadataIdentifierChangesWithFileSize() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let file = directory.appendingPathComponent("sample.heic")
        try Data([1, 2, 3]).write(to: file)
        let first = try ConversionSupport.metadata(for: file)

        try Data([1, 2, 3, 4]).write(to: file)
        let second = try ConversionSupport.metadata(for: file)

        XCTAssertNotEqual(first.identifier, second.identifier)
    }

    func testFolderAccessTokenDecodesLegacyPathFormat() throws {
        let legacy = #"{"path":"/tmp/Downloads"}"#
        let decoded = try JSONDecoder().decode(FolderAccessToken.self, from: Data(legacy.utf8))

        XCTAssertEqual(decoded.pathHint, "/tmp/Downloads")
        XCTAssertNil(decoded.bookmarkData)
        XCTAssertFalse(decoded.usesSecurityScope)
    }

    func testStrictBookmarkStoreRejectsLegacyPathToken() throws {
        let store = BookmarkStore(allowsDevelopmentFallback: false)
        let token = FolderAccessToken(pathHint: "/tmp/Downloads", bookmarkData: nil, usesSecurityScope: false)

        XCTAssertThrowsError(try store.resolveBookmark(token)) { error in
            XCTAssertEqual(error as? FolderAccessError, .accessDenied("/tmp/Downloads"))
        }
    }

    func testBookmarkStoreRejectsNonDirectorySelections() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let fileURL = directory.appendingPathComponent("photo.heic")
        try Data([1]).write(to: fileURL)

        let store = BookmarkStore(allowsDevelopmentFallback: true)

        XCTAssertThrowsError(try store.makeBookmark(for: fileURL)) { error in
            XCTAssertEqual(error as? FolderAccessError, .folderIsNotDirectory(fileURL.path))
        }
    }

    func testEligibleInputRejectsSymbolicLinks() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let target = directory.appendingPathComponent("photo.heic")
        try Data([1, 2, 3]).write(to: target)
        let symlink = directory.appendingPathComponent("linked.heic")
        try FileManager.default.createSymbolicLink(at: symlink, withDestinationURL: target)

        XCTAssertFalse(try ConversionSupport.isEligibleInput(url: symlink))
        XCTAssertTrue(try ConversionSupport.isEligibleInput(url: target))
    }

    func testDestinationPropertiesPreserveOnlyOrientation() {
        let sourceProperties: [CFString: Any] = [
            kCGImagePropertyOrientation: 6,
            kCGImagePropertyGPSDictionary: ["Latitude": 10.0]
        ]

        let destination = HEICConverter.destinationProperties(sourceProperties: sourceProperties, quality: 0.82)

        XCTAssertEqual(destination[kCGImagePropertyOrientation] as? Int, 6)
        XCTAssertNil(destination[kCGImagePropertyGPSDictionary])
        XCTAssertEqual(destination[kCGImageDestinationLossyCompressionQuality] as? Double, 0.82)
    }

    private func makeTemporaryDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}
