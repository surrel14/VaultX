# VaultX Roadmap

## v0.2 — Local encrypted vault MVP

- [x] Random per-vault master key
- [x] PBKDF2-HMAC-SHA256 password wrapping
- [x] AES-GCM authenticated encryption
- [x] Encrypted manifest
- [x] File import
- [x] Face ID Keychain unlock foundation
- [x] GitHub Actions build/test

## v0.2.5 — Local vault usability

- [x] Folders (create, browse, rename, move, delete)
- [x] Delete with confirmation and best-effort secure overwrite
- [x] Rename files
- [x] Quick Look preview, in-RAM thumbnails (images, PDF)
- [x] Export through the share sheet
- [x] Sorting and search
- [x] Auto-lock (background / inactivity) and privacy cover
- [x] Face ID / Touch ID unlock through the Keychain
- [x] Master key wiped from memory on lock
- [x] Change password, recovery key, 600k-iteration PBKDF2 for new wraps
- [x] Multi-select, import from Photos / camera / "Open in"
- [x] Format v3: encrypted names, chunked streaming, per-file keys + AAD, migration from v2
- [x] Vault export / import (`.vaultxpkg`) and duplicate
- [x] Vault profiles (icon, colour, description, size, last access)
- [x] Secure sharing of single files (`.vaultxshare`, password + expiry)
- [x] Security log
- [ ] File versions and history, retention rules
- [ ] Protected trash
- [ ] Tags, favourites, advanced search
- [ ] Integrity check
- [ ] Progress for long operations, resumable imports
- [ ] Cloud sync iPhone <-> iPad (merge-friendly index, conflict handling) and WebDAV
- [ ] Vaults stored in iCloud Drive / other Files locations (depends on sync design)

## v0.3 — File Provider

- [ ] Expose the active vault in Files.app
- [ ] Enumerate directories and files
- [x] Read encrypted files through File Provider (read-only, on-demand decryption)
- [ ] Create/rename/delete files
- [ ] Create/rename/delete directories
- [ ] Coordinate concurrent file access
- [ ] Lock and invalidate provider access when the vault is locked

## v0.4 — Production-grade local filesystem

- [ ] Stream large files instead of loading them entirely in RAM
- [ ] Atomic writes and crash recovery
- [ ] Encrypted filenames
- [ ] Metadata database
- [ ] File versioning/recovery
- [ ] Secure cache lifecycle
- [ ] Memory-safety review

## v0.5 — Cryptomator interoperability

- [ ] Implement Cryptomator vault format specification
- [ ] Masterkey file compatibility
- [ ] Directory/name encryption compatibility
- [ ] Content encryption compatibility
- [ ] Cross-test against official Cryptomator implementations
- [ ] Read existing Cryptomator vaults
- [ ] Write vaults that Cryptomator can open

## v0.6 — Cloud backends

- [ ] WebDAV
- [ ] SMB
- [ ] iCloud Drive integration strategy
- [ ] Dropbox
- [ ] Google Drive
- [ ] OneDrive

## v1.0 — Release candidate

- [ ] Security audit
- [ ] Recovery/error UX
- [ ] Localization
- [ ] Accessibility review
- [ ] Performance testing on large vaults
- [ ] App Store/TestFlight signing pipeline
- [ ] Privacy documentation

## v0.3 Phase 3 — Real Vault Metadata (initial read-only listing)

- [x] Publish a temporary protected metadata snapshot from the unlocked VaultSession to the App Group.
- [x] Enumerate real vault folders and files in the File Provider extension from the snapshot.
- [x] Keep the provider metadata-only; file content delivery and mutations remain disabled.
- [x] Clear snapshot when the vault locks; reject snapshots older than 10 minutes.
- [ ] Verify on device in Files app and review metadata exposure/security behavior.
- [ ] Implement secure file-content bridge before enabling file reads.

## v0.3 Phase 4 — Read-only file content delivery

- [x] Add a short-lived Keychain bridge shared by the app and File Provider extension.
- [x] Keep the master key out of the App Group filesystem.
- [x] Decrypt file content on demand using the existing chunked AES-GCM format.
- [x] Keep provider mutations disabled.
- [ ] Verify the dedicated Keychain access group survives FlareStore signing.
- [ ] Verify opening representative files from Files.app on device.
- [ ] Verify lock clears the Keychain session and local provider cache.

