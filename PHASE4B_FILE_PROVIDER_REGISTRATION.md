# VaultX v0.3.0 — Phase 4B: File Provider registration

This patch fixes a missing required File Provider extension Info.plist attribute.

Added under `NSExtension.NSExtensionAttributes`:
- `NSExtensionFileProviderDocumentGroup = group.e4fc2ad5bb906cd4.1`
- `NSExtensionFileProviderSupportsEnumeration = true`

The document group matches the App Group selected in the app and extension entitlements.

The app already calls `NSFileProviderManager.add(domain:completionHandler:)`; this patch supplies the required document-group declaration so iOS can recognize the non-UI File Provider extension.

After building and signing:
1. Install the IPA.
2. Launch VaultX once.
3. Open Files > Browse and check Locations / Edit.
4. If VaultX appears, enable it.
5. Unlock a vault and test listing only. Do not edit or move files yet.

This patch does not change vault encryption or the Keychain bridge.
