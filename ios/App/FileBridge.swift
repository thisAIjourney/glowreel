import Photos
import UIKit
import WebKit

/// Receives a finished picture, video or backup from the studio in pieces, then saves it to Photos or opens the share sheet.
@MainActor
final class FileBridge: NSObject, WKScriptMessageHandlerWithReply {
    weak var presenter: UIViewController?
    private var handle: FileHandle?
    private var url: URL?

    func userContentController(_ c: WKUserContentController, didReceive message: WKScriptMessage) async -> (Any?, String?) {
        guard let m = message.body as? [String: Any], let op = m["op"] as? String else { return (nil, "bad request") }
        do {
            switch op {
            case "begin":
                let raw = (m["name"] as? String ?? "GlowReel").replacingOccurrences(of: "/", with: "-")
                let u = FileManager.default.temporaryDirectory.appendingPathComponent(raw)
                try? handle?.close()
                try Data().write(to: u)
                handle = try FileHandle(forWritingTo: u)
                url = u
                return (true, nil)
            case "chunk":
                guard let s = m["data"] as? String, let d = Data(base64Encoded: s), let h = handle else { return (nil, "bad piece") }
                try h.write(contentsOf: d)
                return (true, nil)
            case "photos", "share":
                guard let u = url else { return (nil, "no file") }
                try handle?.close()
                handle = nil; url = nil
                defer { try? FileManager.default.removeItem(at: u) }
                return (op == "photos" ? try await savePhoto(u) : await share(u), nil)
            default:
                return (nil, "unknown request")
            }
        } catch { return (nil, error.localizedDescription) }
    }

    private func savePhoto(_ u: URL) async throws -> String {
        let ok = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard ok == .authorized || ok == .limited else { return "denied" }
        let video = ["mp4", "mov"].contains(u.pathExtension.lowercased())
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetCreationRequest.forAsset().addResource(with: video ? .video : .photo, fileURL: u, options: nil)
        }
        return "saved"
    }

    private func share(_ u: URL) async -> String {
        guard let p = presenter else { return "cancelled" }
        return await withCheckedContinuation { done in
            let s = UIActivityViewController(activityItems: [u], applicationActivities: nil)
            s.popoverPresentationController?.sourceView = p.view
            s.popoverPresentationController?.sourceRect = CGRect(x: p.view.bounds.midX, y: p.view.bounds.midY, width: 1, height: 1)
            s.popoverPresentationController?.permittedArrowDirections = []
            s.completionWithItemsHandler = { _, ok, _, _ in done.resume(returning: ok ? "shared" : "cancelled") }
            p.present(s, animated: true)
        }
    }
}
