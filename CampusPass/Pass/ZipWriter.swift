import Foundation

/// Minimal ZIP writer producing STORED (uncompressed) archives — exactly what a
/// .pkpass bundle is. Uncompressed entries are valid for Apple Wallet.
enum ZipWriter {

    struct Entry {
        let name: String
        let data: Data
        init(_ name: String, _ data: Data) {
            self.name = name
            self.data = data
        }
    }

    private static let crcTable: [UInt32] = {
        (0..<256).map { i -> UInt32 in
            var c = UInt32(i)
            for _ in 0..<8 {
                c = (c & 1 == 1) ? (0xEDB88320 ^ (c >> 1)) : (c >> 1)
            }
            return c
        }
    }()

    static func crc32(_ data: Data) -> UInt32 {
        var c: UInt32 = 0xFFFFFFFF
        for byte in data {
            c = crcTable[Int((c ^ UInt32(byte)) & 0xFF)] ^ (c >> 8)
        }
        return c ^ 0xFFFFFFFF
    }

    private static func le16(_ v: UInt16) -> [UInt8] {
        [UInt8(v & 0xFF), UInt8((v >> 8) & 0xFF)]
    }

    private static func le32(_ v: UInt32) -> [UInt8] {
        [UInt8(v & 0xFF), UInt8((v >> 8) & 0xFF), UInt8((v >> 16) & 0xFF), UInt8((v >> 24) & 0xFF)]
    }

    static func archive(_ entries: [Entry]) -> Data {
        var out = Data()
        var central = Data()
        let dosDate: UInt16 = 0x4A21 // 2020-01-01
        let dosTime: UInt16 = 0

        for entry in entries {
            let nameBytes = Array(entry.name.utf8)
            let crc = crc32(entry.data)
            let offset = UInt32(out.count)
            let size = UInt32(entry.data.count)

            // Local file header
            out.append(contentsOf: [0x50, 0x4B, 0x03, 0x04])
            out.append(contentsOf: le16(20))              // version needed
            out.append(contentsOf: le16(0))               // flags
            out.append(contentsOf: le16(0))               // method: stored
            out.append(contentsOf: le16(dosTime))
            out.append(contentsOf: le16(dosDate))
            out.append(contentsOf: le32(crc))
            out.append(contentsOf: le32(size))
            out.append(contentsOf: le32(size))
            out.append(contentsOf: le16(UInt16(nameBytes.count)))
            out.append(contentsOf: le16(0))               // extra len
            out.append(contentsOf: Data(nameBytes))
            out.append(entry.data)

            // Central directory record
            central.append(contentsOf: [0x50, 0x4B, 0x01, 0x02])
            central.append(contentsOf: le16(20))          // version made by
            central.append(contentsOf: le16(20))          // version needed
            central.append(contentsOf: le16(0))           // flags
            central.append(contentsOf: le16(0))           // method
            central.append(contentsOf: le16(dosTime))
            central.append(contentsOf: le16(dosDate))
            central.append(contentsOf: le32(crc))
            central.append(contentsOf: le32(size))
            central.append(contentsOf: le32(size))
            central.append(contentsOf: le16(UInt16(nameBytes.count)))
            central.append(contentsOf: le16(0))           // extra
            central.append(contentsOf: le16(0))           // comment
            central.append(contentsOf: le16(0))           // disk number
            central.append(contentsOf: le16(0))           // internal attrs
            central.append(contentsOf: le32(0))           // external attrs
            central.append(contentsOf: le32(offset))
            central.append(contentsOf: Data(nameBytes))
        }

        let centralOffset = UInt32(out.count)
        let centralSize = UInt32(central.count)
        out.append(central)

        // End of central directory
        out.append(contentsOf: [0x50, 0x4B, 0x05, 0x06])
        out.append(contentsOf: le16(0))
        out.append(contentsOf: le16(0))
        out.append(contentsOf: le16(UInt16(entries.count)))
        out.append(contentsOf: le16(UInt16(entries.count)))
        out.append(contentsOf: le32(centralSize))
        out.append(contentsOf: le32(centralOffset))
        out.append(contentsOf: le16(0))

        return out
    }
}
