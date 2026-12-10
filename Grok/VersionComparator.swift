import Foundation

enum VersionComparator {
    static func isNewer(_ remote: String, than local: String) -> Bool {
        guard let remoteComponents = components(from: remote),
              let localComponents = components(from: local) else {
            return false
        }

        let count = max(remoteComponents.count, localComponents.count)
        for index in 0..<count {
            let remoteValue = index < remoteComponents.count ? remoteComponents[index] : 0
            let localValue = index < localComponents.count ? localComponents[index] : 0
            if remoteValue != localValue {
                return remoteValue > localValue
            }
        }
        return false
    }

    private static func components(from version: String) -> [Int]? {
        let normalized = version.trimmingCharacters(in: .whitespacesAndNewlines)
            .drop(while: { $0 == "v" || $0 == "V" })
        let parts = normalized.split(separator: ".", omittingEmptySubsequences: false)
        guard !parts.isEmpty else { return nil }
        let values = parts.compactMap { Int($0) }
        return values.count == parts.count ? values : nil
    }
}
