import Foundation

struct CoordinatorConfiguration {
    let watchedFolder: URL
    let outputFolder: URL
    let jpegQuality: Double
    let preserveOriginals: Bool
    let convertExistingFilesOnLaunch: Bool
    let processedIndex: ProcessedIndex
}

enum CoordinatorEvent {
    case watching
    case converting(String)
    case converted(String, Int)
    case failed(String)
}

final class ConversionCoordinator {
    let eventStream: AsyncStream<CoordinatorEvent>
    private let continuation: AsyncStream<CoordinatorEvent>.Continuation

    private let configuration: CoordinatorConfiguration
    private let processedIndexStore: ProcessedIndexStore
    private var monitor: FolderMonitor?
    private let workQueue = DispatchQueue(label: "converter.coordinator.queue", qos: .utility)
    private let stateQueue = DispatchQueue(label: "converter.coordinator.state")
    private var pendingScanWorkItem: DispatchWorkItem?
    private var isScanning = false
    private var processedIndex: ProcessedIndex

    init(
        configuration: CoordinatorConfiguration,
        processedIndexStore: ProcessedIndexStore
    ) throws {
        let eventSource = AsyncStream.makeStream(of: CoordinatorEvent.self)
        self.eventStream = eventSource.stream
        self.continuation = eventSource.continuation
        self.configuration = configuration
        self.processedIndexStore = processedIndexStore
        self.processedIndex = configuration.processedIndex
        self.monitor = try FolderMonitor(url: configuration.watchedFolder) { [weak self] in
            self?.scheduleScan(initial: false)
        }
    }

    func start() {
        monitor?.start()
        continuation.yield(.watching)
        scheduleScan(initial: configuration.convertExistingFilesOnLaunch)
    }

    func stop() {
        pendingScanWorkItem?.cancel()
        monitor?.stop()
        continuation.finish()
    }

    private func scheduleScan(initial: Bool) {
        stateQueue.async { [weak self] in
            guard let self else { return }
            self.pendingScanWorkItem?.cancel()

            let item = DispatchWorkItem { [weak self] in
                self?.scanFolder(initial: initial)
            }
            self.pendingScanWorkItem = item
            self.workQueue.asyncAfter(deadline: .now() + .milliseconds(initial ? 200 : 600), execute: item)
        }
    }

    private func scanFolder(initial: Bool) {
        stateQueue.sync {
            guard !isScanning else { return }
            isScanning = true
        }
        defer {
            stateQueue.async { [weak self] in
                self?.isScanning = false
            }
        }

        do {
            let fileURLs = try FileManager.default.contentsOfDirectory(
                at: configuration.watchedFolder,
                includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey, .contentModificationDateKey],
                options: [.skipsHiddenFiles]
            )
            let candidates = try fileURLs.filter(ConversionSupport.isEligibleInput(url:))

            for url in candidates {
                try autoreleasepool {
                    try processIfNeeded(url: url, initial: initial)
                }
            }

            continuation.yield(.watching)
        } catch {
            continuation.yield(.failed(error.localizedDescription))
        }
    }

    private func processIfNeeded(url: URL, initial: Bool) throws {
        guard initial || isStable(url: url) else { return }

        let metadata = try ConversionSupport.metadata(for: url)
        if processedIndex.entries[metadata.identifier] != nil {
            return
        }

        continuation.yield(.converting(url.lastPathComponent))
        let outputURL = ConversionSupport.outputURL(for: url, outputFolder: configuration.outputFolder)
        try HEICConverter.convert(inputURL: url, outputURL: outputURL, quality: configuration.jpegQuality)

        if !configuration.preserveOriginals {
            try? FileManager.default.removeItem(at: url)
        }

        let record = ProcessedFileRecord(
            identifier: metadata.identifier,
            fileSize: metadata.size,
            modificationDate: metadata.modificationDate
        )
        processedIndex.entries[record.identifier] = record
        processedIndexStore.save(processedIndex)
        continuation.yield(.converted(url.lastPathComponent, processedIndex.entries.count))
    }

    private func isStable(url: URL) -> Bool {
        let first = try? ConversionSupport.metadata(for: url)
        Thread.sleep(forTimeInterval: 0.6)
        let second = try? ConversionSupport.metadata(for: url)
        return first?.size == second?.size && first?.modificationDate == second?.modificationDate
    }
}
