import FileProvider
import Foundation
import UniformTypeIdentifiers

/// Read-only File Provider backed by the temporary decrypted metadata snapshot
/// published by VaultX while a vault is unlocked. File contents are not provided yet.
final class FileProviderStore {
    private let fm = FileManager.default
    private let cacheRoot: URL

    init() {
        guard let container = fm.containerURL(
            forSecurityApplicationGroupIdentifier: "group.com.surrel14.VaultX"
        ) else {
            fatalError("Unable to access the App Group container.")
        }
        cacheRoot = container.appendingPathComponent("VaultXProviderCache", isDirectory: true)
        try? fm.createDirectory(at: cacheRoot, withIntermediateDirectories: true)
    }


    func url(for identifier: NSFileProviderItemIdentifier) -> URL? {
        if identifier == .rootContainer { return cacheRoot }
        guard UUID(uuidString: identifier.rawValue) != nil else { return nil }
        return cacheRoot.appendingPathComponent(identifier.rawValue, isDirectory: true)
    }

    func identifier(for url: URL) -> NSFileProviderItemIdentifier? {
        let rootPath = cacheRoot.standardizedFileURL.path
        let filePath = url.standardizedFileURL.path
        guard filePath.hasPrefix(rootPath + "/") else { return nil }
        let last = url.lastPathComponent
        guard UUID(uuidString: last) != nil else { return nil }
        return NSFileProviderItemIdentifier(last)
    }

    func item(for identifier: NSFileProviderItemIdentifier) -> FileProviderItem? {
        guard FileProviderAccessState.isVaultUnlocked,
              let snapshot = FileProviderAccessState.loadSnapshot() else { return nil }
        if identifier == .rootContainer {
            return FileProviderItem.root(name: snapshot.vaultName, url: cacheRoot)
        }
        guard let entry = snapshot.entries.first(where: { $0.id == identifier.rawValue }),
              let url = url(for: identifier) else { return nil }
        return FileProviderItem(entry: entry, url: url)
    }

    func isFolder(identifier: NSFileProviderItemIdentifier) -> Bool? {
        guard FileProviderAccessState.isVaultUnlocked, let snapshot = FileProviderAccessState.loadSnapshot() else { return nil }
        return snapshot.entries.first(where: { $0.id == identifier.rawValue })?.isFolder
    }

    func children(of identifier: NSFileProviderItemIdentifier) -> [FileProviderItem] {
        guard FileProviderAccessState.isVaultUnlocked,
              let snapshot = FileProviderAccessState.loadSnapshot() else { return [] }
        let parentID = identifier == .rootContainer ? nil : identifier.rawValue
        guard identifier == .rootContainer || UUID(uuidString: identifier.rawValue) != nil else { return [] }
        return snapshot.entries
            .filter { $0.parentID == parentID }
            .compactMap { entry in
                guard let url = url(for: NSFileProviderItemIdentifier(entry.id)) else { return nil }
                return FileProviderItem(entry: entry, url: url)
            }
    }
}


final class FileProviderItem: NSObject, NSFileProviderItem {
    let identifier: NSFileProviderItemIdentifier
    let url: URL
    let name: String
    let folder: Bool
    let size: Int64
    let modified: Date?
    private let parentID: String?

    init(entry: FileProviderAccessState.Entry, url: URL) {
        identifier = NSFileProviderItemIdentifier(entry.id)
        self.url = url
        name = entry.name
        folder = entry.isFolder
        size = entry.size
        modified = entry.modified
        parentID = entry.parentID
    }

    private init(rootName: String, url: URL) {
        identifier = .rootContainer
        self.url = url
        name = rootName
        folder = true
        size = 0
        modified = nil
        parentID = nil
    }

    static func root(name: String, url: URL) -> FileProviderItem {
        FileProviderItem(rootName: name, url: url)
    }

    var itemIdentifier: NSFileProviderItemIdentifier { identifier }

    var parentItemIdentifier: NSFileProviderItemIdentifier {
        if identifier == .rootContainer { return .rootContainer }
        guard let parentID else { return .rootContainer }
        return NSFileProviderItemIdentifier(parentID)
    }

    var filename: String { name }

    var typeIdentifier: String {
        if folder { return UTType.folder.identifier }
        return UTType(filenameExtension: (name as NSString).pathExtension)?.identifier
            ?? UTType.data.identifier
    }

    var capabilities: NSFileProviderItemCapabilities {
        // Phase 3 is metadata-only. Actual file content access is intentionally
        // disabled until the secure decryption bridge is implemented.
        []
    }

    var documentSize: NSNumber? {
        folder ? nil : NSNumber(value: size)
    }

    var contentModificationDate: Date? { modified }
}
