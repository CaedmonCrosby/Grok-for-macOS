import AppKit
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    @Published var showShareSheet = false
    @Published var shareLinkText = ""

    let webViewStore = WebViewStore()

    func openShareSheet() {
        let clip = NSPasteboard.general.string(forType: .string) ?? ""
        if GrokURL.parse(clip) != nil {
            shareLinkText = clip.trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            shareLinkText = ""
        }
        showShareSheet = true
    }
}
