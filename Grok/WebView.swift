import SwiftUI
import WebKit
import AppKit

final class WebViewStore: NSObject, ObservableObject, WKUIDelegate, WKNavigationDelegate, WKDownloadDelegate, NSWindowDelegate {
    let webView: WKWebView

    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var isLoading = false
    @Published var loadError: String?
    @Published var pageTitle = "Grok for macOS"
    @Published var downloadStatus: String?

    private static let safariUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"

    private var observations: [NSKeyValueObservation] = []
    private var lastRequestedURL: URL?
    private var popupWindows: [NSWindow] = []
    private var downloads: [ObjectIdentifier: WKDownload] = [:]
    private var downloadWindows: [ObjectIdentifier: NSWindow] = [:]
    private var downloadDestinations: [ObjectIdentifier: URL] = [:]
    private var downloadStagingURLs: [ObjectIdentifier: URL] = [:]

    override init() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.preferences.isElementFullscreenEnabled = true

        let view = WKWebView(frame: .zero, configuration: config)
        view.allowsBackForwardNavigationGestures = true
        // Look like Safari so sign-in pages do not refuse the window.
        view.customUserAgent = Self.safariUserAgent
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
        pageTitle = "Grok for macOS"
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
        guard webView === self.webView else { return }
        loadError = nil
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard webView === self.webView else { return }
        loadError = nil
    }

    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        guard webView === self.webView else { return }
        showLoadError(for: error)
    }

    func webView(
        _ webView: WKWebView,
        didFail navigation: WKNavigation!,
        withError error: Error
    ) {
        guard webView === self.webView else { return }
        showLoadError(for: error)
    }

    private func showLoadError(for error: Error) {
        let nsError = error as NSError
        guard nsError.code != NSURLErrorCancelled else { return }
        // A navigation that becomes a download reports "Frame load interrupted".
        guard !(nsError.domain == "WebKitErrorDomain" && nsError.code == 102) else { return }
        DispatchQueue.main.async {
            self.loadError = "Check your internet connection and try again."
        }
    }

    /// Keep Grok and sign-in navigations in this window; send other clicked links to the browser.
    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        if let url = navigationAction.request.url,
           let scheme = url.scheme?.lowercased(),
           scheme == "http" || scheme == "https" {
            let isMainFrame = navigationAction.targetFrame?.isMainFrame ?? true
            let clickedLink = navigationAction.navigationType == .linkActivated
            if clickedLink && isMainFrame && !GrokURL.isInAppWebURL(url) {
                openExternally(url)
                decisionHandler(.cancel)
                return
            }
            if webView === self.webView, navigationAction.targetFrame?.isMainFrame == true {
                lastRequestedURL = url
            }
        }

        if navigationAction.shouldPerformDownload {
            decisionHandler(.download)
            return
        }
        decisionHandler(.allow)
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationResponse: WKNavigationResponse,
        decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
    ) {
        let isAttachment = (navigationResponse.response as? HTTPURLResponse)?
            .value(forHTTPHeaderField: "Content-Disposition")?
            .localizedLowercase
            .contains("attachment") == true
        decisionHandler(isAttachment || !navigationResponse.canShowMIMEType ? .download : .allow)
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        beginTracking(download, from: webView)
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        beginTracking(download, from: webView)
    }

    private func beginTracking(_ download: WKDownload, from webView: WKWebView) {
        let identifier = ObjectIdentifier(download)
        downloads[identifier] = download
        if let window = webView.window {
            downloadWindows[identifier] = window
        }
        download.delegate = self
    }

    func download(
        _ download: WKDownload,
        decideDestinationUsing response: URLResponse,
        suggestedFilename: String,
        completionHandler: @escaping (URL?) -> Void
    ) {
        let panel = NSSavePanel()
        panel.canCreateDirectories = true
        panel.directoryURL = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
        let filename = URL(fileURLWithPath: suggestedFilename).lastPathComponent
        panel.nameFieldStringValue = filename.isEmpty ? "Download" : filename
        panel.prompt = "Save"

        let handleResponse: (NSApplication.ModalResponse) -> Void = { [weak self] result in
            guard let self else {
                completionHandler(nil)
                return
            }
            guard result == .OK, let destination = panel.url else {
                self.finishTracking(download)
                completionHandler(nil)
                return
            }

            // WebKit will not write to a path that already exists, including after Replace.
            let staging = Self.unusedDownloadURL(beside: destination)
            self.downloadStatus = "Downloading \(destination.lastPathComponent)…"
            self.downloadDestinations[ObjectIdentifier(download)] = destination
            self.downloadStagingURLs[ObjectIdentifier(download)] = staging
            completionHandler(staging)
        }

        if let window = downloadWindows[ObjectIdentifier(download)] {
            panel.beginSheetModal(for: window, completionHandler: handleResponse)
        } else {
            panel.begin(completionHandler: handleResponse)
        }
    }

    func downloadDidFinish(_ download: WKDownload) {
        let identifier = ObjectIdentifier(download)
        let filename = downloadDestinations[identifier]?.lastPathComponent ?? "file"
        do {
            try placeFinishedDownload(for: download)
            downloadStatus = "Saved \(filename)"
        } catch {
            removeStagingFile(for: download)
            downloadStatus = "Download failed: \(error.localizedDescription)"
        }
        finishTracking(download)
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        removeStagingFile(for: download)
        guard (error as NSError).code != NSURLErrorCancelled else {
            finishTracking(download)
            return
        }
        downloadStatus = "Download failed: \(error.localizedDescription)"
        finishTracking(download)
    }

    private func finishTracking(_ download: WKDownload) {
        let identifier = ObjectIdentifier(download)
        downloads.removeValue(forKey: identifier)
        downloadWindows.removeValue(forKey: identifier)
        downloadDestinations.removeValue(forKey: identifier)
        downloadStagingURLs.removeValue(forKey: identifier)
    }

    private static func unusedDownloadURL(beside destination: URL) -> URL {
        let directory = destination.deletingLastPathComponent()
        let name = destination.lastPathComponent
        var candidate: URL
        repeat {
            candidate = directory.appendingPathComponent(".\(name).download-\(UUID().uuidString)")
        } while FileManager.default.fileExists(atPath: candidate.path)
        return candidate
    }

    private func placeFinishedDownload(for download: WKDownload) throws {
        let identifier = ObjectIdentifier(download)
        guard let destination = downloadDestinations[identifier],
              let staging = downloadStagingURLs[identifier] else {
            return
        }
        if FileManager.default.fileExists(atPath: destination.path) {
            _ = try FileManager.default.replaceItemAt(destination, withItemAt: staging)
        } else {
            try FileManager.default.moveItem(at: staging, to: destination)
        }
    }

    private func removeStagingFile(for download: WKDownload) {
        guard let staging = downloadStagingURLs[ObjectIdentifier(download)] else { return }
        try? FileManager.default.removeItem(at: staging)
    }

    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if let url = navigationAction.request.url,
           navigationAction.navigationType == .linkActivated,
           let scheme = url.scheme?.lowercased(),
           scheme == "http" || scheme == "https",
           !GrokURL.isInAppWebURL(url) {
            openExternally(url)
            return nil
        }

        let width = windowFeatures.width?.doubleValue ?? 520
        let height = windowFeatures.height?.doubleValue ?? 680
        let popup = WKWebView(
            frame: NSRect(x: 0, y: 0, width: width, height: height),
            configuration: configuration
        )
        popup.customUserAgent = Self.safariUserAgent
        popup.allowsBackForwardNavigationGestures = true
        popup.navigationDelegate = self
        popup.uiDelegate = self

        let window = NSWindow(
            contentRect: popup.frame,
            styleMask: [.titled, .closable, .resizable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Sign in"
        window.contentView = popup
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        window.makeKeyAndOrderFront(nil)
        popupWindows.append(window)
        return popup
    }

    func webView(
        _ webView: WKWebView,
        runOpenPanelWith parameters: WKOpenPanelParameters,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping ([URL]?) -> Void
    ) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = parameters.allowsDirectories
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        panel.canCreateDirectories = false

        let finish: (NSApplication.ModalResponse) -> Void = { result in
            completionHandler(result == .OK ? panel.urls : nil)
        }
        if let window = webView.window {
            panel.beginSheetModal(for: window, completionHandler: finish)
        } else {
            panel.begin(completionHandler: finish)
        }
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (Bool) -> Void
    ) {
        let alert = NSAlert()
        alert.messageText = frame.request.url?.host ?? "Grok"
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")

        let finish: (NSApplication.ModalResponse) -> Void = { result in
            completionHandler(result == .alertFirstButtonReturn)
        }
        if let window = webView.window {
            alert.beginSheetModal(for: window, completionHandler: finish)
        } else {
            finish(alert.runModal())
        }
    }

    func webView(
        _ webView: WKWebView,
        requestMediaCapturePermissionFor origin: WKSecurityOrigin,
        initiatedByFrame frame: WKFrameInfo,
        type: WKMediaCaptureType,
        decisionHandler: @escaping (WKPermissionDecision) -> Void
    ) {
        let grokOrigin = origin.protocol == "https" && GrokURL.isGrokOwnedHost(origin.host)
        switch type {
        case .microphone:
            decisionHandler(grokOrigin ? .grant : .deny)
        case .camera, .cameraAndMicrophone:
            // Voice with Vision is documented for iOS and Android. The website's image
            // features upload files, so this app does not ask for the camera.
            decisionHandler(.deny)
        @unknown default:
            decisionHandler(.deny)
        }
    }

    func webViewDidClose(_ webView: WKWebView) {
        guard let window = popupWindows.first(where: { $0.contentView === webView }) else { return }
        window.close()
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        popupWindows.removeAll { $0 === window }
    }

    private func openExternally(_ url: URL) {
        if !NSWorkspace.shared.open(url) {
            NSLog("Could not open external URL host: %@", url.host ?? "(unknown)")
        }
    }
}

struct WebView: NSViewRepresentable {
    let store: WebViewStore

    func makeNSView(context: Context) -> WKWebView { store.webView }
    func updateNSView(_ nsView: WKWebView, context: Context) {}
}
