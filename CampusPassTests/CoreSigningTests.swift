import XCTest
import Security
@testable import CampusPass

/// Tests the pass signing core end to end: DER encoding, ZIP structure,
/// manifest hashing, certificate parsing, pass.json, and a full CMS
/// sign → parse → SecKeyVerifySignature round trip with the bundled
/// throwaway test identity (password "test" — not an Apple key).
final class CoreSigningTests: XCTestCase {

    private func fixture(_ name: String) -> Data {
        let bundle = Bundle(for: CoreSigningTests.self)
        guard let url = bundle.url(forResource: name, withExtension: nil),
              let data = try? Data(contentsOf: url) else {
            XCTFail("missing fixture \(name)")
            return Data()
        }
        return data
    }

    // MARK: ZipWriter

    func testCRC32KnownVector() {
        // The canonical CRC-32 check value.
        XCTAssertEqual(ZipWriter.crc32(Data("123456789".utf8)), 0xCBF43926)
    }

    func testZipStructure() {
        let zip = ZipWriter.archive([
            ZipWriter.Entry("pass.json", Data("{\"ok\":true}".utf8)),
            ZipWriter.Entry("icon.png", Data([0x89, 0x50, 0x4E, 0x47])),
        ])
        XCTAssertTrue(zip.prefix(4).elementsEqual([0x50, 0x4B, 0x03, 0x04]), "local header magic")
        // End of central directory is the last 22 bytes; entry count at offset 10.
        let eocd = zip.suffix(22)
        XCTAssertTrue(eocd.prefix(4).elementsEqual([0x50, 0x4B, 0x05, 0x06]), "EOCD magic")
        let count = eocd.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: 10, as: UInt16.self) }
        XCTAssertEqual(count, 2, "two central directory entries")
        XCTAssertTrue(zip.range(of: Data("pass.json".utf8)) != nil)
        XCTAssertTrue(zip.range(of: Data("icon.png".utf8)) != nil)
    }

    // MARK: DER

    func testDEROIDEncoding() {
        XCTAssertEqual(DER.oid([1, 2, 840, 113549, 1, 7, 2]),
                       [0x06, 0x09, 0x2A, 0x86, 0x48, 0x86, 0xF7, 0x0D, 0x01, 0x07, 0x02])
        XCTAssertEqual(DER.oid([2, 16, 840, 1, 101, 3, 4, 2, 1]),
                       [0x06, 0x09, 0x60, 0x86, 0x48, 0x01, 0x65, 0x03, 0x04, 0x02, 0x01])
    }

    func testDERIntegerEncoding() {
        XCTAssertEqual(DER.integer(0), [0x02, 0x01, 0x00])
        XCTAssertEqual(DER.integer(127), [0x02, 0x01, 0x7F])
        XCTAssertEqual(DER.integer(128), [0x02, 0x02, 0x00, 0x80]) // positive stays positive
        XCTAssertEqual(DER.integer(256), [0x02, 0x02, 0x01, 0x00])
    }

    // MARK: Manifest

    func testManifestEncodings() throws {
        let files = ["pass.json": Data("hello".utf8)]
        // SHA1("hello") = aaf4c61d…9434d (hex) / qvTGHdzF…Q00= (base64).
        let classic = try JSONSerialization.jsonObject(
            with: CMSSigner.manifest(for: files, encoding: .base64SHA1)) as? [String: String]
        XCTAssertEqual(classic?["pass.json"], "qvTGHdzF6KLavt4PO0gs2a6pQ00=")

        let hexForm = try JSONSerialization.jsonObject(
            with: CMSSigner.manifest(for: files, encoding: .hexSHA1)) as? [String: String]
        XCTAssertEqual(hexForm?["pass.json"], "aaf4c61ddcc5e8a2dabede0f3b482cd9aea9434d")
    }

    // MARK: pass.json

    func testPassJSONContents() throws {
        var spec = PassSpec(
            teamIdentifier: "TEAM123456",
            passTypeIdentifier: "pass.com.test.campusid",
            organizationName: "Test U",
            description: "Test pass",
            serialNumber: "S-1",
            logoText: "Test U"
        )
        spec.headerFields = [.init("id", "ID", "42")]
        spec.barcode = .init(message: "MSG", format: "PKBarcodeFormatQR", altText: "42")
        let json = try JSONSerialization.jsonObject(with: PassJSONBuilder.passJSON(spec: spec)) as? [String: Any]
        XCTAssertEqual(json?["formatVersion"] as? Int, 1)
        XCTAssertEqual(json?["teamIdentifier"] as? String, "TEAM123456")
        XCTAssertEqual(json?["serialNumber"] as? String, "S-1")
        let barcode = json?["barcode"] as? [String: String]
        XCTAssertEqual(barcode?["format"], "PKBarcodeFormatQR")
        XCTAssertEqual(barcode?["message"], "MSG")
        let barcodes = json?["barcodes"] as? [[String: String]]
        XCTAssertEqual(barcodes?.count, 1)
        XCTAssertEqual(barcodes?.first?["message"], "MSG")
        XCTAssertEqual(barcodes?.first?["altText"], "42")
        let generic = json?["generic"] as? [String: Any]
        XCTAssertNotNil(generic?["primaryFields"])
        XCTAssertNil(json?["storeCard"], "one pass style only")
    }

    func testPassJSONStoreCardStyleStillAvailable() throws {
        var spec = PassSpec(teamIdentifier: "T", passTypeIdentifier: "p", organizationName: "O",
                            description: "d", serialNumber: "s", logoText: "O")
        spec.style = .storeCard
        let json = try JSONSerialization.jsonObject(with: PassJSONBuilder.passJSON(spec: spec)) as? [String: Any]
        XCTAssertNotNil(json?["storeCard"])
        XCTAssertNil(json?["generic"])
        XCTAssertNil(json?["barcodes"], "no barcode set, no barcode keys")
    }

    // MARK: Certificate parsing

    func testCertificateParsesAppleStyleFields() throws {
        let der = Array(fixture("cert.der"))
        let info = try XCTUnwrap(CertificateParsing.parse(der))
        XCTAssertEqual(info.passTypeIdentifier, "pass.com.test.campusid")
        XCTAssertEqual(info.teamIdentifier, nil) // TESTTEAM123 is 11 chars — not a valid 10-char team
        XCTAssertFalse(info.serialNumberContent.isEmpty)
        XCTAssertEqual(info.issuerTLV.first, 0x30)
    }

    // MARK: CMS round trip

    func testCMSSignatureVerifiesAgainstCertificateKey() throws {
        // SecKey operations are not main-thread friendly.
        DispatchQueue.global(qos: .userInitiated).sync {
            try! runCMSSignatureRoundTrip()
        }
    }

    private func runCMSSignatureRoundTrip() throws {
        // Load the test identity.
        var items: CFArray?
        let status = SecPKCS12Import(fixture("test-identity.p12") as CFData,
                                     [kSecImportExportPassphrase: "test"] as CFDictionary,
                                     &items)
        XCTAssertEqual(status, errSecSuccess)
        let array = try XCTUnwrap(items as? [[String: Any]])
        let identityAny = try XCTUnwrap(array.first?[kSecImportItemIdentity as String])
        let identity = identityAny as! SecIdentity

        var certRef: SecCertificate?
        SecIdentityCopyCertificate(identity, &certRef)
        let cert = try XCTUnwrap(certRef)
        let key = try XCTUnwrap(SecCertificateCopyKey(cert))

        // Build and sign a manifest.
        let files = ["pass.json": Data(#"{"formatVersion":1}"#.utf8)]
        let manifest = CMSSigner.manifest(for: files)
        let signature = try CMSSigner.sign(manifest: manifest, identity: identity, chain: [])

        // Parse the CMS structure back out.
        let root = try XCTUnwrap(DERParser.first(Array(signature)))
        XCTAssertEqual(root.tag, 0x30)
        let content = root.children
        XCTAssertEqual(content.first?.tag, 0x06) // signedData OID
        let wrapped = try XCTUnwrap(content.dropFirst().first) // [0] EXPLICIT
        XCTAssertEqual(wrapped.tag, 0xA0)
        let signedData = try XCTUnwrap(wrapped.children.first)
        let sdParts = signedData.children
        XCTAssertEqual(sdParts.count, 5) // version, digestAlgs, contentInfo, certs, signerInfos

        let signerInfo = try XCTUnwrap(sdParts.last?.children.first)
        let siParts = signerInfo.children
        XCTAssertEqual(siParts.count, 6)
        // signedAttrs is [0] IMPLICIT; signature is the final OCTET STRING.
        let attrs = try XCTUnwrap(siParts.first { $0.tag == 0xA0 })
        let signatureBits = try XCTUnwrap(siParts.last)
        XCTAssertEqual(signatureBits.tag, 0x04)

        // Re-encode the attrs with the universal SET tag — the exact bytes
        // that were signed, per RFC 5652 §5.4.
        let signingInput = DER.tlv(tag: 0x31, attrs.content)

        // Verify with the certificate's public key, mirroring what Wallet does.
        var err: Unmanaged<CFError>?
        let ok = SecKeyVerifySignature(key,
                                       .rsaSignatureMessagePKCS1v15SHA256,
                                       Data(signingInput) as CFData,
                                       Data(signatureBits.content) as CFData,
                                       &err)
        XCTAssertTrue(ok, "signature must verify against the signer's public key: \(err.map { "\($0.takeUnretainedValue())" } ?? "")")

        // And the messageDigest attribute must equal SHA256(manifest), and a
        // signingTime must be present (PassKit rejects passes without it):
        // attribute = SEQ(OID, SET(value)).
        func attrValue(oidFirstByte: UInt8, second: UInt8, rest: [UInt8]) -> DERParser.Node? {
            attrs.children.first { node in
                guard let seq = node.children.first, seq.tag == 0x06,
                      seq.content.count >= 2 + rest.count,
                      seq.content.prefix(2) == [oidFirstByte, second],
                      Array(seq.content.dropFirst(2).prefix(rest.count)) == rest else { return false }
                return true
            }?.children.last
        }
        // 1.2.840.113549.1.9.4 → 2A 86 48 86 F7 0D 01 09 04
        let digestSet = try XCTUnwrap(
            attrValue(oidFirstByte: 0x2A, second: 0x86, rest: [0x48, 0x86, 0xF7, 0x0D, 0x01, 0x09, 0x04]),
            "messageDigest attribute must be present in signedAttrs")
        let digestValue = try XCTUnwrap(digestSet.children.first)
        XCTAssertEqual(digestValue.tag, 0x04)
        XCTAssertEqual(digestValue.content, Array(Digest.sha256(manifest)))

        // 1.2.840.113549.1.9.5 → 2A 86 48 86 F7 0D 01 09 05
        let timeSet = try XCTUnwrap(
            attrValue(oidFirstByte: 0x2A, second: 0x86, rest: [0x48, 0x86, 0xF7, 0x0D, 0x01, 0x09, 0x05]),
            "signingTime attribute must be present in signedAttrs")
        let timeValue = try XCTUnwrap(timeSet.children.first)
        XCTAssertTrue(timeValue.tag == 0x17 || timeValue.tag == 0x18,
                      "signingTime must be UTCTime or GeneralizedTime, got tag \(timeValue.tag)")
    }
}

import CryptoKit
private enum Digest {
    static func sha256(_ data: Data) -> [UInt8] {
        Array(CryptoKit.SHA256.hash(data: data))
    }
}
