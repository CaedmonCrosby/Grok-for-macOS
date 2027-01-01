import AppKit
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        GrokWebContent(model: model, store: model.webViewStore)
    }
}

private struct GrokWebContent: View {
    @ObservedObject var model: AppModel
    @ObservedObject var store: WebViewStore

    var body: some View {
        WebView(store: store)
            .ignoresSafeArea()
            .navigationTitle(store.pageTitle)
            .background(WindowTitleBridge(title: store.pageTitle))
            .overlay {
                if let loadError = store.loadError {
                    ContentUnavailableView {
                        Label("Couldn't Load Grok", systemImage: "wifi.exclamationmark")
                    } description: {
                        Text(loadError)
                    } actions: {
                        Button("Try Again") {
                            store.retry()
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.background)
                }
            }
            .overlay(alignment: .top) {
                if store.isLoading {
                    ProgressView()
                        .controlSize(.small)
                        .padding(8)
                }
            }
            .overlay(alignment: .bottom) {
                if let downloadStatus = store.downloadStatus {
                    HStack(spacing: 10) {
                        if downloadStatus.hasPrefix("Downloading ") {
                            ProgressView()
                                .controlSize(.small)
                        }
                        Text(downloadStatus)
                            .lineLimit(2)
                        Button {
                            store.downloadStatus = nil
                        } label: {
                            Image(systemName: "xmark")
                                .font(.caption.weight(.semibold))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Dismiss download status")
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.regularMaterial, in: Capsule())
                    .padding()
                }
            }
            .sheet(isPresented: $model.showShareSheet) {
                ShareLinkSheet(
                    text: $model.shareLinkText,
                    onOpen: { url in
                        guard GrokURL.parse(url.absoluteString) != nil else { return }
                        model.showShareSheet = false
                        store.load(url)
                    },
                    onCancel: {
                        model.showShareSheet = false
                    }
                )
            }
            .onAppear {
                if store.webView.url == nil {
                    store.load(GrokURL.home)
                }
            }
    }
}

private struct WindowTitleBridge: NSViewRepresentable {
    let title: String

    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        view.isHidden = true
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            nsView.window?.title = title
        }
    }
}
