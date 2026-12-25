import SwiftUI
import CoreNFC

// MARK: - NFC tap reader

struct NFCScanResult: Equatable {
    var uidHex: String?
    var tech: String?
    var payloads: [String]
    var error: String?
}

final class NFCScanner: NSObject, ObservableObject, NFCNDEFReaderSessionDelegate {

    @Published var result: NFCScanResult?
    @Published var scanning = false
    private var session: NFCNDEFReaderSession?

    func start() {
        result = nil
        guard NFCNDEFReaderSession.readingAvailable else {
            result = NFCScanResult(uidHex: nil, tech: nil, payloads: [],
                                   error: "NFC is unavailable. Real devices need the NFC tag-reading entitlement (see Signing & Setup); the Simulator has no NFC at all.")
            return
        }
        let s = NFCNDEFReaderSession(delegate: self,
                                     queue: nil,
                                     invalidateAfterFirstRead: false)
        s.alertMessage = "Hold your card flat against the back of the iPhone."
        session = s
        scanning = true
        s.begin()
    }

    // MARK: NFCNDEFReaderSessionDelegate

    func readerSessionDidBecomeActive(_ session: NFCNDEFReaderSession) {}

    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        DispatchQueue.main.async {
            self.scanning = false
            if self.result == nil {
                self.result = NFCScanResult(uidHex: nil, tech: nil, payloads: [],
                                            error: error.localizedDescription)
            }
        }
    }

    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
        // Payloads (if any) are surfaced alongside the tag details in didDetect.
    }

    func readerSession(_ session: NFCNDEFReaderSession, didDetect tags: [NFCNDEFTag]) {
        guard let tag = tags.first else { return }
        session.connect(to: tag) { connectError in
            guard connectError == nil else {
                session.invalidate(errorMessage: connectError!.localizedDescription)
                return
            }
            var uid: String?
            var tech = "NFC tag"

            if let iso = tag as? NFCISO7816Tag {
                uid = iso.identifier.map { String(format: "%02X", $0) }.joined(separator: ":")
                tech = "ISO 7816 smart card"
            }
            if let mifare = tag as? NFCMiFareTag {
                if uid == nil {
                    uid = mifare.identifier.map { String(format: "%02X", $0) }.joined(separator: ":")
                }
                tech = "MIFARE family"
            }

            tag.queryNDEFStatus { status, _, statusError in
                var payloads: [String] = []
                let group = DispatchGroup()

                if statusError == nil, status == .readWrite || status == .readOnly {
                    group.enter()
                    tag.readNDEF { message, readError in
                        if readError == nil, let message {
                            for record in message.records {
                                if let text = Self.text(from: record) { payloads.append(text) }
                            }
                        }
                        group.leave()
                    }
                    group.wait()
                }

                DispatchQueue.main.async {
                    self.scanning = false
                    self.result = NFCScanResult(uidHex: uid, tech: tech, payloads: payloads, error: nil)
                }
                session.invalidate()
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
                        scanner.result = nil
                        scanner.scanning = false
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
            .navigationTitle("Tap to Read Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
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
                .font(.headline)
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
                    .font(.headline)
                if let tech = result.tech {
                    row("Type", tech)
                }
                if let uid = result.uidHex {
                    row("Chip ID", uid)
                }
                ForEach(result.payloads, id: \.self) { payload in
                    row("NDEF data", payload)
                }
                if result.uidHex != nil {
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
                .font(.subheadline)
                .foregroundStyle(Brand.onContainer)
            Text(value)
                .font(.body.weight(.medium))
                .foregroundStyle(Brand.onContainer)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
