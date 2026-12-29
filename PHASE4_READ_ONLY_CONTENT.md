# VaultX v0.3.0 — Phase 4: read-only content delivery

## Included
- File Provider items advertise read-only access for files and content enumeration for folders.
- The extension writes proper document placeholders and decrypts encrypted file content on demand.
- Decryption reuses the existing chunked AES-GCM file format implementation.
- The master key is passed through a short-lived, dedicated Keychain access group; it is never written to an App Group file.
- The Keychain item expires after 10 minutes and is deleted when the app locks the vault.
- Lock also clears the File Provider's managed decrypted cache directory.
- App and extension version are 0.3.0 (build 3).

## Signing prerequisite
Both targets declare `7QU9TDY3J5.com.surrel14.VaultX.FileProviderBridge`. The uploaded provisioning profile allows the `7QU9TDY3J5.*` Keychain wildcard. After FlareStore signing, inspect both executable entitlement blobs and confirm this exact group is present before testing content delivery. If it is absent, the Keychain bridge fails closed and File Provider content will remain unavailable.

## Security caveat
Opening a document in Files.app or another app materializes plaintext for that consumer. VaultX removes its managed provider cache when the vault is locked, but it cannot revoke copies another app has exported or retained. This phase is read-only and does not support writes, rename, move, or delete from Files.app.

## First device test
1. Build the unsigned IPA with GitHub Actions.
2. Re-sign it in FlareStore using the same P12 and provisioning profile; keep “Remove non-signable entitlements” disabled.
3. Before installing, verify that both the app and appex signed entitlements contain the exact dedicated Keychain group above.
4. Install, open VaultX, unlock a test vault, then open Files > Browse. Enable the VaultX location from the Browse sidebar if it is hidden.
5. Open a small test document. Confirm the contents are correct, then lock VaultX and verify the VaultX location no longer lists its items.

## Validation status
The archive is statically checked. A full Xcode/iOS build and on-device File Provider test have not been run in this environment.
