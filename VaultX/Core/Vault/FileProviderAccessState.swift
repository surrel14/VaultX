import Foundation

/// Non-secret shared state used to gate the File Provider extension.
/// The extension never receives a vault path, password, or master key here.
enum FileProviderAccessState {
    private static let appGroup = "group.com.surrel14.VaultX"
    private static let key = "vaultx.fileprovider.vaultUnlocked"

    static var isVaultUnlocked: Bool {
        UserDefaults(suiteName: appGroup)?.bool(forKey: key) ?? false
    }

    static func setVaultUnlocked(_ unlocked: Bool) {
        guard let defaults = UserDefaults(suiteName: appGroup) else { return }
        defaults.set(unlocked, forKey: key)
        // Make the state visible promptly to the separate File Provider process.
        defaults.synchronize()
    }
}
