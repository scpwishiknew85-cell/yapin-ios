import SwiftUI
import WebKit
import UserNotifications

struct ContentView: View {
    var body: some View {
        YapinWebView(url: URL(string: "https://www.yapin.gg")!)
            .ignoresSafeArea()
    }
}

private struct YapinWebView: UIViewRepresentable {
    let url: URL

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let contentController = WKUserContentController()
        contentController.add(context.coordinator, name: "yapinNotifications")

        let notificationShim = """
        (() => {
          if (window.__yapinNotificationBridgeInstalled) return;
          window.__yapinNotificationBridgeInstalled = true;

          let permission = "default";
          const pending = new Map();
          let nextRequest = 0;

          class YapinNativeNotification {
            constructor(title, options = {}) {
              if (permission !== "granted") return;
              window.webkit.messageHandlers.yapinNotifications.postMessage({
                type: "show",
                title: String(title || "Yapin"),
                body: String(options.body || ""),
                tag: String(options.tag || "")
              });
              this.title = String(title || "Yapin");
              this.body = String(options.body || "");
              this.data = options.data || null;
            }
            close() {}
            static get permission() { return permission; }
            static requestPermission() {
              return new Promise(resolve => {
                const id = String(++nextRequest);
                pending.set(id, resolve);
                window.webkit.messageHandlers.yapinNotifications.postMessage({
                  type: "requestPermission",
                  id
                });
              });
            }
          }

          Object.defineProperty(window, "Notification", {
            configurable: true,
            writable: true,
            value: YapinNativeNotification
          });

          window.__yapinSetNotificationPermission = (id, granted) => {
            permission = granted ? "granted" : "denied";
            const resolve = pending.get(String(id));
            if (resolve) {
              pending.delete(String(id));
              resolve(permission);
            }
          };
        })();
        """

        let script = WKUserScript(
            source: notificationShim,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
        contentController.addUserScript(script)

        let configuration = WKWebViewConfiguration()
        configuration.userContentController = contentController
        configuration.allowsInlineMediaPlayback = true

        let webView = WKWebView(frame: .zero, configuration: configuration)
        context.coordinator.webView = webView
        webView.navigationDelegate = context.coordinator
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        weak var webView: WKWebView?

        func userContentController(_ userContentController: WKUserContentController,
                                   didReceive message: WKScriptMessage) {
            guard message.name == "yapinNotifications",
                  let webView = webView,
                  let pageHost = webView.url?.host?.lowercased(),
                  pageHost == "yapin.gg" || pageHost.hasSuffix(".yapin.gg"),
                  let payload = message.body as? [String: Any],
                  let type = payload["type"] as? String else { return }

            let appDelegate = UIApplication.shared.delegate as? AppDelegate

            if type == "requestPermission", let id = payload["id"] as? String {
                appDelegate?.requestLocalNotificationPermission { granted in
                    let escapedID = id.replacingOccurrences(of: "\\", with: "\\\\")
                        .replacingOccurrences(of: "'", with: "\\'")
                    webView.evaluateJavaScript(
                        "window.__yapinSetNotificationPermission && window.__yapinSetNotificationPermission('\\(escapedID)', \\(granted ? "true" : "false"));"
                    )
                }
            } else if type == "show" {
                let title = payload["title"] as? String ?? "Yapin"
                let body = payload["body"] as? String ?? ""
                let tag = payload["tag"] as? String
                appDelegate?.showWebsiteNotification(title: title, body: body, identifier: tag)
            }
        }
    }
}
