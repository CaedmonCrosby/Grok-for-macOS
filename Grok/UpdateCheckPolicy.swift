import Foundation

enum UpdateCheckPolicy {
    static let interval: TimeInterval = 7 * 24 * 60 * 60

    static func shouldCheckAutomatically(lastCheck: Date?, now: Date) -> Bool {
        guard let lastCheck else { return true }
        return now.timeIntervalSince(lastCheck) >= interval
    }
}
