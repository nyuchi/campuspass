import Foundation
import Security

/// Loads / stores the Pass Type ID signing identity (a .p12 with private key)
/// plus the Apple WWDR intermediates, and derives teamIdentifier /
/// passTypeIdentifier from the certificate automatically.
@MainActor
final class CertificateStore: ObservableObject {

    struct Config: Codable, Equatable {
        var teamIdentifier: String = ""
        var passTypeIdentifier: String = ""
    }

    @Published private(set) var config = Config()
    @Published private(set) var identityImported = false
    @Published private(set) var identityDescription = ""   // issuer CN for display
    @Published private(set) var lastError: String?

    private var p12URL: URL { AppFolders.support.appendingPathComponent("identity.p12") }
    private var configURL: URL { AppFolders.support.appendingPathComponent("config.json") }
    private var extraWWDRURL: URL { AppFolders.support.appendingPathComponent("WWDR.cer") }

    init() {
        loadConfig()
        identityImported = FileManager.default.fileExists(atPath: p12URL.path)
        if identityImported, let (_, info) = loadIdentity() {
            identityDescription = info.commonName ?? "Pass Type ID certificate"
        }
    }

    var isReady: Bool {
        identityImported && !config.teamIdentifier.isEmpty && !config.passTypeIdentifier.isEmpty
    }

    // MARK: Import

    func importPKCS12(data: Data, password: String) {
        do {
            guard let (identity, info) = try importAndValidate(data: data, password: password) else {
                lastError = "That .p12 did not contain a certificate with a private key. Export it from Keychain Access with the private key included."
                return
            }
            // Sanity-check it looks like a pass certificate before storing.
            guard info.passTypeIdentifier != nil || info.commonName != nil else {
                lastError = "The certificate in this .p12 doesn't look like a Pass Type ID certificate. Expected CN \"Pass Type ID: pass.com.you.id\"."
                return
            }
            try data.write(to: p12URL, options: [.atomic, .completeFileProtection])
            KeychainStore.setPassword(password)
            if let team = info.teamIdentifier, config.teamIdentifier.isEmpty { config.teamIdentifier = team }
            if let passType = info.passTypeIdentifier, config.passTypeIdentifier.isEmpty { config.passTypeIdentifier = passType }
            saveConfig()
            identityImported = true
            identityDescription = info.commonName ?? "Pass Type ID certificate"
            lastError = nil
            _ = identity // validated above
        } catch {
            lastError = error.localizedDescription
        }
    }

    private func importAndValidate(data: Data, password: String) throws -> (SecIdentity, CertificateInfo)? {
        var items: CFArray?
        let status = SecPKCS12Import(data as CFData,
                                     [kSecImportExportPassphrase: password] as CFDictionary,
                                     &items)
        guard status == errSecSuccess,
              let array = items as? [[String: Any]],
              let identityAny = array.first?[kSecImportItemIdentity as String] else {
            return nil
        }
        let identity = identityAny as! SecIdentity
        var certRef: SecCertificate?
        SecIdentityCopyCertificate(identity, &certRef)
        guard let certRef,
              let info = CertificateParsing.parse(Array(SecCertificateCopyData(certRef) as Data)) else {
            return nil
        }
        return (identity, info)
    }

    // MARK: Load at pass-build time

    func loadIdentity() -> (SecIdentity, CertificateInfo)? {
        guard let data = try? Data(contentsOf: p12URL),
              let password = KeychainStore.password() else { return nil }
        guard let (identity, info) = try? importAndValidate(data: data, password: password) else { return nil }
        return (identity, info)
    }

    // MARK: WWDR chain

    /// Bundled G4/G5/G6 plus any user-imported WWDR.cer.
    func wwdrCerts() -> [SecCertificate] {
        var certs: [SecCertificate] = []
        for name in ["AppleWWDRCAG4", "AppleWWDRCAG5", "AppleWWDRCAG6"] {
            if let url = Bundle.main.url(forResource: name, withExtension: "cer"),
               let data = try? Data(contentsOf: url),
               let cert = SecCertificateCreateWithData(nil, data as CFData) {
                certs.append(cert)
            }
        }
        if let data = try? Data(contentsOf: extraWWDRURL),
           let cert = SecCertificateCreateWithData(nil, data as CFData) {
            certs.append(cert)
        }
        return certs
    }

    func importExtraWWDR(data: Data) {
        guard SecCertificateCreateWithData(nil, data as CFData) != nil else {
            lastError = "Not a valid certificate file."
            return
        }
        try? data.write(to: extraWWDRURL, options: [.atomic, .completeFileProtection])
        lastError = nil
    }

    // MARK: Editable config

    func update(teamIdentifier: String, passTypeIdentifier: String) {
        config.teamIdentifier = teamIdentifier.trimmingCharacters(in: .whitespaces)
        config.passTypeIdentifier = passTypeIdentifier.trimmingCharacters(in: .whitespaces)
        saveConfig()
    }

    func removeIdentity() {
        try? FileManager.default.removeItem(at: p12URL)
        KeychainStore.removePassword()
        identityImported = false
        identityDescription = ""
    }

    // MARK: Persistence

    private func loadConfig() {
        guard let data = try? Data(contentsOf: configURL),
              let c = try? JSONDecoder().decode(Config.self, from: data) else { return }
        config = c
    }

    private func saveConfig() {
        if let data = try? JSONEncoder().encode(config) {
            try? data.write(to: configURL, options: [.atomic, .completeFileProtection])
        }
    }
}
