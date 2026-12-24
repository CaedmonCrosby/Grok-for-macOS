import Foundation

struct ChangelogRelease: Equatable, Identifiable {
    let version: String
    let changes: [String]

    var id: String { version }
}

enum ChangelogParser {
    static func parse(_ markdown: String) -> [ChangelogRelease] {
        var releases: [ChangelogRelease] = []
        var currentVersion: String?
        var currentChanges: [String] = []

        for rawLine in markdown.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("## ") {
                let version = String(line.dropFirst(3)).trimmingCharacters(in: .whitespaces)
                if let currentVersion {
                    releases.append(ChangelogRelease(version: currentVersion, changes: currentChanges))
                }
                currentVersion = version.isEmpty ? nil : version
                currentChanges = []
            } else if line.hasPrefix("#") {
                if let currentVersion {
                    releases.append(ChangelogRelease(version: currentVersion, changes: currentChanges))
                }
                currentVersion = nil
                currentChanges = []
            } else if currentVersion != nil, line.hasPrefix("- ") {
                let change = String(line.dropFirst(2)).trimmingCharacters(in: .whitespaces)
                if !change.isEmpty {
                    currentChanges.append(change)
                }
            }
        }

        if let currentVersion {
            releases.append(ChangelogRelease(version: currentVersion, changes: currentChanges))
        }
        return releases
    }
}
