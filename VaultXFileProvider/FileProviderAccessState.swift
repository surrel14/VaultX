import Foundation

/// Shared lock-state flag. Contains no vault identifier, path, or secret material.
enum FileProviderAccessState {
    private static let appGroup = "group.com.surrel14.VaultX"
    private static let key = "vaultx.fileprovider.vaultUnlocked"

    static var isVaultUnlocked: Bool {
        UserDefaults(suiteName: appGroup)?.bool(forKey: key) ?? false
    }
}
