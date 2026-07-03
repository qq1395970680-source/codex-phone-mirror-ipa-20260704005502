import SwiftUI
import UIKit
import WebKit

private let officialCodexURL = URL(string: "https://chatgpt.com/codex")!
private let mobileUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 16_4 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.4 Mobile/15E148 Safari/604.1"

@main
struct CodexMobileApp: App {
    @StateObject private var router = CodexRouter()

    var body: some Scene {
        WindowGroup {
            CodexWebView(url: router.url, reloadToken: router.reloadToken)
                .ignoresSafeArea()
                .statusBarHidden(true)
                .onOpenURL { url in
                    router.handle(url)
                }
        }
    }
}

final class CodexRouter: ObservableObject {
    @Published var url = officialCodexURL
    @Published var reloadToken = UUID()

    func handle(_ incoming: URL) {
        guard incoming.scheme?.lowercased() == "codex" else {
            return
        }

        if incoming.host?.lowercased() == "reset" {
            url = officialCodexURL
            reloadToken = UUID()
            return
        }

        guard incoming.host?.lowercased() == "open",
              let components = URLComponents(url: incoming, resolvingAgainstBaseURL: false),
              let raw = components.queryItems?.first(where: { $0.name == "url" })?.value,
              let target = URL(string: raw),
              ["http", "https"].contains(target.scheme?.lowercased() ?? "") else {
            return
        }

        url = target
        reloadToken = UUID()
    }
}

struct CodexWebView: UIViewRepresentable {
    let url: URL
    let reloadToken: UUID

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true
        configuration.websiteDataStore = .default()

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.customUserAgent = mobileUserAgent
        webView.isOpaque = true
        webView.backgroundColor = .systemBackground
        webView.scrollView.bounces = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsBackForwardNavigationGestures = true
        webView.load(URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        webView.customUserAgent = mobileUserAgent
        if context.coordinator.lastURL != url || context.coordinator.reloadToken != reloadToken {
            context.coordinator.lastURL = url
            context.coordinator.reloadToken = reloadToken
            webView.load(URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData))
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(url: url, reloadToken: reloadToken)
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        var lastURL: URL
        var reloadToken: UUID

        init(url: URL, reloadToken: UUID) {
            lastURL = url
            self.reloadToken = reloadToken
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
                webView.load(URLRequest(url: url))
            }
            return nil
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            if let scheme = navigationAction.request.url?.scheme?.lowercased(),
               !["http", "https", "about"].contains(scheme) {
                if let url = navigationAction.request.url {
                    UIApplication.shared.open(url)
                }
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }
    }
}
