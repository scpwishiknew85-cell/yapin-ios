import SwiftUI
import SafariServices

struct ContentView: View {
    @AppStorage("yapin.openOnLaunch") private var openOnLaunch = true
    @State private var isBrowserPresented = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemBackground).ignoresSafeArea()
                VStack(spacing: 18) {
                    Image(systemName: "globe")
                        .font(.system(size: 42))
                    Text("Yapin")
                        .font(.title2.bold())
                    Text("Your sign-in and website data are managed by Safari.")
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button("Open Yapin") {
                        isBrowserPresented = true
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            }
            .navigationTitle("Yapin")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        YapinSettingsView()
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                }
            }
        }
        .fullScreenCover(isPresented: $isBrowserPresented) {
            YapinBrowser(url: URL(string: "https://www.yapin.gg")!)
                .ignoresSafeArea()
        }
        .onAppear {
            if openOnLaunch {
                isBrowserPresented = true
            }
        }
    }
}

private struct YapinSettingsView: View {
    @AppStorage("yapin.openOnLaunch") private var openOnLaunch = true

    var body: some View {
        Form {
            Section("Startup") {
                Toggle("Open Yapin automatically", isOn: $openOnLaunch)
            }

            Section("Saved website data") {
                Label("Sign-in sessions", systemImage: "person.crop.circle.badge.checkmark")
                Label("Cookies and local storage", systemImage: "externaldrive")
                Label("Website cache", systemImage: "internaldrive")
                Text("These are maintained by iOS through SFSafariViewController. Yapin does not copy or clear them.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("Privacy") {
                Text("Passwords are never copied into Yapin's app storage. Sign-in credentials remain handled by the website and Apple's browser services.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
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
