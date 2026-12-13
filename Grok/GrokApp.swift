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
        }
        .defaultSize(width: 1180, height: 780)
        .commands {
            CommandGroup(after: .appInfo) {
                Button("Check for Updates…") {
                    Task {
                        await AutoUpdater.checkNow()
                    }
                }
            }
            CommandGroup(after: .newItem) {
                Button("Open Share Link…") {
                    model.openShareSheet()
                }
                .keyboardShortcut("k", modifiers: [.command, .shift])
            }
            CommandMenu("Navigate") {
                Button("Back") {
                    model.webViewStore.goBack()
                }
                .keyboardShortcut(.leftArrow, modifiers: .command)

                Button("Forward") {
                    model.webViewStore.goForward()
                }
                .keyboardShortcut(.rightArrow, modifiers: .command)

                Button("Reload") {
                    model.webViewStore.reload()
                }
                .keyboardShortcut("r", modifiers: .command)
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
