import Foundation

struct ProcessedFileRecord: Codable, Equatable {
    let identifier: String
    let fileSize: Int64
    let modificationDate: Date

    enum CodingKeys: String, CodingKey {
        case identifier
        case fileSize
        case modificationDate
    }
}

struct ProcessedIndex: Codable, Equatable {
    var entries: [String: ProcessedFileRecord]

    static let empty = ProcessedIndex(entries: [:])
}

final class ProcessedIndexStore {
    private let fileManager: FileManager
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let fileURL: URL

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
        let appSupport = try? fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directory = (appSupport ?? URL(fileURLWithPath: NSTemporaryDirectory()))
            .appendingPathComponent("Dropline", isDirectory: true)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        self.fileURL = directory.appendingPathComponent("processed-index.json")
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    }

    func load() -> ProcessedIndex {
        guard let data = try? Data(contentsOf: fileURL) else {
            return .empty
        }
        return (try? decoder.decode(ProcessedIndex.self, from: data)) ?? .empty
    }

    func save(_ index: ProcessedIndex) {
        guard let data = try? encoder.encode(index) else { return }
        try? data.write(to: fileURL, options: [.atomic])
    }
}
