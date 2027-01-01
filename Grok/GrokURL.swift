import Foundation

enum GrokURL {
    private static let inAppHostRoots: Set<String> = [
        "grok.com",
        "x.ai",
        "spacexsi.com",
        "accounts.google.com",
        "accounts.youtube.com",
        "google.com",
        "gstatic.com",
        "apple.com",
        "github.com",
        "login.microsoftonline.com",
        "login.live.com",
        "account.live.com",
        "recaptcha.net",
        "hcaptcha.com",
        "challenges.cloudflare.com",
        "x.com",
        "twitter.com"
    ]

    private static let allowedHosts: Set<String> = [
        "grok.com",
        "www.grok.com",
        "grok.x.ai",
        "www.grok.x.ai",
        "share.x.ai"
    ]

    static let home = URL(string: "https://grok.com")!

    private static let grokOwnedHostRoots: Set<String> = [
        "grok.com",
        "grok.x.ai"
    ]

    /// Grok's own sites, not the sign-in pages that also stay in the app.
    static func isGrokOwnedHost(_ host: String) -> Bool {
        let host = host.lowercased()
        return grokOwnedHostRoots.contains { host == $0 || host.hasSuffix(".\($0)") }
    }

    static func isInAppWebURL(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = url.host?.lowercased() else {
            return false
        }

        return inAppHostRoots.contains { host == $0 || host.hasSuffix(".\($0)") }
    }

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

        if let port = components.port, port != 80, port != 443 {
            return nil
        }

        components.scheme = "https"
        components.host = host
        components.port = nil
        components.user = nil
        components.password = nil
        components.fragment = nil

        let path = components.path
        if path.contains("..") || path.contains("//") {
            return nil
        }

        if host == "share.x.ai" {
            guard path != "/", !path.isEmpty else { return nil }
            let slug = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            guard !slug.isEmpty, !slug.contains("/") else { return nil }
            return components.url
        }

        let lower = path.lowercased()
        guard lower.hasPrefix("/share/") else { return nil }
        let slug = lower.dropFirst("/share/".count)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !slug.isEmpty, !slug.contains("/") else { return nil }
        return components.url
    }
}
