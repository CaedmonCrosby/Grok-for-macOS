import AppKit
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    @Published var showShareSheet = false
    @Published var shareLinkText = ""

    private var keyMonitor: Any?

    func openShareSheet() {
        let clip = NSPasteboard.general.string(forType: .string) ?? ""
        if GrokShareURL.parse(clip) != nil {
            shareLinkText = clip.trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            shareLinkText = ""
        }
        showShareSheet = true
    }

    func installKeyMonitorIfNeeded() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            let key = event.charactersIgnoringModifiers?.lowercased()
            if flags.contains(.control), !flags.contains(.command), key == "k" {
                Task { @MainActor in
                    self?.openShareSheet()
                }
                return nil
            }
            return event
        }
    }
}
