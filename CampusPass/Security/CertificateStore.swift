import Foundation
import Security

/// Loads / stores the Pass Type ID signing identity (a .p12 with private key)
/// plus the Apple WWDR intermediates, and derives teamIdentifier /
/// passTypeIdentifier from the certificate automatically.
///
/// Two identities, in order of precedence:
/// 1. one the user imported (their own Apple Developer certificate);
/// 2. Nyuchi's, bundled with release builds, so anyone can add a pass with
///    no setup. `release-testflight.sh` copies `NyuchiPassIdentity.p12` and
///    its `.password` into Resources from outside the repository; they are
///    git-ignored and never committed. A build without them falls back to (1).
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
    /// True when passes will be signed with Nyuchi's bundled identity.
    @Published private(set) var usingNyuchiIdentity = false
    private var bundledInfo: CertificateInfo?

    private var p12URL: URL { AppFolders.support.appendingPathComponent("identity.p12") }
    private var configURL: URL { AppFolders.support.appendingPathComponent("config.json") }
    private var extraWWDRURL: URL { AppFolders.support.appendingPathComponent("WWDR.cer") }

    init() {
        loadConfig()
        identityImported = FileManager.default.fileExists(atPath: p12URL.path)
        if identityImported, let (_, info) = loadIdentity() {
            identityDescription = info.commonName ?? "Pass Type ID certificate"
        }
        refreshBundledIdentity()
    }

    /// The identifiers passes are built with: the user's own when they
    /// imported a certificate, otherwise those of Nyuchi's bundled one.
    var effectiveConfig: Config {
        if identityImported { return config }
        guard let info = bundledInfo else { return config }
        return Config(teamIdentifier: info.teamIdentifier ?? "",
                      passTypeIdentifier: info.passTypeIdentifier ?? "")
    }

    var isReady: Bool {
        let c = effectiveConfig
        return (identityImported || usingNyuchiIdentity)
            && !c.teamIdentifier.isEmpty && !c.passTypeIdentifier.isEmpty
    }

    // MARK: Nyuchi's bundled identity

    private static let bundledName = "NyuchiPassIdentity"

    private func loadBundledIdentity() -> (SecIdentity, CertificateInfo)? {
        guard let p12 = Bundle.main.url(forResource: Self.bundledName, withExtension: "p12"),
              let pwURL = Bundle.main.url(forResource: Self.bundledName, withExtension: "password"),
              let data = try? Data(contentsOf: p12),
              let password = try? String(contentsOf: pwURL, encoding: .utf8) else { return nil }
        let trimmed = password.trimmingCharacters(in: .whitespacesAndNewlines)
        return try? importAndValidate(data: data, password: trimmed)
    }

    private func refreshBundledIdentity() {
        if identityImported {
            bundledInfo = nil
            usingNyuchiIdentity = false
            return
        }
        bundledInfo = loadBundledIdentity()?.1
        usingNyuchiIdentity = bundledInfo?.teamIdentifier != nil
            && bundledInfo?.passTypeIdentifier != nil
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
            refreshBundledIdentity()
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
        if !identityImported { return loadBundledIdentity() }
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
        refreshBundledIdentity()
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
