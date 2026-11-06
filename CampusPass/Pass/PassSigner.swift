import Foundation
import Security

/// Orchestrates: pass files -> manifest.json -> CMS signature -> zipped .pkpass
enum PassSigner {

    enum BuildError: Error, CustomStringConvertible {
        case signing(CMSSigner.SignError)

        var description: String {
            switch self {
            case .signing(let e): return e.description
            }
        }
    }

    static func build(files: [String: Data], identity: SecIdentity, chain: [SecCertificate],
                      encoding: CMSSigner.ManifestEncoding = .base64SHA1) throws -> Data {
        let manifest = CMSSigner.manifest(for: files, encoding: encoding)
        var allFiles = files
        allFiles["manifest.json"] = manifest
        do {
            allFiles["signature"] = try CMSSigner.sign(manifest: manifest, identity: identity, chain: chain)
        } catch let e as CMSSigner.SignError {
            throw BuildError.signing(e)
        }
        return ZipWriter.archive(allFiles.map { ZipWriter.Entry($0.key, $0.value) })
    }
}
