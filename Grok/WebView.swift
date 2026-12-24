import SwiftUI
import WebKit
import AppKit

final class WebViewStore: NSObject, ObservableObject, WKUIDelegate, WKNavigationDelegate {
    let webView: WKWebView

    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var isLoading = false
    @Published var loadError: String?
    @Published var pageTitle = "Grok"

    private var observations: [NSKeyValueObservation] = []
    private var lastRequestedURL: URL?

    override init() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.preferences.isElementFullscreenEnabled = true

        let view = WKWebView(frame: .zero, configuration: config)
        view.allowsBackForwardNavigationGestures = true
        // Look like Safari so sign-in pages do not refuse the window.
        view.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"
        self.webView = view
        super.init()
        view.uiDelegate = self
        view.navigationDelegate = self

        observations = [
            view.observe(\.canGoBack, options: [.initial, .new]) { [weak self] webView, _ in
                DispatchQueue.main.async { self?.canGoBack = webView.canGoBack }
            },
            view.observe(\.canGoForward, options: [.initial, .new]) { [weak self] webView, _ in
                DispatchQueue.main.async { self?.canGoForward = webView.canGoForward }
            },
            view.observe(\.isLoading, options: [.initial, .new]) { [weak self] webView, _ in
                DispatchQueue.main.async { self?.isLoading = webView.isLoading }
            },
            view.observe(\.title, options: [.initial, .new]) { [weak self] _, _ in
                DispatchQueue.main.async { self?.refreshPageTitle() }
            },
            view.observe(\.url, options: [.initial, .new]) { [weak self] _, _ in
                DispatchQueue.main.async { self?.refreshPageTitle() }
            }
        ]
    }

    private func refreshPageTitle() {
        let title = webView.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !title.isEmpty {
            pageTitle = title
            return
        }
        if let host = webView.url?.host, !host.isEmpty {
            pageTitle = host
            return
        }
        pageTitle = "Grok"
    }

    deinit {
        observations.forEach { $0.invalidate() }
    }

    func load(_ url: URL) {
        lastRequestedURL = url
        loadError = nil
        webView.load(URLRequest(url: url))
    }

    func goBack() { webView.goBack() }
    func goForward() { webView.goForward() }
    func reload() { webView.reload() }
    func retry() {
        if let lastRequestedURL {
            load(lastRequestedURL)
        } else {
            webView.reload()
        }
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        loadError = nil
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        loadError = nil
    }

    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        showLoadError(for: error)
    }

    func webView(
        _ webView: WKWebView,
        didFail navigation: WKNavigation!,
        withError error: Error
    ) {
        showLoadError(for: error)
    }

    private func showLoadError(for error: Error) {
        guard (error as NSError).code != NSURLErrorCancelled else { return }
        DispatchQueue.main.async {
            self.loadError = "Check your internet connection and try again."
        }
    }

    /// Keep Grok and sign-in navigations in this window; send other sites to the browser.
    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        if let url = navigationAction.request.url,
           let scheme = url.scheme?.lowercased(),
           scheme == "http" || scheme == "https" {
            guard GrokURL.isInAppWebURL(url) else {
                if !NSWorkspace.shared.open(url) {
                    NSLog("Could not open external URL host: %@", url.host ?? "(unknown)")
                }
                decisionHandler(.cancel)
                return
            }
            lastRequestedURL = url
        }
        decisionHandler(.allow)
    }

    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if let url = navigationAction.request.url {
            webView.load(URLRequest(url: url))
        }
        return nil
    }
}

struct WebView: NSViewRepresentable {
    let store: WebViewStore

    func makeNSView(context: Context) -> WKWebView { store.webView }
    func updateNSView(_ nsView: WKWebView, context: Context) {}
}
