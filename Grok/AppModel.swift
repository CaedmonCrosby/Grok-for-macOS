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

/// Each Grok window owns its own page. Menu commands talk to the focused window.
@MainActor
enum GrokWindowRegistry {
    private struct Entry {
        weak var window: NSWindow?
        weak var model: AppModel?
    }

    private static var entries: [ObjectIdentifier: Entry] = [:]
    private static weak var lastCommandModel: AppModel?

    static func register(model: AppModel, window: NSWindow) {
        entries[ObjectIdentifier(model)] = Entry(window: window, model: model)
        if window.isKeyWindow {
            lastCommandModel = model
        }
    }

    static func unregister(model: AppModel) {
        entries.removeValue(forKey: ObjectIdentifier(model))
        if lastCommandModel === model {
            lastCommandModel = nil
        }
    }

    static func modelForCommands() -> AppModel? {
        if let model = model(containing: NSApp.keyWindow) {
            lastCommandModel = model
            return model
        }
        if let lastCommandModel, entries[ObjectIdentifier(lastCommandModel)]?.model != nil {
            return lastCommandModel
        }
        if let model = model(containing: NSApp.mainWindow) {
            return model
        }
        return entries.values.compactMap(\.model).first { model in
            entries[ObjectIdentifier(model)]?.window?.isVisible == true
        }
    }

    private static func model(containing window: NSWindow?) -> AppModel? {
        var current = window
        while let candidate = current {
            if let match = entries.values.first(where: { $0.window === candidate })?.model {
                return match
            }
            current = candidate.sheetParent ?? candidate.parent
        }
        return nil
    }
}
