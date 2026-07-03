import SwiftUI
import WebKit

@main
struct CodexMirrorApp: App {
    var body: some Scene {
        WindowGroup {
            MirrorRootView()
        }
    }
}

final class MirrorSettings: ObservableObject {
    private let urlKey = "mirrorURL"

    @Published var urlString: String {
        didSet {
            UserDefaults.standard.set(urlString, forKey: urlKey)
        }
    }

    @Published var reloadToken = UUID()

    init() {
        urlString = UserDefaults.standard.string(forKey: urlKey) ?? ""
    }

    var url: URL? {
        URL(string: urlString.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    func reload() {
        reloadToken = UUID()
    }
}

struct MirrorRootView: View {
    @StateObject private var settings = MirrorSettings()
    @State private var showingSettings = false
    @State private var draftURL = ""

    var body: some View {
        ZStack(alignment: .topTrailing) {
            if let url = settings.url {
                MirrorWebView(url: url, reloadToken: settings.reloadToken)
                    .ignoresSafeArea()
            } else {
                Color(red: 0.05, green: 0.07, blue: 0.10)
                    .ignoresSafeArea()
                VStack(spacing: 14) {
                    Text("Codex Mirror")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundColor(.white)
                    Text("Paste the Remote URL from Windows.")
                        .font(.system(size: 15))
                        .foregroundColor(.white.opacity(0.72))
                }
            }

            Button {
                draftURL = settings.urlString
                showingSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 42, height: 42)
                    .background(Color.black.opacity(0.50))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .padding(.top, 12)
            .padding(.trailing, 12)
        }
        .statusBarHidden(true)
        .onAppear {
            if settings.url == nil {
                draftURL = settings.urlString
                showingSettings = true
            }
        }
        .sheet(isPresented: $showingSettings) {
            NavigationView {
                Form {
                    Section {
                        TextField("https://example.trycloudflare.com/?pin=...", text: $draftURL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                            .keyboardType(.URL)
                    } header: {
                        Text("Mirror URL")
                    }

                    Section {
                        Button("Save and Reload") {
                            settings.urlString = draftURL
                            settings.reload()
                            showingSettings = false
                        }

                        Button("Reload Current Page") {
                            settings.reload()
                            showingSettings = false
                        }
                    }
                }
                .navigationTitle("Codex Mirror")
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

struct MirrorWebView: UIViewRepresentable {
    let url: URL
    let reloadToken: UUID

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 0.05, green: 0.07, blue: 0.10, alpha: 1.0)
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsBackForwardNavigationGestures = false
        webView.load(URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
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

        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
                webView.load(URLRequest(url: url))
            }
            return nil
        }
    }
}
