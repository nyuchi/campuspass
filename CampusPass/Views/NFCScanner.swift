import SwiftUI
import CoreNFC
import UIKit

// MARK: - NFC tap reader

struct NFCScanResult: Equatable {
    var uidHex: String?
    var tech: String?
    var payloads: [String]
    var error: String?
    var dataNote: String? = nil

    var canUseCard: Bool {
        error == nil && !(uidHex ?? "").isEmpty
    }

    static func identifier(_ bytes: Data) -> String? {
        guard !bytes.isEmpty else { return nil }
        return bytes.map { String(format: "%02X", $0) }.joined(separator: ":")
    }
}

final class NFCScanner: NSObject, ObservableObject, NFCTagReaderSessionDelegate {

    @Published private(set) var result: NFCScanResult?
    @Published private(set) var scanning = false
    private var session: NFCTagReaderSession?
    private var timeout: DispatchWorkItem?
    private var connecting = false
    private var identified: NFCScanResult?

    // UI and delegate callbacks are serialized on the main queue.
    func start() {
        guard session == nil else { return }
        result = nil
        guard NFCTagReaderSession.readingAvailable,
              let reader = NFCTagReaderSession(pollingOption: [.iso14443, .iso15693],
                                               delegate: self, queue: .main) else {
            result = NFCScanResult(uidHex: nil, tech: nil, payloads: [],
                                   error: "NFC is unavailable. You can scan the printed barcode or enter card details manually.")
            return
        }
        reader.alertMessage = "Hold one card near the top of your iPhone."
        session = reader
        scanning = true
        connecting = false
        reader.begin()
    }

    func stop() {
        let reader = session
        clearSession()
        reader?.invalidate()
    }

    private func clearSession() {
        timeout?.cancel()
        timeout = nil
        session = nil
        connecting = false
        identified = nil
        scanning = false
    }

    private func finish(_ reader: NFCTagReaderSession, with value: NFCScanResult) {
        guard session === reader else { return }
        clearSession()
        result = value
        if value.canUseCard {
            reader.alertMessage = "Card chip ID captured."
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            reader.invalidate()
        } else if let error = value.error {
            reader.invalidate(errorMessage: error)
        } else {
            reader.invalidate()
        }
    }

    private func failure(_ reader: NFCTagReaderSession, _ message: String) {
        finish(reader, with: NFCScanResult(uidHex: nil, tech: nil, payloads: [], error: message))
    }

    // MARK: NFCTagReaderSessionDelegate

    func tagReaderSessionDidBecomeActive(_ reader: NFCTagReaderSession) {
        guard session === reader, timeout == nil else { return }
        let timer = DispatchWorkItem { [weak self, weak reader] in
            guard let self, let reader else { return }
            if var value = self.identified, value.canUseCard {
                value.dataNote = "NDEF read timed out. The chip ID is available."
                self.finish(reader, with: value)
            } else {
                self.failure(reader, "No compatible card read in 30 seconds. Try again or scan its printed barcode.")
            }
        }
        timeout = timer
        DispatchQueue.main.asyncAfter(deadline: .now() + 30, execute: timer)
    }

    func tagReaderSession(_ reader: NFCTagReaderSession, didInvalidateWithError error: Error) {
        guard session === reader else { return }
        clearSession()
        let code = (error as? NFCReaderError)?.code
        guard code != .readerSessionInvalidationErrorUserCanceled else { return }
        let message = code == .readerSessionInvalidationErrorSessionTimeout
            ? "No compatible card read. Try again or scan its printed barcode."
            : error.localizedDescription
        result = NFCScanResult(uidHex: nil, tech: nil, payloads: [], error: message)
    }

    func tagReaderSession(_ reader: NFCTagReaderSession, didDetect tags: [NFCTag]) {
        guard session === reader, !connecting else { return }
        guard tags.count == 1, let tag = tags.first else {
            reader.alertMessage = "Move other cards away and hold just one card near your iPhone."
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self, weak reader] in
                guard let self, let reader, self.session === reader, !self.connecting else { return }
                reader.restartPolling()
            }
            return
        }
        connecting = true
        reader.connect(to: tag) { [weak self, weak reader] error in
            DispatchQueue.main.async {
                guard let self, let reader, self.session === reader else { return }
                if let error {
                    self.failure(reader, error.localizedDescription)
                    return
                }
                self.read(tag, in: reader)
            }
        }
    }

    private func read(_ tag: NFCTag, in reader: NFCTagReaderSession) {
        let ndef: NFCNDEFTag
        let identifier: Data
        let tech: String
        switch tag {
        case .miFare(let card):
            ndef = card
            identifier = card.identifier
            switch card.mifareFamily {
            case .ultralight: tech = "MIFARE Ultralight / NTAG family"
            case .plus: tech = "MIFARE Plus"
            case .desfire: tech = "MIFARE DESFire"
            case .unknown: tech = "MIFARE (family unknown)"
            @unknown default: tech = "MIFARE (family unknown)"
            }
        case .iso7816(let card):
            ndef = card
            identifier = card.identifier
            tech = "ISO 7816 / NFC Type 4"
        case .iso15693(let card):
            ndef = card
            identifier = card.identifier
            tech = "ISO 15693"
        case .feliCa:
            failure(reader, "FeliCa reading is outside this pilot. Scan the printed barcode instead.")
            return
        @unknown default:
            failure(reader, "This card type is unavailable. Scan the printed barcode instead.")
            return
        }

        let uid = NFCScanResult.identifier(identifier)
        let detected = NFCScanResult(uidHex: uid, tech: tech, payloads: [], error: nil)
        identified = detected
        ndef.queryNDEFStatus { [weak self, weak reader] status, _, error in
            DispatchQueue.main.async {
                guard let self, let reader, self.session === reader else { return }
                // Identification is useful even when public NDEF data is absent or protected.
                guard error == nil, status == .readWrite || status == .readOnly else {
                    var value = detected
                    value.dataNote = error == nil
                        ? "No supported NDEF data on this card."
                        : "NDEF data could not be read."
                    self.finish(reader, with: value)
                    return
                }
                ndef.readNDEF { [weak self, weak reader] message, error in
                    DispatchQueue.main.async {
                        guard let self, let reader, self.session === reader else { return }
                        var value = detected
                        if error == nil, let message {
                            value.payloads = message.records.compactMap { Self.text(from: $0) }
                            if value.payloads.isEmpty { value.dataNote = "No readable text data found." }
                        } else {
                            value.dataNote = "NDEF data could not be read."
                        }
                        self.finish(reader, with: value)
                    }
                }
            }
        }
    }

    private static func text(from record: NFCNDEFPayload) -> String? {
        if let text = String(data: record.payload, encoding: .utf8), !text.isEmpty {
            return text
        }
        return nil
    }
}

