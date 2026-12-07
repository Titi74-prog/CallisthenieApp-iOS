import SwiftUI
import WidgetKit

@main
struct CallisthenieApp: App {
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            WebContainer()
                .ignoresSafeArea()
        }
        .onChange(of: scenePhase) { _, phase in
            // Le widget suit toujours les derniers réglages
            if phase == .background { WidgetCenter.shared.reloadAllTimelines() }
        }
    }
}

struct WebContainer: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> WebViewController { WebViewController() }
    func updateUIViewController(_ controller: WebViewController, context: Context) {}
}
