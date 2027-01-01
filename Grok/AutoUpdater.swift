import AppKit
import Foundation
import OSLog

/// Checks GitHub Releases and replaces this app from a signed Grok.app.zip.
enum AutoUpdater {
    private static let repoAPI = URL(string: "https://api.github.com/repos/CaedmonCrosby/Grok-for-macOS/releases/latest")!
    private static let userAgent = "Grok-Updater"
    private static let lastCheckKey = "AutoUpdater.lastCheck"
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Grok",
        category: "AutoUpdater"
    )

    static func checkSoonAfterLaunch() {
        Task {
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            await checkAndOfferUpdate(isManual: false)
        }
    }

    @MainActor
    static func checkNow() async {
        await checkAndOfferUpdate(isManual: true)
    }

    @MainActor
    private static func checkAndOfferUpdate(isManual: Bool) async {
        guard let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else {
            let error = UpdateError.message("The installed app version could not be determined.")
            if isManual {
                await showCheckFailure(error)
            } else {
                logger.error("Automatic update check failed: \(error.localizedDescription, privacy: .public)")
            }
            return
        }

        let defaults = UserDefaults.standard
        let now = Date()
        if !isManual,
           !UpdateCheckPolicy.shouldCheckAutomatically(
                installedVersion: current,
                lastCheck: defaults.object(forKey: lastCheckKey) as? Date,
                now: now
           ) {
            return
        }

        let release: GitHubRelease
        do {
            release = try await fetchLatestRelease()
        } catch {
            logger.error("Update check failed: \(error.localizedDescription, privacy: .public)")
            if isManual {
                await showCheckFailure(error)
            }
            return
        }
        defaults.set(now, forKey: lastCheckKey)

        let remote = release.tagName.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
        guard VersionComparator.isNewer(remote, than: current) else {
            if isManual {
                let alert = NSAlert()
                alert.messageText = "No Update Available"
                alert.informativeText = "Installed version: \(current)\nLatest release: \(remote)"
                alert.alertStyle = .informational
                alert.addButton(withTitle: "OK")
                alert.runModal()
            }
            return
        }
        guard let asset = release.assets.first(where: { $0.name == UpdateSignature.archiveAssetName }) else {
            let error = UpdateError.message("The latest release does not include the Grok.app.zip update.")
            logger.error("Update check failed: \(error.localizedDescription, privacy: .public)")
            if isManual {
                await showCheckFailure(error)
            }
            return
        }
        guard let signatureAsset = release.assets.first(where: { $0.name == UpdateSignature.signatureAssetName }) else {
            let error = UpdateSignature.Failure.missingSignature
            logger.error("Update check failed: \(error.localizedDescription, privacy: .public)")
            if isManual {
                await showCheckFailure(error)
            }
            return
        }

        let alert = NSAlert()
        alert.messageText = "Update Grok for macOS?"
        alert.informativeText = "Version \(remote) is ready. Grok for macOS will close, update, and reopen."
        alert.alertStyle = .informational
        alert.addButton(withTitle: "Update")
        alert.addButton(withTitle: "Later")
        guard alert.runModal() == .alertFirstButtonReturn else { return }

        do {
            try await downloadAndInstall(asset: asset, signatureAsset: signatureAsset)
        } catch {
            let fail = NSAlert()
            fail.messageText = "Update failed"
            fail.informativeText = error.localizedDescription
            fail.alertStyle = .warning
            fail.addButton(withTitle: "OK")
            fail.runModal()
        }
    }

    @MainActor
    private static func showCheckFailure(_ error: Error) async {
        let alert = NSAlert()
        alert.messageText = "Couldn't Check for Updates"
        if error is UpdateSignature.Failure {
            alert.informativeText = error.localizedDescription
        } else {
            alert.informativeText = "\(error.localizedDescription)\n\nCheck your internet connection and try again."
        }
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Retry")
        alert.addButton(withTitle: "Cancel")
        if alert.runModal() == .alertFirstButtonReturn {
            await checkAndOfferUpdate(isManual: true)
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
    private static func downloadAndInstall(asset: GitHubAsset, signatureAsset: GitHubAsset) async throws {
        let work = FileManager.default.temporaryDirectory.appendingPathComponent("GrokUpdate-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)

        let archiveURL = work.appendingPathComponent(asset.name)
        try await download(asset.browserDownloadURL, to: archiveURL)
        let signatureURL = work.appendingPathComponent(signatureAsset.name)
        try await download(signatureAsset.browserDownloadURL, to: signatureURL)

        let archive = try Data(contentsOf: archiveURL)
        let signatureText = try String(contentsOf: signatureURL, encoding: .utf8)
        try UpdateSignature.verify(
            archive: archive,
            signatureText: signatureText,
            publicKeyText: try loadPublicKeyText()
        )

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
        do {
            try run("/bin/bash", args: [applyCopy.path, "--stage", newApp.path, dest])
        } catch {
            throw UpdateError.message("The update could not be copied into place. The current app was left unchanged.")
        }

        let pid = ProcessInfo.processInfo.processIdentifier
        let helper = work.appendingPathComponent("wait-and-apply.sh")
        let logFile = work.appendingPathComponent("apply.log")
        let previous = dest + ".previous"
        let script = """
        #!/bin/bash
        set -u
        while /bin/kill -0 \(pid) >/dev/null 2>&1; do sleep 0.4; done
        sleep 0.6
        if \(shellQuote(applyCopy.path)) --finish \(shellQuote(dest)) --open >>\(shellQuote(logFile.path)) 2>&1; then
          exit 0
        fi
        if [[ ! -e \(shellQuote(dest)) && -e \(shellQuote(previous)) ]]; then
          /bin/mv \(shellQuote(previous)) \(shellQuote(dest)) || true
        fi
        /usr/bin/osascript -e 'display alert "Update failed" message "The new copy could not be put in place. The previous Grok for macOS app was left installed." as warning' >/dev/null 2>&1 || true
        if [[ -d \(shellQuote(dest)) ]]; then
          /usr/bin/open \(shellQuote(dest)) || true
        fi
        exit 1
        """
        try script.write(to: helper, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: helper.path)

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = [helper.path]
        FileManager.default.createFile(atPath: logFile.path, contents: nil)
        let logHandle = try FileHandle(forWritingTo: logFile)
        process.standardOutput = logHandle
        process.standardError = logHandle
        do {
            try process.run()
        } catch {
            try? FileManager.default.removeItem(atPath: dest + ".incoming")
            throw UpdateError.message("The update could not start. The current app was left unchanged.")
        }
        NSApp.terminate(nil)
    }

    private static func loadPublicKeyText() throws -> String {
        guard let url = Bundle.main.url(
            forResource: UpdateSignature.publicKeyResourceName,
            withExtension: UpdateSignature.publicKeyResourceExtension
        ) else {
            throw UpdateSignature.Failure.missingPublicKey
        }
        return try String(contentsOf: url, encoding: .utf8)
    }

    private static func download(_ url: URL, to destination: URL) async throws {
        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        let (temp, response) = try await URLSession.shared.download(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw UpdateError.message("The update download failed.")
        }
        try? FileManager.default.removeItem(at: destination)
        try FileManager.default.moveItem(at: temp, to: destination)
    }

    private static func findApp(in directory: URL) -> URL? {
        let fm = FileManager.default
        guard let kids = try? fm.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) else {
            return nil
        }
        if let direct = kids.first(where: {
            $0.lastPathComponent == "Grok.app" || $0.lastPathComponent == "Grok for macOS.app"
        }) {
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
