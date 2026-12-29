# VaultX App Group compatibility patch

This patch changes the App Group identifier from `group.com.surrel14.VaultX` to
`group.e4fc2ad5bb906cd4.1`, which is one of the five App Group identifiers
listed in the provisioning profile embedded in the signed IPA supplied for
analysis.

## Important security limitation

The selected identifier is a generic group exposed by the current signing
profile. The profile does not establish that this group is exclusive to
VaultX. Other apps signed with a profile carrying the same entitlement may be
able to access data stored in this shared container. Therefore, this patch is
for compatibility testing only. Do not treat this App Group as a private,
VaultX-exclusive security boundary and do not store additional secrets there.

The existing vault storage already uses the App Group container. Before using
this patch with valuable vault data, make a separate backup of your vaults.

## What changed

- App target entitlements.
- File Provider extension entitlements.
- `VaultStore` App Group identifier.
- `FileProviderAccessState` App Group identifier.
- `FileProviderStore` App Group identifier.

No Keychain access-group value or Bundle Identifier was changed.

## Validation

The supplied signed IPA's main app and File Provider extension both carried
`com.apple.security.application-groups` containing the five `group.e4fc...`
identifiers, including `.1`. Both executables also carried the same rewritten
`application-identifier` from the signing profile. This patch does not fix or
change that signer behavior. Verify the rebuilt IPA and test app + extension
on-device before relying on File Provider integration.
