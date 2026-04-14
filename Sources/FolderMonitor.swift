import Foundation

final class FolderMonitor {
    private let url: URL
    private let fileDescriptor: CInt
    private let queue = DispatchQueue(label: "folder.monitor.queue")
    private var source: DispatchSourceFileSystemObject?
    private let handler: @Sendable () -> Void

    init(url: URL, handler: @escaping @Sendable () -> Void) throws {
        self.url = url
        self.handler = handler
        fileDescriptor = open(url.path, O_EVTONLY)
        if fileDescriptor == -1 {
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno))
        }
    }

    deinit {
        stop()
    }

    func start() {
        guard source == nil else { return }
        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fileDescriptor,
            eventMask: [.write, .rename, .attrib, .extend],
            queue: queue
        )
        source.setEventHandler(handler: handler)
        source.setCancelHandler { [fileDescriptor] in
            close(fileDescriptor)
        }
        self.source = source
        source.resume()
    }

    func stop() {
        source?.cancel()
        source = nil
    }
}
