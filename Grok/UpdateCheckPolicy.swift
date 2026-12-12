import Foundation

enum UpdateCheckPolicy {
    static let interval: TimeInterval = 7 * 24 * 60 * 60

    static func shouldCheckAutomatically(
        installedVersion: String,
        lastCheck: Date?,
        now: Date
    ) -> Bool {
        if installedVersion.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .hasPrefix("0.") {
            return true
        }
        guard let lastCheck else { return true }
        return now.timeIntervalSince(lastCheck) >= interval
    }
}
