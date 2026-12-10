import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var model: AppModel
    private var store: WebViewStore { model.webViewStore }

    var body: some View {
        WebView(store: store)
            .ignoresSafeArea()
            .navigationTitle(store.pageTitle)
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
                    store.load(GrokURL.home)
                }
            }
    }
}
