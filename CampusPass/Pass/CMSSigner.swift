import Foundation
import Security
import CryptoKit

/// Builds the CMS (PKCS#7) detached signature over manifest.json that every
/// signed .pkpass must contain, using a Pass Type ID identity from the keychain.
enum CMSSigner {

    enum SignError: Error, LocalizedError, CustomStringConvertible {
        case missingCertificate
        case missingPrivateKey
        case certificateParseFailed
        case keyTypeUnsupported(String)
        case signingFailed(String)

        var description: String {
            switch self {
            case .missingCertificate:
                return "Could not read the certificate from the imported identity."
            case .missingPrivateKey:
                return "The imported identity has no private key. Export the .p12 with the private key included."
            case .certificateParseFailed:
                return "Could not parse the signing certificate."
            case .keyTypeUnsupported(let t):
                return "Unsupported key type in identity: \(t). Apple issues RSA or EC pass certificates."
            case .signingFailed(let m):
                return "Signing failed: \(m)"
            }
        }

        var errorDescription: String? { description }
    }

    // MARK: Manifest

    /// Wallet manifests have historically been base64 SHA-1 per the original
    /// Passbook spec, but the iOS 26 PassKit build in the wild compares the
    /// listed value against a *hex* SHA-1 string and rejects both base64
    /// forms. Older runtimes still expect the classic base64 form, so the
    /// assembler asks the local PassKit which one it accepts (see
    /// PassAssembler.buildSignedPkpass).
    enum ManifestEncoding {
        case base64SHA1
        case hexSHA1

        func encode(_ digest: Insecure.SHA1.Digest) -> String {
            switch self {
            case .base64SHA1: return Data(digest).base64EncodedString()
            case .hexSHA1: return digest.map { String(format: "%02x", $0) }.joined()
            }
        }
    }

    static func manifest(for files: [String: Data], encoding: ManifestEncoding = .base64SHA1) -> Data {
        var dict: [String: String] = [:]
        for (name, data) in files where name != "manifest.json" && name != "signature" {
            dict[name] = encoding.encode(Insecure.SHA1.hash(data: data))
        }
        return try! JSONSerialization.data(withJSONObject: dict)
    }

    // MARK: CMS signature

    static func sign(manifest: Data, identity: SecIdentity, chain: [SecCertificate]) throws -> Data {
        var certOpt: SecCertificate?
        SecIdentityCopyCertificate(identity, &certOpt)
        guard let cert = certOpt else { throw SignError.missingCertificate }

        var keyOpt: SecKey?
        SecIdentityCopyPrivateKey(identity, &keyOpt)
        guard let key = keyOpt else { throw SignError.missingPrivateKey }

        let signerCertDER = Array(SecCertificateCopyData(cert) as Data)
        guard let certInfo = CertificateParsing.parse(signerCertDER) else {
            throw SignError.certificateParseFailed
        }

        let chainDER = [signerCertDER] + chain.map { Array(SecCertificateCopyData($0) as Data) }

        // signedAttrs: contentType + messageDigest + signingTime. PassKit
        // rejects signatures without a signing date ("Signature must contain
        // a signing date"), even though OpenSSL accepts the CMS either way.
        let contentTypeAttr = DER.seq(
            DER.oid([1, 2, 840, 113549, 1, 9, 3]),
            DER.set(DER.oid([1, 2, 840, 113549, 1, 7, 1]))
        )
        let digest = Array(SHA256.hash(data: manifest))
        let messageDigestAttr = DER.seq(
            DER.oid([1, 2, 840, 113549, 1, 9, 4]),
            DER.set(DER.octetString(digest))
        )
        let signingTimeAttr = DER.seq(
            DER.oid([1, 2, 840, 113549, 1, 9, 5]),
            DER.set(DER.time(Date()))
        )
        let attrsContent = contentTypeAttr + messageDigestAttr + signingTimeAttr

        // RFC 5652 §5.4: signature input uses the attributes encoded with the
        // universal SET OF tag (0x31) instead of the implicit [0] context tag.
        let signingInput = DER.tlv(tag: 0x31, attrsContent)

        let keyAttrs = SecKeyCopyAttributes(key) as? [String: Any]
        let keyType = keyAttrs?[kSecAttrKeyType as String] as? String ?? ""

        var signature: [UInt8]
        var sigAlgOID: [UInt8]
        if keyType == (kSecAttrKeyTypeRSA as String) {
            sigAlgOID = DER.oid([1, 2, 840, 113549, 1, 1, 11]) // sha256WithRSAEncryption
            var err: Unmanaged<CFError>?
            guard let sig = SecKeyCreateSignature(
                key,
                .rsaSignatureMessagePKCS1v15SHA256,
                Data(signingInput) as CFData,
                &err
            ) else {
                let cfErr = err?.takeUnretainedValue()
                let message = cfErr.map { "\($0)" } ?? "SecKeyCreateSignature returned nil"
                throw SignError.signingFailed(message)
            }
            signature = Array(sig as Data)
        } else if keyType == (kSecAttrKeyTypeECSECPrimeRandom as String) {
            sigAlgOID = DER.oid([1, 2, 840, 10045, 4, 3, 2]) // ecdsa-with-SHA256
            var err: Unmanaged<CFError>?
            guard let sig = SecKeyCreateSignature(
                key,
                .ecdsaSignatureMessageX962SHA256,
                Data(signingInput) as CFData,
                &err
            ) else {
                let cfErr = err?.takeUnretainedValue()
                let message = cfErr.map { "\($0)" } ?? "SecKeyCreateSignature returned nil"
                throw SignError.signingFailed(message)
            }
            signature = Array(sig as Data)
        } else {
            throw SignError.keyTypeUnsupported(keyType)
        }

        let digestAlg = DER.seq(DER.oid([2, 16, 840, 1, 101, 3, 4, 2, 1]), DER.nullValue)

        let signerInfo = DER.seq(
            DER.integer(1),
            DER.seq(certInfo.issuerTLV, DER.integerRaw(certInfo.serialNumberContent)),
            digestAlg,
            DER.tlv(tag: 0xA0, attrsContent), // signedAttrs, [0] IMPLICIT in SignerInfo
            DER.seq(sigAlgOID, DER.nullValue),
            DER.octetString(signature)
        )

        let signedData = DER.seq(
            DER.integer(1),
            DER.set(digestAlg),
            DER.seq(DER.oid([1, 2, 840, 113549, 1, 7, 1])), // detached id-data contentInfo
            DER.tlv(tag: 0xA0, chainDER.flatMap { $0 }),    // [0] certificates
            DER.set(signerInfo)
        )

        let contentInfo = DER.seq(
            DER.oid([1, 2, 840, 113549, 1, 7, 2]),          // signedData
            DER.tlv(tag: 0xA0, signedData)                  // [0] EXPLICIT
        )
        return Data(contentInfo)
    }
}
