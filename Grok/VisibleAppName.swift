import AppKit
import Foundation

/// Finder, the Dock, and permission prompts use the bundle filename.
/// The update zip stays Grok.app; the installed copy is renamed on launch.
/// Dock tiles also keep a stored label, so launch repairs pinned and recent items.
enum VisibleAppName {
    static let displayName = "Grok for macOS"
    private static let legacyBundleName = "Grok.app"
    private static let visibleBundleName = "Grok for macOS.app"

    /// Renames a Grok.app install and relaunches it. Returns true when this process should exit.
    @discardableResult
    static func relaunchIfBundleNameIsLegacy() -> Bool {
        let bundle = Bundle.main.bundleURL
        guard Bundle.main.bundleIdentifier == "com.caedmoncrosby.Grok" else { return false }
        guard let script = Bundle.main.url(forResource: "adopt-visible-app-name", withExtension: "sh") else {
            return false
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = [script.path, bundle.path]
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            return false
        }
        guard process.terminationStatus == 0 else { return false }

        let printed = String(data: output.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let adopted = URL(fileURLWithPath: printed)
        guard bundle.lastPathComponent == legacyBundleName else { return false }
        guard adopted.lastPathComponent == visibleBundleName,
              FileManager.default.fileExists(atPath: adopted.path) else {
            return false
        }

        let open = Process()
        open.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        open.arguments = [adopted.path]
        do {
            try open.run()
            open.waitUntilExit()
        } catch {
            return false
        }
        return open.terminationStatus == 0
    }
}
