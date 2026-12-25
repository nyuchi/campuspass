import SwiftUI
import VisionKit

/// Takes the photos of a card with Apple's document camera, which finds the
/// edges, straightens the card and offers a retake, all on the iPhone.
struct PhotographScreen: View {
    @ObservedObject var model: AppModel
    /// One side of the open card, or nil for the front and back of a new one.
    let side: CardSide?
    @Environment(\.dismiss) private var dismiss
    @State private var failed = false

    var body: some View {
        if VNDocumentCameraViewController.isSupported && !failed {
            DocumentCamera(onPages: use, onFail: { failed = true }, onCancel: { dismiss() })
                .ignoresSafeArea()
                .interactiveDismissDisabled()
        } else {
            NavigationStack {
                VStack(spacing: Floor.inset) {
                    Spacer()
                    IconView(.camera, size: 42)
                        .foregroundStyle(Brand.accentText)
                    Text(failed
                         ? "The camera couldn't start. Check that it is on for Nyuchi Pass in the iPhone's Settings, or choose photos you already have."
                         : "No camera is available here. You can choose photos you already have.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Brand.neutralText)
                    Spacer()
                    Button("Choose photos instead") {
                        if side == nil { model.startCard() }
                        model.selectedTab = 1
                        dismiss()
                    }
                    .buttonStyle(PillButtonStyle())
                }
                .padding(Floor.page)
                .background(Brand.page)
                .navigationTitle("Photograph your card")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { dismiss() }
                    }
                }
            }
        }
    }

    /// The first page is the front and the second the back. A card with
    /// nothing useful on its back is saved after one page.
    private func use(_ pages: [UIImage]) {
        let sides = side.map { [$0] } ?? CardSide.allCases
        if side == nil { model.startCard() }
        let id = model.card.id
        for (side, page) in zip(sides, pages) {
            if let photo = CardPhoto.cut(CardPhoto.upright(page), to: .full) {
                model.setPhoto(photo, side, of: id)
            }
        }
        if side == nil { model.selectedTab = 2 }
        dismiss()
    }
}

private struct DocumentCamera: UIViewControllerRepresentable {
    let onPages: ([UIImage]) -> Void
    let onFail: () -> Void
    let onCancel: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let camera = VNDocumentCameraViewController()
        camera.delegate = context.coordinator
        return camera
    }

    func updateUIViewController(_ camera: VNDocumentCameraViewController, context: Context) {}

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        private let parent: DocumentCamera
        init(_ parent: DocumentCamera) { self.parent = parent }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController,
                                          didFinishWith scan: VNDocumentCameraScan) {
            parent.onPages((0..<min(scan.pageCount, 2)).map(scan.imageOfPage))
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            parent.onCancel()
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController,
                                          didFailWithError error: Error) {
            parent.onFail()
        }
    }
}
