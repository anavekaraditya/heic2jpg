import Foundation

struct AppSettings: Codable, Equatable {
    var watchedFolderBookmark: FolderAccessToken?
    var outputFolderBookmark: FolderAccessToken?
    var jpegQuality: Double
    var preserveOriginals: Bool
    var convertExistingFilesOnLaunch: Bool

    static let `default` = AppSettings(
        watchedFolderBookmark: nil,
        outputFolderBookmark: nil,
        jpegQuality: 0.92,
        preserveOriginals: true,
        convertExistingFilesOnLaunch: false
    )
}

struct FolderAccessToken: Codable, Equatable {
    let pathHint: String
    let bookmarkData: Data?
    let usesSecurityScope: Bool

    var lastPathComponent: String {
        URL(fileURLWithPath: pathHint).lastPathComponent
    }

    enum CodingKeys: String, CodingKey {
        case pathHint
        case bookmarkData
        case usesSecurityScope
        case path
        case data
    }

    init(pathHint: String, bookmarkData: Data?, usesSecurityScope: Bool) {
        self.pathHint = pathHint
        self.bookmarkData = bookmarkData
        self.usesSecurityScope = usesSecurityScope
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        if let pathHint = try container.decodeIfPresent(String.self, forKey: .pathHint) {
            self.pathHint = pathHint
            self.bookmarkData = try container.decodeIfPresent(Data.self, forKey: .bookmarkData)
            self.usesSecurityScope = try container.decodeIfPresent(Bool.self, forKey: .usesSecurityScope) ?? (bookmarkData != nil)
            return
        }

        if let legacyPath = try container.decodeIfPresent(String.self, forKey: .path) {
            self.pathHint = legacyPath
            self.bookmarkData = nil
            self.usesSecurityScope = false
            return
        }

        self.pathHint = try container.decode(String.self, forKey: .pathHint)
        self.bookmarkData = try container.decodeIfPresent(Data.self, forKey: .data)
        self.usesSecurityScope = try container.decodeIfPresent(Bool.self, forKey: .usesSecurityScope) ?? (bookmarkData != nil)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(pathHint, forKey: .pathHint)
        try container.encodeIfPresent(bookmarkData, forKey: .bookmarkData)
        try container.encode(usesSecurityScope, forKey: .usesSecurityScope)
    }
}

final class SettingsStore {
    private let defaults: UserDefaults
    private let key = "app.settings"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> AppSettings {
        guard let data = defaults.data(forKey: key) else {
            return .default
        }
        return (try? JSONDecoder().decode(AppSettings.self, from: data)) ?? .default
    }

    func save(_ settings: AppSettings) {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        defaults.set(data, forKey: key)
    }
}
