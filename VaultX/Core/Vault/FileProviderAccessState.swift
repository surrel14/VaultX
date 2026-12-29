import Foundation

/// Shared, non-secret state used by the File Provider extension.
/// The snapshot contains decrypted names and metadata only while the vault is unlocked.
/// It is stored with complete file protection and removed when the vault locks.
enum FileProviderAccessState {
    private static let appGroup = "group.e4fc2ad5bb906cd4.1"
    private static let key = "vaultx.fileprovider.vaultUnlocked"
    private static let snapshotName = "VaultXFileProviderSnapshot.json"

    struct Entry: Codable {
        let id: String
        let parentID: String?
        let name: String
        let isFolder: Bool
        let size: Int64
        let modified: Date?
    }

    struct Snapshot: Codable {
        let vaultName: String
        let entries: [Entry]
        let createdAt: Date
    }

    private static var container: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)
    }

    private static var snapshotURL: URL? {
        container?.appendingPathComponent(snapshotName)
    }

    static var isVaultUnlocked: Bool {
        UserDefaults(suiteName: appGroup)?.bool(forKey: key) ?? false
    }

    static func setVaultUnlocked(_ unlocked: Bool) {
        guard let defaults = UserDefaults(suiteName: appGroup) else { return }
        if unlocked, let container {
            let cache = container.appendingPathComponent("VaultXProviderCache", isDirectory: true)
            try? FileManager.default.createDirectory(
                at: cache,
                withIntermediateDirectories: true,
                attributes: [.protectionKey: FileProtectionType.complete]
            )
        }
        defaults.set(unlocked, forKey: key)
        defaults.synchronize()
        if !unlocked {
            clearSnapshot()
            FileProviderKeychainBridge.clear()
            clearDecryptedCache()
        }
    }

    static func publishSnapshot(vaultName: String, entries: [Entry]) {
        guard let url = snapshotURL else { return }
        let snapshot = Snapshot(vaultName: vaultName, entries: entries, createdAt: Date())
        do {
            let data = try JSONEncoder().encode(snapshot)
            try data.write(to: url, options: [.atomic, .completeFileProtection])
        } catch {
            clearSnapshot()
            setVaultUnlocked(false)
        }
    }

    static func loadSnapshot() -> Snapshot? {
        guard isVaultUnlocked, let url = snapshotURL,
              let data = try? Data(contentsOf: url),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data),
              Date().timeIntervalSince(snapshot.createdAt) <= 10 * 60 else { return nil }
        return snapshot
    }

    static func clearSnapshot() {
        guard let url = snapshotURL else { return }
        try? FileManager.default.removeItem(at: url)
    }

    /// Rimuove le copie decifrate materializzate dal File Provider al blocco.
    static func clearDecryptedCache() {
        guard let container else { return }
        let cache = container.appendingPathComponent("VaultXProviderCache", isDirectory: true)
        try? FileManager.default.removeItem(at: cache)
    }
}
