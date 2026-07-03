import SwiftUI
import UIKit
import WebKit

private let defaultCodexURL = "https://chatgpt.com/codex"
private let mobileUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 16_4 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.4 Mobile/15E148 Safari/604.1"

@main
struct CodexMobileApp: App {
    var body: some Scene {
        WindowGroup {
            CodexRootView()
        }
    }
}

final class CodexSettings: ObservableObject {
    private let urlKey = "codexMobileURL"

    @Published var urlString: String {
        didSet {
            UserDefaults.standard.set(urlString, forKey: urlKey)
        }
    }

    @Published var reloadToken = UUID()

    init() {
        let saved = UserDefaults.standard.string(forKey: urlKey)
        urlString = saved?.isEmpty == false ? saved! : defaultCodexURL
    }

    var url: URL {
        URL(string: urlString.trimmingCharacters(in: .whitespacesAndNewlines)) ?? URL(string: defaultCodexURL)!
    }

    func reload() {
        reloadToken = UUID()
    }

    func resetToCodex() {
        urlString = defaultCodexURL
        reload()
    }
}

struct CodexRootView: View {
    @StateObject private var settings = CodexSettings()
    @State private var showingSettings = false
    @State private var draftURL = defaultCodexURL

    var body: some View {
        ZStack(alignment: .topTrailing) {
            CodexWebView(url: settings.url, reloadToken: settings.reloadToken)
                .ignoresSafeArea()

            Button {
                draftURL = settings.urlString
                showingSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 40, height: 40)
                    .background(Color.black.opacity(0.36))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .padding(.top, 10)
            .padding(.trailing, 10)
        }
        .statusBarHidden(true)
        .sheet(isPresented: $showingSettings) {
            NavigationView {
                Form {
                    Section {
                        TextField(defaultCodexURL, text: $draftURL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                            .keyboardType(.URL)
                    } header: {
                        Text("Codex URL")
                    }

                    Section {
                        Button("Save and Reload") {
                            settings.urlString = draftURL
                            settings.reload()
                            showingSettings = false
                        }

                        Button("Reset to Codex") {
                            draftURL = defaultCodexURL
                            settings.resetToCodex()
                            showingSettings = false
                        }

                        Button("Open in Safari") {
                            UIApplication.shared.open(settings.url)
                        }
                    }
                }
                .navigationTitle("Codex Mobile")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") {
                            showingSettings = false
                        }
                    }
                }
            }
        }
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
