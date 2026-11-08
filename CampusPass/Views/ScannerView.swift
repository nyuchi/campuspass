import SwiftUI
import AVFoundation

// MARK: - Camera barcode scanner (AVFoundation — stable across iOS versions)

final class ScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {

    var onResult: ((String, BarcodeKind) -> Void)?

    private let session = AVCaptureSession()
    private let metadataOutput = AVCaptureMetadataOutput()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var didStart = false

    static func cameraAvailable() -> Bool {
        AVCaptureDevice.default(for: .video) != nil
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        guard Self.cameraAvailable(),
              let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device) else {
            showUnavailableMessage()
            return
        }

        session.beginConfiguration()
        guard session.canAddInput(input) else {
            session.commitConfiguration()
            showUnavailableMessage()
            return
        }
        session.addInput(input)
        if session.canAddOutput(metadataOutput) { session.addOutput(metadataOutput) }
        session.commitConfiguration()

        metadataOutput.setMetadataObjectsDelegate(self, queue: .main)
        let wanted: [AVMetadataObject.ObjectType] = [.qr, .pdf417, .code128, .aztec]
        metadataOutput.metadataObjectTypes = wanted.filter { metadataOutput.availableMetadataObjectTypes.contains($0) }

        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(layer)
        previewLayer = layer
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        guard !didStart, previewLayer != nil else { return }
        didStart = true
        DispatchQueue.global(qos: .userInitiated).async { [session] in
            if !session.isRunning { session.startRunning() }
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        DispatchQueue.global(qos: .userInitiated).async { [session] in
            if session.isRunning { session.stopRunning() }
        }
    }

    // The SwiftUI layer owns all chrome (toolbar close, hint, manual entry);
    // the unavailable branch never shows this controller because ScannerScreen
    // gates on cameraAvailable() first.
    private func showUnavailableMessage() {}

    // iOS 27 SDK: the requirement takes [AVMetadataObject] (__kindof array).
    func metadataOutput(_ output: AVCaptureMetadataOutput,
                        didOutput metadataObjects: [AVMetadataObject],
                        from connection: AVCaptureConnection) {
        guard let obj = metadataObjects.compactMap({ $0 as? AVMetadataMachineReadableCodeObject }).first,
              let value = obj.stringValue else { return }
        let kind: BarcodeKind
        switch obj.type {
        case .qr: kind = .qr
        case .pdf417: kind = .pdf417
        case .code128: kind = .code128
        case .aztec: kind = .aztec
        default: kind = .pdf417
        }
        onResult?(value, kind)
    }
}

struct ScannerRepresentable: UIViewControllerRepresentable {
    let onResult: (String, BarcodeKind) -> Void

    func makeUIViewController(context: Context) -> ScannerViewController {
        let vc = ScannerViewController()
        vc.onResult = onResult
        return vc
    }

    func updateUIViewController(_ uiViewController: ScannerViewController, context: Context) {}
}

struct ScannerScreen: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var authDenied = false

    var body: some View {
        NavigationStack {
            Group {
                if ScannerViewController.cameraAvailable() && !authDenied {
                    ScannerRepresentable { value, kind in
                        model.card.barcodeMessage = value
                        model.card.barcodeKind = kind
                        model.statusMessage = "Scanned \(kind.displayName) — check the card details below."
                        model.selectedTab = 1
                        dismiss()
                    }
                    .ignoresSafeArea()
                    .overlay(alignment: .bottom) {
                        scannerFooter(
                            hint: "Point the camera at the barcode on your student ID — it captures automatically.",
                            hintColor: .white
                        )
                        .background(
                            LinearGradient(colors: [.black.opacity(0), .black.opacity(0.65)],
                                           startPoint: .top, endPoint: .bottom)
                            .allowsHitTesting(false)
                        )
                    }
                } else {
                    VStack(spacing: Floor.inset) {
                        Spacer()
                        Image(systemName: authDenied ? "video.slash" : "camera.badge.ellipsis")
                            .font(.system(size: 42))
                            .foregroundStyle(Brand.accentText)
                        Text(authDenied
                             ? "Camera access is denied. Allow it in Settings → CampusPass, or enter the details manually."
                             : "Camera unavailable — likely the Simulator. Real devices open the camera here; you can also enter the details manually.")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(Brand.neutralText)
                        Spacer()
                        manualEntryButton
                        Button {
                            model.loadSample()
                            model.selectedTab = 1
                            dismiss()
                        } label: {
                            Label("Load sample card", systemImage: "wand.and.stars")
                                .font(.subheadline.weight(.medium))
                                .frame(maxWidth: .infinity)
                                .frame(minHeight: Floor.hitRegion)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                    }
                    .padding(Floor.inset)
                }
            }
            .navigationTitle("Scan ID Barcode")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .onAppear(perform: checkPermission)
        }
    }

    private func scannerFooter(hint: String, hintColor: Color) -> some View {
        VStack(spacing: Floor.gap) {
            Text(hint)
                .font(.footnote)
                .foregroundStyle(hintColor.opacity(0.9))
                .multilineTextAlignment(.center)
            manualEntryButton
        }
        // Above the floor on purpose: the top padding clears the scrim
        // gradient so the hint never sits on raw camera pixels.
        .padding(.horizontal, Floor.inset)
        .padding(.top, 28)
        .padding(.bottom, Floor.inset)
    }

    /// The manual escape hatch — always available, even mid-scan.
    private var manualEntryButton: some View {
        Button {
            model.statusMessage = "Manual entry — type the card details and barcode yourself."
            model.selectedTab = 1
            dismiss()
        } label: {
            Label("Enter details manually", systemImage: "square.and.pencil")
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .frame(minHeight: Floor.hitRegion)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .accessibilityHint("Closes the scanner and opens the card details form")
    }

    private func checkPermission() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .denied, .restricted:
            authDenied = true
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                if !granted { DispatchQueue.main.async { authDenied = true } }
            }
        default:
            break
        }
    }
}
