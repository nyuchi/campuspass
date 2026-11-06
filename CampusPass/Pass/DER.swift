import Foundation

// Minimal DER encoding + X.509 certificate parsing, used to build the CMS
// detached signature Apple Wallet requires inside every .pkpass bundle.

enum DER {
    static func length(_ n: Int) -> [UInt8] {
        if n < 0x80 { return [UInt8(n)] }
        var bytes: [UInt8] = []
        var v = n
        while v > 0 { bytes.insert(UInt8(v & 0xFF), at: 0); v >>= 8 }
        return [0x80 | UInt8(bytes.count)] + bytes
    }

    static func tlv(tag: UInt8, _ content: [UInt8]) -> [UInt8] {
        [tag] + length(content.count) + content
    }

    static func integer(_ value: Int) -> [UInt8] {
        if value == 0 { return tlv(tag: 0x02, [0]) }
        var v = value
        var bytes: [UInt8] = []
        while v > 0 { bytes.insert(UInt8(v & 0xFF), at: 0); v >>= 8 }
        if bytes[0] & 0x80 != 0 { bytes.insert(0, at: 0) }
        return tlv(tag: 0x02, bytes)
    }

    /// Re-encodes an INTEGER using its exact original content bytes (no
    /// normalization) so issuer/serial round-trips byte-for-byte.
    static func integerRaw(_ content: [UInt8]) -> [UInt8] {
        tlv(tag: 0x02, content)
    }

    static func oid(_ arcs: [Int]) -> [UInt8] {
        var content: [UInt8] = [UInt8(arcs[0] * 40 + arcs[1])]
        for arc in arcs.dropFirst(2) {
            if arc == 0 { content.append(0); continue }
            var stack: [UInt8] = []
            var v = arc
            while v > 0 { stack.insert(UInt8(v & 0x7F), at: 0); v >>= 7 }
            for i in 0..<(stack.count - 1) { stack[i] |= 0x80 }
            content += stack
        }
        return tlv(tag: 0x06, content)
    }

    static let nullValue: [UInt8] = [0x05, 0x00]

    static func seq(_ parts: [UInt8]...) -> [UInt8] { tlv(tag: 0x30, parts.flatMap { $0 }) }
    static func set(_ parts: [UInt8]...) -> [UInt8] { tlv(tag: 0x31, parts.flatMap { $0 }) }
    static func octetString(_ bytes: [UInt8]) -> [UInt8] { tlv(tag: 0x04, bytes) }

    /// X.690 §47: UTCTime (tag 0x17) before 2050, GeneralizedTime (0x18)
    /// after — the time encoding the CMS signingTime attribute expects.
    static func time(_ date: Date) -> [UInt8] {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC") ?? .current
        let c = cal.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        func two(_ n: Int) -> String { String(format: "%02d", n) }
        let rest = two(c.month ?? 1) + two(c.day ?? 1) + two(c.hour ?? 0)
            + two(c.minute ?? 0) + two(c.second ?? 0) + "Z"
        let year = c.year ?? 1970
        if year < 2050 {
            return tlv(tag: 0x17, Array((two(year % 100) + rest).utf8))
        }
        return tlv(tag: 0x18, Array((String(year) + rest).utf8))
    }
}

enum DERParser {
    struct Node {
        let tag: UInt8
        let content: [UInt8]
        var children: [Node] { DERParser.parseChildren(content) }
        var tlvBytes: [UInt8] { DER.tlv(tag: tag, content) }
    }

    private static func readNode(_ data: [UInt8], at index: inout Int) -> Node? {
        guard index + 2 <= data.count else { return nil }
        let tag = data[index]
        var i = index + 1
        var len = 0
        let first = data[i]
        i += 1
        if first & 0x80 == 0 {
            len = Int(first)
        } else {
            let n = Int(first & 0x7F)
            guard n > 0, i + n <= data.count else { return nil }
            for j in 0..<n { len = (len << 8) | Int(data[i + j]) }
            i += n
        }
        guard i + len <= data.count else { return nil }
        let content = Array(data[i..<(i + len)])
        index = i + len
        return Node(tag: tag, content: content)
    }

    static func parseChildren(_ data: [UInt8]) -> [Node] {
        var nodes: [Node] = []
        var i = 0
        while i < data.count {
            let start = i
            guard let node = readNode(data, at: &i), i > start else { break }
            nodes.append(node)
        }
        return nodes
    }

    static func first(_ data: [UInt8]) -> Node? {
        var i = 0
        return readNode(data, at: &i)
    }
}

struct CertificateInfo {
    let serialNumberContent: [UInt8]
    let issuerTLV: [UInt8]
    let subjectTLV: [UInt8]
    let commonName: String?
    let organizationalUnit: String?

    /// Apple issues pass certificates with CN = "Pass Type ID: pass.com.example.id"
    var passTypeIdentifier: String? {
        guard let cn = commonName else { return nil }
        return cn.replacingOccurrences(of: "Pass Type ID:", with: "")
            .trimmingCharacters(in: .whitespaces)
    }

    /// The 10-character Team ID lives in the OU field of pass certificates.
    var teamIdentifier: String? {
        guard let ou = organizationalUnit,
              ou.count == 10, ou.rangeOfCharacter(from: CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789").inverted) == nil
        else { return nil }
        return ou
    }
}

enum CertificateParsing {
    private static let oidCN: [UInt8] = [0x55, 0x04, 0x03]
    private static let oidOU: [UInt8] = [0x55, 0x04, 0x0B]

    static func parse(_ der: [UInt8]) -> CertificateInfo? {
        guard let cert = DERParser.first(der), cert.tag == 0x30,
              let tbs = cert.children.first, tbs.tag == 0x30
        else { return nil }

        var kids = tbs.children.makeIterator()
        var next = kids.next()
        if next?.tag == 0xA0 { next = kids.next() } // [0] EXPLICIT version
        guard let serial = next, serial.tag == 0x02,
              let sigAlg = kids.next(), sigAlg.tag == 0x30,
              let issuer = kids.next(), issuer.tag == 0x30,
              let validity = kids.next(), validity.tag == 0x30, // notBefore/notAfter
              let subject = kids.next(), subject.tag == 0x30
        else { return nil }

        var cn: String?
        var ou: String?
        // Name ::= SEQUENCE OF RDN, RDN ::= SET OF AttributeTypeAndValue,
        // AttributeTypeAndValue ::= SEQUENCE { OID, value }
        for rdn in subject.children where rdn.tag == 0x31 {
            for pair in rdn.children where pair.tag == 0x30 {
                guard let oidNode = pair.children.first,
                      let valueNode = pair.children.dropFirst().first else { continue }
                let oid = oidNode.content
                let value: String?
                switch valueNode.tag {
                case 0x0C, 0x13, 0x16, 0x14: // UTF8String, PrintableString, IA5String, TeletexString
                    value = String(bytes: valueNode.content, encoding: .utf8)
                default:
                    value = nil
                }
                if oid == oidCN { cn = value }
                if oid == oidOU { ou = value }
            }
        }

        return CertificateInfo(
            serialNumberContent: serial.content,
            issuerTLV: issuer.tlvBytes,
            subjectTLV: subject.tlvBytes,
            commonName: cn,
            organizationalUnit: ou
        )
    }
}
