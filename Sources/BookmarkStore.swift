import Foundation

enum FolderAccessError: LocalizedError, Equatable {
    case missingFolder
    case staleBookmark(String)
    case folderDoesNotExist(String)
    case folderIsNotDirectory(String)
    case accessDenied(String)

    var errorDescription: String? {
        switch self {
        case .missingFolder:
            return "Folder selection is missing."
        case .staleBookmark(let path):
            return "The saved permission for \(path) is stale. Please reselect the folder."
        case .folderDoesNotExist(let path):
            return "The folder at \(path) could not be found."
        case .folderIsNotDirectory(let path):
            return "The item at \(path) is not a folder. Please choose a folder."
        case .accessDenied(let path):
            return "The app could not access \(path). Please reselect the folder."
        }
    }
}

struct ScopedURL {
    let url: URL
    private let stop: () -> Void

    init(url: URL, stop: @escaping () -> Void = {}) {
        self.url = url
        self.stop = stop
    }

    func stopAccess() {
        stop()
    }
}

final class BookmarkStore {
    private let allowsDevelopmentFallback: Bool

    init(allowsDevelopmentFallback: Bool = {
#if DEBUG
        true
#else
        false
#endif
    }()) {
        self.allowsDevelopmentFallback = allowsDevelopmentFallback
    }

    func makeBookmark(for folder: URL) throws -> FolderAccessToken {
        try validateDirectory(folder, pathHint: folder.path, requiresWritable: false)

        do {
            let data = try folder.bookmarkData(
                options: [.withSecurityScope],
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            return FolderAccessToken(pathHint: folder.path, bookmarkData: data, usesSecurityScope: true)
        } catch {
            guard allowsDevelopmentFallback else {
                throw FolderAccessError.accessDenied(folder.path)
            }
            return try makeDevelopmentBookmark(for: folder)
        }
    }

    func resolveBookmark(_ token: FolderAccessToken?, requiresWritable: Bool = false) throws -> ScopedURL {
        guard let token else {
            throw FolderAccessError.missingFolder
        }

        if let bookmarkData = token.bookmarkData {
            var isStale = false
            let url = try URL(
                resolvingBookmarkData: bookmarkData,
                options: token.usesSecurityScope ? [.withSecurityScope] : [],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )

            guard !isStale else {
                throw FolderAccessError.staleBookmark(token.pathHint)
            }

            if token.usesSecurityScope {
                if url.startAccessingSecurityScopedResource() {
                    try validateDirectory(url, pathHint: token.pathHint, requiresWritable: requiresWritable)
                    return ScopedURL(url: url) {
                        url.stopAccessingSecurityScopedResource()
                    }
                }

                guard allowsDevelopmentFallback else {
                    throw FolderAccessError.accessDenied(token.pathHint)
                }
            }

            guard token.usesSecurityScope || allowsDevelopmentFallback else {
                throw FolderAccessError.accessDenied(token.pathHint)
            }

            try validateDirectory(url, pathHint: token.pathHint, requiresWritable: requiresWritable)
            return ScopedURL(url: url)
        }

        guard allowsDevelopmentFallback else {
            throw FolderAccessError.accessDenied(token.pathHint)
        }

        let url = URL(fileURLWithPath: token.pathHint, isDirectory: true)
        try validateDirectory(url, pathHint: token.pathHint, requiresWritable: requiresWritable)
        return ScopedURL(url: url)
    }

    private func makeDevelopmentBookmark(for folder: URL) throws -> FolderAccessToken {
        do {
            let data = try folder.bookmarkData(
                options: [],
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            return FolderAccessToken(pathHint: folder.path, bookmarkData: data, usesSecurityScope: false)
        } catch {
            return FolderAccessToken(pathHint: folder.path, bookmarkData: nil, usesSecurityScope: false)
        }
    }

    private func validateDirectory(_ url: URL, pathHint: String, requiresWritable: Bool) throws {
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw FolderAccessError.folderDoesNotExist(pathHint)
        }

        let values = try url.resourceValues(forKeys: [.isDirectoryKey, .isReadableKey, .isWritableKey])
        guard values.isDirectory == true else {
            throw FolderAccessError.folderIsNotDirectory(pathHint)
        }
        guard values.isReadable != false else {
            throw FolderAccessError.accessDenied(pathHint)
        }
        if requiresWritable, values.isWritable != true {
            throw FolderAccessError.accessDenied(pathHint)
        }
    }
}
