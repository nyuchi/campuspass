import SwiftUI
import PassKit

/// Presents Apple's own "Add to Wallet" flow for a signed pass.
struct AddPassSheet: UIViewControllerRepresentable {
    let pass: PKPass

    func makeUIViewController(context: Context) -> UIViewController {
        if let vc = PKAddPassesViewController(pass: pass) {
            return vc
        }
        let fallback = UIViewController()
        fallback.view.backgroundColor = .systemBackground
        return fallback
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}
}

/// UIActivityViewController wrapper for sharing the .pkpass file.
struct ActivityView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
