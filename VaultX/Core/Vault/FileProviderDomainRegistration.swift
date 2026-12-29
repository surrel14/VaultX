import Foundation
import FileProvider

/// Registra in File l'unico dominio VaultX, che rappresenta il vault attualmente aperto.
enum FileProviderDomainRegistration {
    static let domainIdentifier = NSFileProviderDomainIdentifier("com.surrel14.VaultX.active-vault")
    static let domain = NSFileProviderDomain(
        identifier: domainIdentifier,
        displayName: "VaultX"
    )

    static func registerIfNeeded(completion: ((Error?) -> Void)? = nil) {
        NSFileProviderManager.getDomainsWithCompletionHandler { domains, error in
            guard error == nil else {
                completion?(error)
                return
            }

            guard !domains.contains(where: { $0.identifier == domainIdentifier }) else {
                completion?(nil)
                return
            }

            NSFileProviderManager.add(domain) { addError in
                completion?(addError)
            }
        }
    }

    static func signalChanges() {
        registerIfNeeded { error in
            guard error == nil,
                  let manager = NSFileProviderManager(for: domain) else { return }
            manager.signalEnumerator(for: .rootContainer) { _ in }
        }
    }
}
