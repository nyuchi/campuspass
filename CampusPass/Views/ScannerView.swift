import SwiftUI
import AVFoundation

// MARK: - Camera barcode scanner (AVFoundation — stable across iOS versions)

final class ScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {

    var onResult: ((String, BarcodeKind) -> Void)?
    var onClose: (() -> Void)?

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

        let label = UILabel()
        label.text = "Point the camera at the barcode on your student ID"
        label.textColor = .white
        label.backgroundColor = UIColor(white: 0, alpha: 0.55)
        label.textAlignment = .center
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.numberOfLines = 0
        label.layer.cornerRadius = 8
        label.clipsToBounds = true
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            label.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            label.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -24),
        ])

        let close = UIButton(type: .system)
        close.setTitle("Close", for: .normal)
        close.tintColor = .white
        close.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        close.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(close)
        NSLayoutConstraint.activate([
            close.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            close.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
        ])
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

    @objc private func closeTapped() { onClose?() }

    private func showUnavailableMessage() {
        let label = UILabel()
        label.text = "Camera unavailable.\nYou're probably in the Simulator — enter the card details manually or load the sample card."
        label.textColor = .white
        label.textAlignment = .center
        label.font = .preferredFont(forTextStyle: .body)
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            label.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
            label.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -24),
        ])
    }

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
                        dismiss()
                    }
                    .ignoresSafeArea()
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "camera.badge.ellipsis")
                            .font(.system(size: 42))
                            .foregroundStyle(Brand.accentText)
                        Text(authDenied
                             ? "Camera access is denied. Allow it in Settings → CampusPass, or enter the details manually."
                             : "Camera unavailable — likely the Simulator. Enter the card details manually or load the sample card.")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(Brand.neutralText)
                    }
                    .padding(32)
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
