import AppKit
import Foundation

/// Checks GitHub Releases and replaces this app from Grok.app.zip.
enum AutoUpdater {
    private static let repoAPI = URL(string: "https://api.github.com/repos/CaedmonCrosby/Grok-for-macOS/releases/latest")!
    private static let userAgent = "Grok-Updater"
    private static let lastCheckKey = "AutoUpdater.lastCheck"
    private static let checkInterval: TimeInterval = 7 * 24 * 60 * 60

    static func checkSoonAfterLaunch() {
        Task {
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            await checkAndOfferUpdate()
        }
    }

    @MainActor
    private static func checkAndOfferUpdate() async {
        guard let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else {
            return
        }

        let defaults = UserDefaults.standard
        let now = Date()
        if !current.hasPrefix("0."),
           let lastCheck = defaults.object(forKey: lastCheckKey) as? Date,
           now.timeIntervalSince(lastCheck) < checkInterval {
            return
        }
        defaults.set(now, forKey: lastCheckKey)

        guard let release = try? await fetchLatestRelease() else { return }

        let remote = release.tagName.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
        guard isNewer(remote, than: current) else { return }
        guard let asset = release.assets.first(where: { $0.name == "Grok.app.zip" }) else { return }

        let alert = NSAlert()
        alert.messageText = "Update Grok for macOS?"
        alert.informativeText = "Version \(remote) is ready. Grok for macOS will close, update, and reopen."
        alert.alertStyle = .informational
        alert.addButton(withTitle: "Update")
        alert.addButton(withTitle: "Later")
        guard alert.runModal() == .alertFirstButtonReturn else { return }

        do {
            try await downloadAndInstall(asset: asset)
        } catch {
            let fail = NSAlert()
            fail.messageText = "Update failed"
            fail.informativeText = error.localizedDescription
            fail.alertStyle = .warning
            fail.addButton(withTitle: "OK")
            fail.runModal()
        }
    }

    private static func fetchLatestRelease() async throws -> GitHubRelease {
        var request = URLRequest(url: repoAPI)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 20
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw UpdateError.message("Could not reach GitHub Releases.")
        }
        return try JSONDecoder().decode(GitHubRelease.self, from: data)
    }

    @MainActor
    private static func downloadAndInstall(asset: GitHubAsset) async throws {
        let work = FileManager.default.temporaryDirectory.appendingPathComponent("GrokUpdate-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)

        let archiveURL = work.appendingPathComponent(asset.name)
        var request = URLRequest(url: asset.browserDownloadURL)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        let (temp, _) = try await URLSession.shared.download(for: request)
        try? FileManager.default.removeItem(at: archiveURL)
        try FileManager.default.moveItem(at: temp, to: archiveURL)

        let unzipDir = work.appendingPathComponent("unzipped", isDirectory: true)
        try FileManager.default.createDirectory(at: unzipDir, withIntermediateDirectories: true)
        try run("/usr/bin/ditto", args: ["-x", "-k", archiveURL.path, unzipDir.path])
        guard let newApp = findApp(in: unzipDir) else {
            throw UpdateError.message("The update zip did not contain Grok.app.")
        }

        guard let bundledApply = Bundle.main.url(forResource: "apply-app", withExtension: "sh") else {
            throw UpdateError.message("Missing apply-app.sh inside the app bundle.")
        }
        let applyCopy = work.appendingPathComponent("apply-app.sh")
        try FileManager.default.copyItem(at: bundledApply, to: applyCopy)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: applyCopy.path)

        let dest = Bundle.main.bundleURL.path
        let helper = work.appendingPathComponent("wait-and-apply.sh")
        let script = """
        #!/bin/bash
        set -euo pipefail
        while pgrep -x Grok >/dev/null 2>&1; do sleep 0.4; done
        sleep 0.6
        \(shellQuote(applyCopy.path)) \(shellQuote(newApp.path)) \(shellQuote(dest)) --open
        """
        try script.write(to: helper, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: helper.path)

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = [helper.path]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        NSApp.terminate(nil)
    }

    private static func findApp(in directory: URL) -> URL? {
        let fm = FileManager.default
        guard let kids = try? fm.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) else {
            return nil
        }
        if let direct = kids.first(where: { $0.lastPathComponent == "Grok.app" }) {
            return direct
        }
        for kid in kids where kid.hasDirectoryPath {
            if let nested = findApp(in: kid) { return nested }
        }
        return nil
    }

    private static func run(_ launchPath: String, args: [String]) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: launchPath)
        process.arguments = args
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        if process.terminationStatus != 0 {
            throw UpdateError.message("Command failed: \(launchPath)")
        }
    }

    private static func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    static func isNewer(_ remote: String, than local: String) -> Bool {
        let r = remote.split(separator: ".").compactMap { Int($0) }
        let l = local.split(separator: ".").compactMap { Int($0) }
        let count = max(r.count, l.count)
        for i in 0..<count {
            let rv = i < r.count ? r[i] : 0
            let lv = i < l.count ? l[i] : 0
            if rv != lv { return rv > lv }
        }
        return false
    }
}

private struct GitHubRelease: Decodable {
    let tagName: String
    let assets: [GitHubAsset]

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case assets
    }
}

private struct GitHubAsset: Decodable {
    let name: String
    let browserDownloadURL: URL

    enum CodingKeys: String, CodingKey {
        case name
        case browserDownloadURL = "browser_download_url"
    }
}

private enum UpdateError: LocalizedError {
    case message(String)
    var errorDescription: String? {
        switch self {
        case .message(let text): return text
        }
    }
}
