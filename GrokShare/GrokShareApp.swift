import SwiftUI

@main
struct GrokShareApp: App {
    @StateObject private var model = AppModel()

    init() {
        AutoUpdater.checkSoonAfterLaunch()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
                .frame(minWidth: 900, minHeight: 600)
                .onAppear { model.installKeyMonitorIfNeeded() }
        }
        .defaultSize(width: 1180, height: 780)
        .commands {
            CommandGroup(after: .newItem) {
                Button("Open Share Link…") {
                    model.openShareSheet()
                }
            }
        }
    }
}
