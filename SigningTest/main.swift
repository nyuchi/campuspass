import Foundation
import CoreGraphics
import ImageIO
import Security
import UniformTypeIdentifiers

// macOS test harness for the pass signing core (DER / CMS / Zip / PassJSON).
// Usage: sign_test <identity.p12> <password> <out.pkpass>

func makePNG(width: Int, height: Int, fill: (CGFloat, CGFloat, CGFloat), draw: (CGContext, Int, Int) -> Void) -> Data? {
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                              bytesPerRow: 0, space: cs,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
    ctx.setFillColor(CGColor(red: fill.0, green: fill.1, blue: fill.2, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
    draw(ctx, width, height)
    guard let img = ctx.makeImage() else { return nil }
    let out = NSMutableData()
    guard let dest = CGImageDestinationCreateWithData(out, UTType.png.identifier as CFString, 1, nil) else { return nil }
    CGImageDestinationAddImage(dest, img, nil)
    guard CGImageDestinationFinalize(dest) else { return nil }
    return out as Data
}

let args = CommandLine.arguments
guard args.count >= 4 else {
    print("usage: sign_test <identity.p12> <password> <out.pkpass>")
    exit(1)
}
let p12URL = URL(fileURLWithPath: args[1])
let password = args[2]
let outURL = URL(fileURLWithPath: args[3])

guard let p12Data = try? Data(contentsOf: p12URL) else {
    print("ERROR: cannot read \(p12URL.path)")
    exit(2)
}

var items: CFArray?
let status = SecPKCS12Import(p12Data as CFData,
                             [kSecImportExportPassphrase: password] as CFDictionary,
                             &items)
guard status == errSecSuccess,
      let array = items as? [[String: Any]],
      let identityAny = array.first?[kSecImportItemIdentity as String] else {
    print("ERROR: p12 import failed (OSStatus \(status))")
    exit(3)
}
let identity = identityAny as! SecIdentity

var certRef: SecCertificate?
SecIdentityCopyCertificate(identity, &certRef)
guard let certRef else { print("ERROR: no certificate in identity"); exit(4) }
let certDER = Array(SecCertificateCopyData(certRef) as Data)
guard let info = CertificateParsing.parse(certDER) else {
    print("ERROR: cert parse failed"); exit(5)
}
print("Signer CN: \(info.commonName ?? "?")  OU(team): \(info.organizationalUnit ?? "?")")
print("Derived passTypeID: \(info.passTypeIdentifier ?? "?")  teamID: \(info.teamIdentifier ?? "?")")
let teamID = info.teamIdentifier ?? "TESTTEAM12"
let passTypeID = info.passTypeIdentifier ?? "pass.com.test.campusid"

// --- build pass files ---
let spec = PassSpec(
    teamIdentifier: teamID,
    passTypeIdentifier: passTypeID,
    organizationName: "Springfield University",
    description: "Student ID — Springfield University",
    serialNumber: "TEST-88123456",
    logoText: "Springfield University",
    headerFields: [.init("studentid", "STUDENT ID", "88123456")],
    primaryFields: [.init("name", "NAME", "BRYAN FAWCETT")],
    secondaryFields: [.init("school", "SCHOOL", "Springfield University")],
    auxiliaryFields: [
        .init("valid", "VALID", "Through 05/2027"),
        .init("status", "STATUS", "Active"),
    ],
    backFields: [.init("note", "NOTE", "Created by the Campus Pass signing test harness.")],
    barcode: .init(message: "SPU88123456|FAWCETT|BRYAN|2027", format: "PKBarcodeFormatPDF417", altText: "88123456")
)

var files: [String: Data] = [:]
files["pass.json"] = PassJSONBuilder.passJSON(spec: spec)
files["icon.png"] = makePNG(width: 58, height: 58, fill: (0.10, 0.30, 0.75)) { ctx, w, h in
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    ctx.fill(CGRect(x: 14, y: 14, width: 30, height: 30))
} ?? Data()
files["logo.png"] = makePNG(width: 320, height: 96, fill: (1, 1, 1)) { ctx, w, h in
    ctx.setFillColor(CGColor(red: 0.1, green: 0.1, blue: 0.12, alpha: 1))
    ctx.fill(CGRect(x: 10, y: 38, width: 300, height: 20))
} ?? Data()

// --- sign ---
let pkpass: Data
do {
    pkpass = try PassSigner.build(files: files, identity: identity, chain: [])
} catch {
    print("ERROR: signing failed: \(error)")
    exit(6)
}

try pkpass.write(to: outURL)
print("WROTE \(outURL.path) (\(pkpass.count) bytes)")
print("serial content bytes: \(info.serialNumberContent.map { String(format: "%02x", $0) }.joined())")
