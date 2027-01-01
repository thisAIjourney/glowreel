import SwiftUI

@main
struct GlowReelApp: App {
    var body: some Scene {
        WindowGroup {
            StudioView().ignoresSafeArea().statusBarHidden().persistentSystemOverlays(.hidden)
        }
    }
}

private struct StudioView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> StudioViewController { StudioViewController() }
    func updateUIViewController(_ vc: StudioViewController, context: Context) {}
}
