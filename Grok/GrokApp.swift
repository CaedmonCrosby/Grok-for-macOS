import AppKit
import SwiftUI

@main
struct GrokApp: App {
    @Environment(\.openWindow) private var openWindow
    private static let feedbackURL = URL(string: "mailto:caedcros@gmail.com?subject=Feedback%20for%20Grok%20for%20macOS")!

    init() {
        if VisibleAppName.relaunchIfBundleNameIsLegacy() {
            exit(0)
        }
        CloseWindowShortcut.install()
        AutoUpdater.checkSoonAfterLaunch()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 900, minHeight: 600)
        }
        .defaultSize(width: 1180, height: 780)
        .commands {
            CommandGroup(after: .appInfo) {
                Button("What’s New…") {
                    openWindow(id: "whats-new")
                }
                Button("Check for Updates…") {
                    Task {
                        await AutoUpdater.checkNow()
                    }
                }
            }
            CommandGroup(after: .newItem) {
                Button("Open Share Link…") {
                    GrokWindowRegistry.modelForCommands()?.openShareSheet()
                }
                .keyboardShortcut("k", modifiers: [.command, .shift])
            }
            CommandMenu("Navigate") {
                Button("Back") {
                    GrokWindowRegistry.modelForCommands()?.webViewStore.goBack()
                }
                .keyboardShortcut(.leftArrow, modifiers: .command)

                Button("Forward") {
                    GrokWindowRegistry.modelForCommands()?.webViewStore.goForward()
                }
                .keyboardShortcut(.rightArrow, modifiers: .command)

                Button("Reload") {
                    GrokWindowRegistry.modelForCommands()?.webViewStore.reload()
                }
                .keyboardShortcut("r", modifiers: .command)
            }
            CommandGroup(after: .help) {
                Button("What’s New…") {
                    openWindow(id: "whats-new")
                }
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

        Window("What’s New", id: "whats-new") {
            WhatsNewView()
        }
        .defaultSize(width: 560, height: 640)
    }
}

/// WKWebView can swallow Command+W; close the key window ourselves.
private enum CloseWindowShortcut {
    private static var installed = false

    static func install() {
        guard !installed else { return }
        installed = true
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            guard flags == .command,
                  event.charactersIgnoringModifiers?.lowercased() == "w" else {
                return event
            }
            NSApp.keyWindow?.performClose(nil)
            return nil
        }
    }
}
