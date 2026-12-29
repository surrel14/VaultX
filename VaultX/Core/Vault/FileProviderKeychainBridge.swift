import Foundation
import Security

/// Ponte temporaneo tra l'app VaultX e l'estensione File Provider.
/// La master key non viene mai scritta nell'App Group: viene custodita nel
/// Keychain condiviso per un intervallo breve e rimossa al blocco del vault.
enum FileProviderKeychainBridge {
    // Il provisioning attuale autorizza il prefisso 7QU9TDY3J5.*.
    // Questo gruppo dedicato deve essere presente nella firma finale di entrambi i target.
    static let accessGroup = "7QU9TDY3J5.com.surrel14.VaultX.FileProviderBridge"

    private static let service = "com.surrel14.VaultX.FileProviderBridge"
    private static let account = "active-vault-session"
    private static let lifetime: TimeInterval = 10 * 60

    struct Session {
        let vaultURL: URL
        var masterKey: Data
        let expiresAt: Date
    }

    private struct Payload: Codable {
        let vaultPath: String
        var masterKey: Data
        let createdAt: Date
        let expiresAt: Date
    }

    /// Pubblica una capability temporanea per l'estensione.
    /// Il chiamante deve azzerare la propria copia di `masterKey` appena possibile.
    static func publish(masterKey: Data, vaultURL: URL) throws {
        guard masterKey.count == 32 else {
            throw BridgeError.invalidKey
        }

        var payload = Payload(
            vaultPath: vaultURL.standardizedFileURL.path,
            masterKey: masterKey,
            createdAt: Date(),
            expiresAt: Date().addingTimeInterval(lifetime)
        )
        var encoded = try PropertyListEncoder().encode(payload)
        defer {
            wipe(&payload.masterKey)
            wipe(&encoded)
        }

        clear()

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessGroup as String: accessGroup,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            kSecValueData as String: encoded
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw KeychainBridgeError(status: status)
        }
    }

    /// Legge la capability solo se ancora valida e se il vault è nel container condiviso.
    static func load() -> Session? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessGroup as String: accessGroup,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess,
              var data = result as? Data,
              var payload = try? PropertyListDecoder().decode(Payload.self, from: data) else {
            return nil
        }
        defer {
            wipe(&data)
            wipe(&payload.masterKey)
        }

        guard payload.expiresAt > Date(), payload.masterKey.count == 32,
              let container = FileManager.default.containerURL(
                forSecurityApplicationGroupIdentifier: "group.e4fc2ad5bb906cd4.1"
              ) else {
            clear()
            return nil
        }

        let vaultRoot = container.appendingPathComponent("Vaults", isDirectory: true)
            .resolvingSymlinksInPath().standardizedFileURL
        let candidate = URL(fileURLWithPath: payload.vaultPath, isDirectory: true)
            .resolvingSymlinksInPath().standardizedFileURL
        let rootPath = vaultRoot.path.hasSuffix("/") ? vaultRoot.path : vaultRoot.path + "/"
        guard candidate.path.hasPrefix(rootPath),
              FileManager.default.fileExists(atPath: candidate.path) else {
            clear()
            return nil
        }

        let sessionKey = payload.masterKey
        return Session(vaultURL: candidate, masterKey: sessionKey, expiresAt: payload.expiresAt)
    }

    private static func wipe(_ data: inout Data) {
        guard !data.isEmpty else { return }
        data.resetBytes(in: 0..<data.count)
    }

    static func clear() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessGroup as String: accessGroup
        ]
        SecItemDelete(query as CFDictionary)
    }

    enum BridgeError: LocalizedError {
        case invalidKey
        var errorDescription: String? { "La chiave temporanea per File Provider non è valida." }
    }
}

private struct KeychainBridgeError: LocalizedError {
    let status: OSStatus
    var errorDescription: String? {
        "Impossibile condividere temporaneamente la sessione con File Provider (Keychain: \(status))."
    }
}
