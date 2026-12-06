import AppKit
import SwiftUI

@main
struct GrokApp: App {
    private static let feedbackURL = URL(string: "mailto:caedcros@gmail.com?subject=Feedback%20for%20Grok%20for%20macOS")!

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
            CommandGroup(after: .help) {
                Button("Send Feedback…") {
                    guard NSWorkspace.shared.open(Self.feedbackURL) else {
                        let alert = NSAlert()
                        alert.messageText = "Couldn't open your email app"
                        alert.informativeText = "Send feedback to caedcros@gmail.com."
                        alert.alertStyle = .warning
                        alert.addButton(withTitle: "OK")
                        alert.runModal()
                        return
                    }
                }
            }
        }
    }
}