// MARK: - NFC sheet UI

struct NFCScreen: View {
    @ObservedObject var model: AppModel
    /// Fill a new card, or the one that is open.
    let newCard: Bool
    @Environment(\.dismiss) private var dismiss
    @StateObject private var scanner = NFCScanner()

    var body: some View {
        NavigationStack {
            VStack(spacing: Floor.inset) {
                ScrollView {
                    VStack(spacing: Floor.inset) {
                        if scanner.scanning {
                            scanningCard
                        } else if let result = scanner.result {
                            resultCard(result)
                        } else {
                            introCard
                        }

                        Note("The tap reads your card's chip type and chip ID so the pass can name the exact card. The door credential itself is protected and can't be copied. Contactless doors only work through your card issuer's own Apple Wallet program.")
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, Floor.page)
                    .padding(.top, Floor.inset)
                }

                Button {
                    if scanner.scanning {
                        scanner.stop()
                    } else {
                        scanner.start()
                    }
                } label: {
                    Label(scanner.scanning ? "Stop scanning" : "Start scanning",
                          mzizi: scanner.scanning ? .closeCircle : .smartphone)
                }
                .buttonStyle(PillButtonStyle())
                .padding(.horizontal, Floor.page)
                .padding(.bottom, Floor.inset)
            }
            .background(Brand.page)
            .navigationTitle("Tap to read card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { scanner.stop(); dismiss() }
                }
            }
        }
        .onDisappear { scanner.stop() }
    }

    private var introCard: some View {
        VStack(spacing: Floor.inset) {
            IconView(.smartphone, size: 49)
                .foregroundStyle(Brand.onContainer)
            Text("Hold your card flat against the back of the iPhone, near the top, then start scanning.")
                .multilineTextAlignment(.center)
                .foregroundStyle(Brand.onContainer)
        }
        .frame(maxWidth: .infinity)
        .padding(Floor.inset)
        .background(Brand.container)
        .clipShape(RoundedRectangle(cornerRadius: Floor.cardRadius))
    }

    private var scanningCard: some View {
        VStack(spacing: Floor.inset) {
            ProgressView()
                .controlSize(.large)
            Text("Listening for your card…")
                .font(.mzHeading)
                .foregroundStyle(Brand.onContainer)
        }
        .frame(maxWidth: .infinity)
        .padding(Floor.inset)
        .background(Brand.container)
        .clipShape(RoundedRectangle(cornerRadius: Floor.cardRadius))
    }

    @ViewBuilder
    private func resultCard(_ result: NFCScanResult) -> some View {
        VStack(alignment: .leading, spacing: Floor.gap) {
            if let error = result.error {
                Label(error, mzizi: .warning)
                    .foregroundStyle(Brand.errorText)
            } else {
                Label("Card detected", mzizi: .checkCircle)
                    .foregroundStyle(Brand.successText)
                    .font(.mzHeading)
                if let tech = result.tech {
                    row("Type", tech)
                }
                if let uid = result.uidHex {
                    row("Chip ID", uid)
                }
                ForEach(result.payloads, id: \.self) { payload in
                    row("NDEF data", payload)
                }
                if let note = result.dataNote { Note(note) }
                if !result.canUseCard { Note("No usable chip ID. Scan the printed barcode or enter details manually.") }
                if result.canUseCard {
                    Button {
                        if newCard { model.startCard() }
                        model.card.nfcUID = result.uidHex ?? ""
                        model.card.nfcTech = result.tech ?? ""
                        model.statusMessage = "Card chip ID captured."
                        model.selectedTab = 1
                        dismiss()
                    } label: {
                        Label("Use this card", mzizi: .save)
                    }
                    .buttonStyle(PillButtonStyle())
                }
            }
        }
        .padding(Floor.inset)
        .background(Brand.container)
        .clipShape(RoundedRectangle(cornerRadius: Floor.cardRadius))
    }

    private func row(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label)
                .font(.mzNote)
                .foregroundStyle(Brand.onContainer)
            Text(value)
                .font(.mzRow)
                .foregroundStyle(Brand.onContainer)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
