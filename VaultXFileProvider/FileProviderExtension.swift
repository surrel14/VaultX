import FileProvider
import Foundation
import CryptoKit

final class FileProviderExtension: NSFileProviderExtension {
    private let store = FileProviderStore()

    override func enumerator(
        for containerItemIdentifier: NSFileProviderItemIdentifier
    ) throws -> NSFileProviderEnumerator {
        return FileProviderEnumerator(
            containerItemIdentifier: containerItemIdentifier,
            store: store
        )
    }

    override func item(
        for identifier: NSFileProviderItemIdentifier
    ) throws -> NSFileProviderItem {
        guard FileProviderAccessState.isVaultUnlocked else {
            throw NSFileProviderError(.noSuchItem)
        }
        guard let item = store.item(for: identifier) else {
            throw NSFileProviderError(.noSuchItem)
        }

        return item
    }

    override func urlForItem(
        withPersistentIdentifier identifier: NSFileProviderItemIdentifier
    ) -> URL? {
        return store.url(for: identifier)
    }

    override func persistentIdentifierForItem(
        at url: URL
    ) -> NSFileProviderItemIdentifier? {
        return store.identifier(for: url)
    }

    override func providePlaceholder(
        at url: URL,
        completionHandler: @escaping (Error?) -> Void
    ) {
        guard let identifier = store.identifier(for: url),
              let item = store.item(for: identifier) else {
            completionHandler(NSFileProviderError(.noSuchItem))
            return
        }

        do {
            if item.folder {
                try FileManager.default.createDirectory(
                    at: url,
                    withIntermediateDirectories: true,
                    attributes: [.protectionKey: FileProtectionType.complete]
                )
                completionHandler(nil)
                return
            }

            let placeholder = NSFileProviderManager.placeholderURL(for: url)
            try FileManager.default.createDirectory(
                at: placeholder.deletingLastPathComponent(),
                withIntermediateDirectories: true,
                attributes: [.protectionKey: FileProtectionType.complete]
            )
            try NSFileProviderManager.writePlaceholder(at: placeholder, withMetadata: item)
            completionHandler(nil)
        } catch {
            completionHandler(error)
        }
    }

    override func startProvidingItem(
        at url: URL,
        completionHandler: @escaping (Error?) -> Void
    ) {
        guard FileProviderAccessState.isVaultUnlocked,
              let identifier = store.identifier(for: url),
              let entry = store.entry(for: identifier) else {
            completionHandler(NSFileProviderError(.noSuchItem))
            return
        }

        if entry.isFolder {
            do {
                try FileManager.default.createDirectory(
                    at: url,
                    withIntermediateDirectories: true,
                    attributes: [.protectionKey: FileProtectionType.complete]
                )
                completionHandler(nil)
            } catch {
                completionHandler(error)
            }
            return
        }

        // Il lavoro di decifratura è a blocchi e non usa file temporanei generici.
        // La destinazione è la URL gestita dal File Provider e viene protetta da iOS.
        DispatchQueue.global(qos: .userInitiated).async {
            guard var sharedSession = FileProviderKeychainBridge.load(),
                  let fileID = UUID(uuidString: entry.id) else {
                completionHandler(NSFileProviderError(.noSuchItem))
                return
            }
            defer { FileProviderKeyWiper.wipe(&sharedSession.masterKey) }

            let source = sharedSession.vaultURL
                .appendingPathComponent("files", isDirectory: true)
                .appendingPathComponent(fileID.uuidString + ".vltx")

            do {
                try FileManager.default.createDirectory(
                    at: url.deletingLastPathComponent(),
                    withIntermediateDirectories: true,
                    attributes: [.protectionKey: FileProtectionType.complete]
                )
                if FileManager.default.fileExists(atPath: url.path) {
                    try FileManager.default.removeItem(at: url)
                }
                let key = SymmetricKey(data: sharedSession.masterKey)
                try VaultCrypto.decryptFile(
                    from: source,
                    to: url,
                    fileID: fileID,
                    masterKey: key
                )
                // Se il vault viene bloccato durante la decifratura, non lasciare
                // una copia appena materializzata nella cache del provider.
                guard FileProviderAccessState.isVaultUnlocked,
                      var verificationSession = FileProviderKeychainBridge.load() else {
                    try? FileManager.default.removeItem(at: url)
                    FileProviderAccessState.clearDecryptedCache()
                    completionHandler(NSFileProviderError(.noSuchItem))
                    return
                }
                FileProviderKeyWiper.wipe(&verificationSession.masterKey)
                completionHandler(nil)
            } catch {
                try? FileManager.default.removeItem(at: url)
                completionHandler(error)
            }
        }
    }

    override func stopProvidingItem(at url: URL) {
        // MVP: local-only provider, so there is no remote download to stop.
    }
}


private enum FileProviderKeyWiper {
    static func wipe(_ data: inout Data) {
        guard !data.isEmpty else { return }
        data.resetBytes(in: 0..<data.count)
    }
}
