import Foundation

enum GrokShareURL {
    private static let allowedHosts: Set<String> = [
        "grok.com",
        "www.grok.com",
        "grok.x.ai",
        "www.grok.x.ai",
        "share.x.ai"
    ]

    static let home = URL(string: "https://grok.com")!

    /// Allowed: grok.com/share/…, grok.x.ai/share/…, or legacy share.x.ai/…
    static func parse(_ raw: String) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let withScheme: String
        if let scheme = URL(string: trimmed)?.scheme?.lowercased(),
           scheme == "http" || scheme == "https" {
            withScheme = trimmed
        } else if trimmed.contains("://") {
            return nil
        } else {
            withScheme = "https://\(trimmed)"
        }

        guard var components = URLComponents(string: withScheme),
              let host = components.host?.lowercased(),
              allowedHosts.contains(host) else {
            return nil
        }

        components.scheme = "https"
        components.host = host
        components.fragment = nil

        let path = components.path
        if host == "share.x.ai" {
            guard path != "/", !path.isEmpty else { return nil }
            return components.url
        }

        let lower = path.lowercased()
        guard lower.hasPrefix("/share/") else { return nil }
        let slug = lower.dropFirst("/share/".count)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !slug.isEmpty else { return nil }
        return components.url
    }
}
