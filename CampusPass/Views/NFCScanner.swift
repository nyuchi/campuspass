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
        s.alertMessage = "Hold your student ID flat against the back of the iPhone."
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

                        Text("The tap reads your card's chip type and chip ID so the pass can reference the exact card. The credential itself is cryptographically protected and can never be copied — contactless door access only works through your school's official Apple Wallet program.")
                            .font(.footnote)
                            .foregroundStyle(Brand.neutralText)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, Floor.inset)
                    .padding(.top, Floor.gap)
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
                          systemImage: scanner.scanning ? "stop.circle.fill" : "wave.3.right.circle.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: Floor.hitRegion)
                }
                .buttonStyle(.plain)
                .background(Brand.actionBackground)
                .foregroundStyle(Brand.actionLabel)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .padding(.horizontal, Floor.inset)
                .padding(.bottom, Floor.gap)
            }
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
            Image(systemName: "wave.3.right.circle")
                .font(.system(size: 52))
                .foregroundStyle(Brand.accentText)
            Text("Hold your student ID flat against the back of the iPhone, near the top, then start scanning.")
                .multilineTextAlignment(.center)
                .foregroundStyle(Brand.neutralText)
        }
        .frame(maxWidth: .infinity)
        .padding(Floor.inset)
        .background(Brand.container)
        .clipShape(RoundedRectangle(cornerRadius: 14))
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
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    @ViewBuilder
    private func resultCard(_ result: NFCScanResult) -> some View {
        VStack(alignment: .leading, spacing: Floor.gap) {
            if let error = result.error {
                Label(error, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(Brand.errorText)
                    .font(.subheadline)
            } else {
                Label("Card detected", systemImage: "checkmark.circle")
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
                        model.card.nfcUID = result.uidHex ?? ""
                        model.card.nfcTech = result.tech ?? ""
                        model.statusMessage = "Card chip ID captured."
                        dismiss()
                    } label: {
                        Label("Use this card", systemImage: "square.and.arrow.down")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: Floor.hitRegion)
                    }
                    .buttonStyle(.plain)
                    .background(Brand.goldTextLight)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .padding(Floor.inset)
        .background(Brand.container)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func row(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption)
                .foregroundStyle(Brand.neutralText)
            Text(value)
                .font(.body.weight(.medium))
                .foregroundStyle(Brand.onContainer)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
