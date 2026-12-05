import SwiftUI
import UIKit
import WebKit
import UserNotifications

struct ContentView: View {
    var body: some View {
        YapinWebView().background(Color(uiColor: .systemBackground))
    }
}

private struct YapinWebView: UIViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.preferences.javaScriptCanOpenWindowsAutomatically = true
        config.userContentController.add(context.coordinator, name: "yapinNotification")
        config.userContentController.addUserScript(WKUserScript(
            source: Self.notificationBridge,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        ))

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.load(URLRequest(url: URL(string: "https://www.yapin.gg")!))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    private static let notificationBridge = """
    (() => {
      if (window.__yapinNotificationBridge) return;
      window.__yapinNotificationBridge = true;
      let permission = 'default';

      class YapinWebNotification extends EventTarget {
        constructor(title, options = {}) {
          super();
          this.title = String(title || '');
          this.body = String(options.body || '');
          this.tag = String(options.tag || '');
          this.data = options.data || null;
          this.onclick = null;
          this.onshow = null;
          this.onerror = null;
          window.webkit.messageHandlers.yapinNotification.postMessage({
            type: 'notification', title: this.title, body: this.body
          });
          setTimeout(() => {
            this.dispatchEvent(new Event('show'));
            if (typeof this.onshow === 'function') this.onshow(new Event('show'));
          }, 0);
        }
        close() {}
        static get permission() { return permission; }
        static requestPermission(callback) {
          return new Promise(resolve => {
            window.__yapinResolvePermission = value => {
              permission = value;
              if (typeof callback === 'function') callback(value);
              resolve(value);
              delete window.__yapinResolvePermission;
            };
            window.webkit.messageHandlers.yapinNotification.postMessage({type:'permission'});
          });
        }
      }
      Object.defineProperty(window, 'Notification', {
        configurable: true, writable: true, value: YapinWebNotification
      });
    })();
    """

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        func userContentController(_ userContentController: WKUserContentController,
                                   didReceive message: WKScriptMessage) {
            guard let payload = message.body as? [String: Any],
                  let type = payload["type"] as? String else { return }

            switch type {
            case "permission":
                UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                    let value = granted ? "granted" : "denied"
                    DispatchQueue.main.async {
                        message.webView?.evaluateJavaScript("window.__yapinResolvePermission && window.__yapinResolvePermission('" + value + "')")
                    }
                }
            case "notification":
                let center = UNUserNotificationCenter.current()
                center.getNotificationSettings { settings in
                    guard settings.authorizationStatus == .authorized ||
                          settings.authorizationStatus == .provisional else { return }
                    let content = UNMutableNotificationContent()
                    content.title = (payload["title"] as? String).map { String($0.prefix(120)) } ?? "Yapin"
                    content.body = (payload["body"] as? String).map { String($0.prefix(500)) } ?? ""
                    content.sound = .default
                    let request = UNNotificationRequest(
                        identifier: UUID().uuidString,
                        content: content,
                        trigger: nil
                    )
                    center.add(request)
                }
            default:
                break
            }
        }

        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = action.request.url,
                  let scheme = url.scheme?.lowercased(),
                  scheme == "https" || scheme == "http" else {
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if action.targetFrame == nil, let url = action.request.url,
               ["https", "http"].contains(url.scheme?.lowercased() ?? "") {
                webView.load(URLRequest(url: url))
            }
            return nil
        }
    }
}
