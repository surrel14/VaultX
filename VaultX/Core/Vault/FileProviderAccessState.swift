import Foundation

/// Minimal, non-secret App Group state used to gate the File Provider extension.
/// This intentionally does not persist vault paths, keys, passwords, or file names.
enum FileProviderAccessState {
    private static let appGroup = "group.com.surrel14.VaultX"
    private static let key = "vaultx.fileprovider.vaultUnlocked"

    static var isVaultUnlocked: Bool {
        UserDefaults(suiteName: appGroup)?.bool(forKey: key) ?? false
    }

    static func setVaultUnlocked(_ unlocked: Bool) {
        guard let defaults = UserDefaults(suiteName: appGroup) else { return }
        defaults.set(unlocked, forKey: key)
    }
}
