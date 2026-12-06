import SwiftUI

@main
struct GrokShareApp: App {
    init() {
        QuarantineCleanup.clearIfNeeded()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 900, minHeight: 600)
        }
        .defaultSize(width: 1180, height: 780)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandMenu("Share") {
                Button("Open Share Link…") {
                    NotificationCenter.default.post(name: .openGrokShareLink, object: nil)
                }
                .keyboardShortcut("k", modifiers: .control)
            }
        }
    }
}

extension Notification.Name {
    static let openGrokShareLink = Notification.Name("openGrokShareLink")
}
