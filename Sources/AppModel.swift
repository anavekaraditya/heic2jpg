import AppKit
import Foundation

@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var settings: AppSettings
    @Published private(set) var status: AppStatus = .idle
    @Published private(set) var processedCount: Int = 0
    @Published private(set) var lastConvertedFileName: String?
    @Published private(set) var lastErrorMessage: String?

    private let settingsStore: SettingsStore
    private let bookmarkStore: BookmarkStore
    private let processedIndexStore: ProcessedIndexStore
    private let openPanelProvider: FolderSelectionProviding
    private var coordinator: ConversionCoordinator?
    private var statusTask: Task<Void, Never>?
    private var watchedFolderAccess: ScopedURL?
    private var outputFolderAccess: ScopedURL?

    init(
        settingsStore: SettingsStore = .init(),
        bookmarkStore: BookmarkStore = .init(),
        processedIndexStore: ProcessedIndexStore = .init(),
        openPanelProvider: FolderSelectionProviding? = nil
    ) {
        self.settingsStore = settingsStore
        self.bookmarkStore = bookmarkStore
        self.processedIndexStore = processedIndexStore
        self.openPanelProvider = openPanelProvider ?? OpenPanelFolderSelector()
        self.settings = settingsStore.load()
        seedDefaultFoldersIfNeeded()
        self.processedCount = processedIndexStore.load().entries.count
        configureCoordinator()
    }

    var watchedFolderDisplayName: String {
        settings.watchedFolderBookmark?.lastPathComponent ?? "Not selected"
    }

    var watchedFolderPath: String {
        settings.watchedFolderBookmark?.pathHint ?? "Choose the folder where incoming HEIC photos appear."
    }

    var outputFolderDisplayName: String {
        settings.outputFolderBookmark?.lastPathComponent ?? "Not selected"
    }

    var outputFolderPath: String {
        settings.outputFolderBookmark?.pathHint ?? "Choose the folder where finished JPEGs should be saved."
    }

    var canStartWatching: Bool {
        settings.watchedFolderBookmark != nil && settings.outputFolderBookmark != nil
    }

    var statusTitle: String {
        switch status {
        case .idle:
            return "Ready"
        case .watching:
            return settings.watchedFolderBookmark.map { "Watching \($0.lastPathComponent)" } ?? "Active"
        case .converting:
            return "Converting"
        case .permissionNeeded:
            return "Finish Setup"
        case .failed:
            return "Review Needed"
        }
    }

    var statusMessage: String {
        switch status {
        case .idle:
            return "Dropline stays on this Mac and only touches the folders you choose."
        case .watching:
            return "Incoming HEIC photos are turned into share-ready JPEGs automatically."
        case .converting:
            return "Finishing a new image now."
        case .permissionNeeded:
            return lastErrorMessage ?? "Choose a source folder and an output folder to start converting on this Mac."
        case .failed:
            return lastErrorMessage ?? "Something interrupted the flow."
        }
    }

    var setupNote: String {
        "Dropline processes images entirely on-device. No uploads. No analytics."
    }

    var versionDescription: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: kCFBundleVersionKey as String) as? String ?? "1"
        return "Version \(version) (\(build))"
    }

    var menuBarSymbolName: String {
        "MenuBarIcon"
    }

    func chooseWatchedFolder() {
        selectFolder(title: "Choose the folder AirDrop saves into") { [weak self] folder in
            self?.updateWatchedFolder(folder)
        }
    }

    func chooseOutputFolder() {
        selectFolder(title: "Choose the folder for converted JPEGs") { [weak self] folder in
            self?.updateOutputFolder(folder)
        }
    }

    func revealWatchedFolder() {
        reveal(settings.watchedFolderBookmark)
    }

    func revealOutputFolder() {
        reveal(settings.outputFolderBookmark)
    }

    func setJPEGQuality(_ newValue: Double) {
        settings.jpegQuality = newValue
        persistSettingsAndRestart()
    }

    func setPreserveOriginals(_ newValue: Bool) {
        settings.preserveOriginals = newValue
        persistSettingsAndRestart()
    }

    func setConvertExistingFilesOnLaunch(_ newValue: Bool) {
        settings.convertExistingFilesOnLaunch = newValue
        persistSettingsAndRestart()
    }

    func clearHistory() {
        processedIndexStore.save(.empty)
        processedCount = 0
        lastErrorMessage = nil
        configureCoordinator()
    }

    func resetFolderAccess() {
        settings.watchedFolderBookmark = nil
        settings.outputFolderBookmark = nil
        lastConvertedFileName = nil
        lastErrorMessage = nil
        persistSettingsAndRestart()
    }

    private func updateWatchedFolder(_ folder: URL) {
        do {
            settings.watchedFolderBookmark = try bookmarkStore.makeBookmark(for: folder)
            lastErrorMessage = nil
            persistSettingsAndRestart()
        } catch {
            presentFolderAccessIssue(error, fallback: "Could not save watched folder permission.")
        }
    }

    private func updateOutputFolder(_ folder: URL) {
        do {
            settings.outputFolderBookmark = try bookmarkStore.makeBookmark(for: folder)
            lastErrorMessage = nil
            persistSettingsAndRestart()
        } catch {
            presentFolderAccessIssue(error, fallback: "Could not save output folder permission.")
        }
    }

    private func selectFolder(title: String, onSelect: (URL) -> Void) {
        guard let folder = openPanelProvider.selectFolder(title: title) else { return }
        onSelect(folder)
    }

    private func reveal(_ bookmark: FolderAccessToken?) {
        guard let bookmark else { return }
        do {
            let resolved = try bookmarkStore.resolveBookmark(bookmark)
            NSWorkspace.shared.activateFileViewerSelecting([resolved.url])
            resolved.stopAccess()
        } catch {
            presentFolderAccessIssue(error, fallback: "Could not reveal the folder.")
        }
    }

    private func persistSettingsAndRestart() {
        settingsStore.save(settings)
        configureCoordinator()
    }

    private func seedDefaultFoldersIfNeeded() {
#if DEBUG
        guard let downloadsFolder = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first else { return }

        if settings.watchedFolderBookmark == nil, let bookmark = try? bookmarkStore.makeBookmark(for: downloadsFolder) {
            settings.watchedFolderBookmark = bookmark
        }

        if settings.outputFolderBookmark == nil {
            let outputFolder = downloadsFolder.appendingPathComponent("Dropline Exports", isDirectory: true)
            try? FileManager.default.createDirectory(at: outputFolder, withIntermediateDirectories: true)
            if let bookmark = try? bookmarkStore.makeBookmark(for: outputFolder) {
                settings.outputFolderBookmark = bookmark
            }
        }

        settingsStore.save(settings)
#endif
    }

    private func configureCoordinator() {
        statusTask?.cancel()
        coordinator?.stop()
        watchedFolderAccess?.stopAccess()
        outputFolderAccess?.stopAccess()
        watchedFolderAccess = nil
        outputFolderAccess = nil

        guard canStartWatching else {
            status = .permissionNeeded
            return
        }

        do {
            let watchedFolder = try bookmarkStore.resolveBookmark(settings.watchedFolderBookmark!)
            let outputFolder = try bookmarkStore.resolveBookmark(settings.outputFolderBookmark!, requiresWritable: true)
            let processed = processedIndexStore.load()
            let configuration = CoordinatorConfiguration(
                watchedFolder: watchedFolder.url,
                outputFolder: outputFolder.url,
                jpegQuality: settings.jpegQuality,
                preserveOriginals: settings.preserveOriginals,
                convertExistingFilesOnLaunch: settings.convertExistingFilesOnLaunch,
                processedIndex: processed
            )

            let newCoordinator = try ConversionCoordinator(
                configuration: configuration,
                processedIndexStore: processedIndexStore
            )
            coordinator = newCoordinator
            watchedFolderAccess = watchedFolder
            outputFolderAccess = outputFolder
            bind(to: newCoordinator)
            newCoordinator.start()
            status = .watching
            lastErrorMessage = nil
        } catch {
            presentConfigurationFailure(error)
        }
    }

    private func bind(to coordinator: ConversionCoordinator) {
        statusTask = Task { [weak self] in
            guard let self else { return }
            for await event in coordinator.eventStream {
                await handle(event)
            }
        }
    }

    private func handle(_ event: CoordinatorEvent) async {
        switch event {
        case .watching:
            status = .watching
            lastErrorMessage = nil
        case .converting(let name):
            status = .converting
            lastConvertedFileName = name
            lastErrorMessage = nil
        case .converted(let name, let count):
            status = .watching
            lastConvertedFileName = name
            processedCount = count
            lastErrorMessage = nil
        case .failed(let message):
            status = .failed
            lastErrorMessage = message
        }
    }

    private func presentConfigurationFailure(_ error: Error) {
        if let accessError = error as? FolderAccessError {
            presentFolderAccessIssue(accessError, fallback: "Folder access needs to be repaired.")
        } else {
            status = .failed
            lastErrorMessage = error.localizedDescription
        }
    }

    private func presentFolderAccessIssue(_ error: Error, fallback: String) {
        status = .permissionNeeded
        if let localizedError = error as? LocalizedError, let description = localizedError.errorDescription {
            lastErrorMessage = description
        } else {
            lastErrorMessage = "\(fallback) \(error.localizedDescription)"
        }
    }
}

enum AppStatus: String {
    case idle
    case watching
    case converting
    case permissionNeeded
    case failed
}
