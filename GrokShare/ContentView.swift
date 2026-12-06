import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var model: AppModel
    @StateObject private var store = WebViewStore()

    var body: some View {
        WebView(store: store)
            .ignoresSafeArea()
            .navigationTitle(store.pageTitle)
            .toolbar {
                ToolbarItemGroup(placement: .navigation) {
                    Button {
                        store.goBack()
                    } label: {
                        Label("Back", systemImage: "chevron.backward")
                    }
                    .disabled(!store.canGoBack)
                    .help("Back")

                    Button {
                        store.goForward()
                    } label: {
                        Label("Forward", systemImage: "chevron.forward")
                    }
                    .disabled(!store.canGoForward)
                    .help("Forward")

                    Button {
                        store.reload()
                    } label: {
                        Label("Reload", systemImage: "arrow.clockwise")
                    }
                    .help("Reload")
                }

                ToolbarItem(placement: .primaryAction) {
                    Button {
                        model.openShareSheet()
                    } label: {
                        Label("Paste Share Link", systemImage: "link.badge.plus")
                    }
                    .help("Paste a Grok share link (Control+K)")
                }
            }
            .overlay(alignment: .top) {
                if store.isLoading {
                    ProgressView()
                        .controlSize(.small)
                        .padding(8)
                }
            }
            .sheet(isPresented: $model.showShareSheet) {
                ShareLinkSheet(
                    text: $model.shareLinkText,
                    onOpen: { url in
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
                    store.load(GrokShareURL.home)
                }
            }
    }
}
