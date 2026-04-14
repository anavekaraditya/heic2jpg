import AppKit
import Foundation

@MainActor
protocol FolderSelectionProviding {
    func selectFolder(title: String) -> URL?
}

struct OpenPanelFolderSelector: FolderSelectionProviding {
    func selectFolder(title: String) -> URL? {
        NSApp.activate(ignoringOtherApps: true)

        let panel = NSOpenPanel()
        panel.title = title
        panel.prompt = "Choose"
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.resolvesAliases = true
        panel.level = .floating
        panel.directoryURL = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
        panel.orderFrontRegardless()

        return panel.runModal() == .OK ? panel.url : nil
    }
}
