import Foundation

/// Pure-Foundation pass.json construction. Image PNGs are supplied by the caller
/// so this file stays testable on macOS.
struct PassSpec {
    var teamIdentifier: String
    var passTypeIdentifier: String
    var organizationName: String
    var description: String
    var serialNumber: String
    var logoText: String

    var backgroundColor: String = "rgb(255, 255, 255)"
    var foregroundColor: String = "rgb(26, 26, 28)"
    var labelColor: String = "rgb(120, 120, 128)"

    struct Field {
        var key: String
        var label: String
        var value: String
        init(_ key: String, _ label: String, _ value: String) {
            self.key = key
            self.label = label
            self.value = value
        }
    }

    var headerFields: [Field] = []
    var primaryFields: [Field] = []
    var secondaryFields: [Field] = []
    var auxiliaryFields: [Field] = []
    var backFields: [Field] = []

    struct Barcode {
        var message: String
        var format: String // PKBarcodeFormatQR, PKBarcodeFormatPDF417, ...
        var altText: String
    }
    var barcode: Barcode?

    /// Wallet layout. `generic` puts the name beside the holder's photo
    /// (the thumbnail), which is how an ID card reads.
    enum Style: String {
        case generic
        case storeCard
    }
    var style: Style = .generic

    /// Adds the iOS 27 poster style, which shows `artwork.png` behind the
    /// fields. Older versions of iOS ignore it and draw `style`.
    var hasPoster = false
}

enum PassJSONBuilder {

    static func passJSON(spec: PassSpec) -> Data {
        func fieldDicts(_ fields: [PassSpec.Field]) -> [[String: String]] {
            fields.map { ["key": $0.key, "label": $0.label, "value": $0.value] }
        }

        var json: [String: Any] = [
            "formatVersion": 1,
            "teamIdentifier": spec.teamIdentifier,
            "passTypeIdentifier": spec.passTypeIdentifier,
            "serialNumber": spec.serialNumber,
            "organizationName": spec.organizationName,
            "description": spec.description,
            "logoText": spec.logoText,
            "backgroundColor": spec.backgroundColor,
            "foregroundColor": spec.foregroundColor,
            "labelColor": spec.labelColor,
        ]

        if let barcode = spec.barcode {
            let dict: [String: String] = [
                "message": barcode.message,
                "format": barcode.format,
                "messageEncoding": "iso-8859-1",
                "altText": barcode.altText,
            ]
            // `barcodes` is current; `barcode` keeps iOS 8 and older readers.
            json["barcodes"] = [dict]
            json["barcode"] = dict
        }

        json[spec.style.rawValue] = [
            "headerFields": fieldDicts(spec.headerFields),
            "primaryFields": fieldDicts(spec.primaryFields),
            "secondaryFields": fieldDicts(spec.secondaryFields),
            "auxiliaryFields": fieldDicts(spec.auxiliaryFields),
            "backFields": fieldDicts(spec.backFields),
        ] as [String: Any]

        if spec.hasPoster {
            // A poster has no secondary row: up to four primary fields.
            json["posterGeneric"] = [
                "headerFields": fieldDicts(spec.headerFields),
                "primaryFields": fieldDicts(spec.primaryFields + spec.secondaryFields),
                "backFields": fieldDicts(spec.backFields),
            ]
            // A picture of an ID card: no Share button on the pass.
            json["sharingProhibited"] = true
        }

        return (try? JSONSerialization.data(withJSONObject: json, options: [.sortedKeys])) ?? Data()
    }
}
