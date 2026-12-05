import SwiftUI
import SafariServices

struct ContentView: View {
    @State private var isBrowserPresented = true

    var body: some View {
        ZStack {
            Color(uiColor: .systemBackground).ignoresSafeArea()
            VStack(spacing: 14) {
                Image(systemName: "globe")
                    .font(.system(size: 42))
                Text("Yapin")
                    .font(.title2.bold())
                Text("Open Yapin to sign in and use your account.")
                    .foregroundStyle(.secondary)
                Button("Open Yapin") {
                    isBrowserPresented = true
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .fullScreenCover(isPresented: $isBrowserPresented) {
            YapinBrowser(url: URL(string: "https://www.yapin.gg")!)
                .ignoresSafeArea()
        }
    }
}

private struct YapinBrowser: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let configuration = SFSafariViewController.Configuration()
        configuration.entersReaderIfAvailable = false
        let controller = SFSafariViewController(url: url, configuration: configuration)
        controller.dismissButtonStyle = .close
        controller.preferredControlTintColor = UIColor.label
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator: NSObject, SFSafariViewControllerDelegate {}
}
