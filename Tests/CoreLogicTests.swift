import Foundation

@main
enum CoreLogicTests {
    static func main() {
        testShareLinkParsing()
        testInAppWebURLPolicy()
        testGrokOwnedHostPolicy()
        testChangelogParsing()
        testVersionComparison()
        testUpdateCheckPolicy()
        testUpdateSignatureParsing()
        print("Core logic tests passed.")
    }

    private static func testShareLinkParsing() {
        expect(
            GrokURL.parse("  https://grok.com/share/Conversation123#details  ")?.absoluteString
                == "https://grok.com/share/Conversation123",
            "HTTPS Grok share links should be normalized and lose fragments"
        )
        expect(
            GrokURL.parse("grok.x.ai/share/Conversation123")?.host == "grok.x.ai",
            "Grok subdomain share links should be accepted without a scheme"
        )
        expect(
            GrokURL.parse("https://share.x.ai/Conversation123")?.host == "share.x.ai",
            "Legacy share links should be accepted"
        )
        expect(GrokURL.parse("https://grok.com/") == nil, "Grok home is not a share link")
        expect(GrokURL.parse("https://example.com/share/abc") == nil, "Unknown hosts must be rejected")
        expect(GrokURL.parse("javascript:alert(1)") == nil, "Non-HTTP schemes must be rejected")
        expect(GrokURL.parse("https://grok.com/share/") == nil, "Empty share slugs must be rejected")
        expect(GrokURL.parse("https://grok.com/chat/abc") == nil, "Non-share Grok paths must be rejected")
        expect(GrokURL.parse("https://example.com/") == nil, "Arbitrary websites must be rejected")
        expect(
            GrokURL.parse("https://user:pass@grok.com/share/abc")?.absoluteString
                == "https://grok.com/share/abc",
            "Share links must drop credentials"
        )
        expect(GrokURL.parse("https://grok.com:8080/share/abc") == nil, "Non-default ports must be rejected")
        expect(GrokURL.parse("https://grok.com/share/abc/extra") == nil, "Share slugs must be a single path segment")
        expect(GrokURL.parse("https://share.x.ai/a/b") == nil, "Legacy share links must be a single path segment")
    }

    private static func testInAppWebURLPolicy() {
        expect(GrokURL.isInAppWebURL(URL(string: "https://grok.com/chat")!), "Grok should stay in-app")
        expect(GrokURL.isInAppWebURL(URL(string: "https://grok.x.ai/chat")!), "x.ai subdomains should stay in-app")
        expect(GrokURL.isInAppWebURL(URL(string: "https://spacexsi.com/login")!), "SpaceXSI should stay in-app")
        expect(GrokURL.isInAppWebURL(URL(string: "https://accounts.google.com/")!), "Google sign-in should stay in-app")
        expect(GrokURL.isInAppWebURL(URL(string: "https://accounts.youtube.com/")!), "Google sign-in follow-up should stay in-app")
        expect(GrokURL.isInAppWebURL(URL(string: "https://idmsa.apple.com/")!), "Apple sign-in follow-up should stay in-app")
        expect(GrokURL.isInAppWebURL(URL(string: "https://github.com/login")!), "GitHub sign-in should stay in-app")
        expect(!GrokURL.isInAppWebURL(URL(string: "https://example.com/")!), "Other sites should open externally")
        expect(!GrokURL.isInAppWebURL(URL(string: "https://notapple.com/")!), "Lookalike Apple domains must not stay in-app")
        expect(!GrokURL.isInAppWebURL(URL(string: "https://notgrok.com/")!), "Lookalike domains must not stay in-app")
        expect(!GrokURL.isInAppWebURL(URL(string: "ftp://grok.com/")!), "Non-web schemes are not in-app web URLs")
    }

    private static func testGrokOwnedHostPolicy() {
        expect(GrokURL.isGrokOwnedHost("grok.com"), "grok.com is a Grok site")
        expect(GrokURL.isGrokOwnedHost("www.grok.com"), "Grok subdomains are Grok sites")
        expect(GrokURL.isGrokOwnedHost("GROK.COM"), "Grok host checks should ignore case")
        expect(GrokURL.isGrokOwnedHost("grok.x.ai"), "grok.x.ai is a Grok site")
        expect(!GrokURL.isGrokOwnedHost("x.ai"), "x.ai itself is not a Grok chat host")
        expect(!GrokURL.isGrokOwnedHost("accounts.google.com"), "Sign-in hosts are not Grok sites")
        expect(!GrokURL.isGrokOwnedHost("notgrok.com"), "Lookalike hosts are not Grok sites")
        expect(!GrokURL.isGrokOwnedHost("grok.com.evil.example"), "Hosts that only contain grok.com are not Grok sites")
    }

    private static func testChangelogParsing() {
        let markdown = """
        # Release history
        - Ignore bullets before the first release.

        ## 2.1.0
        -  First change.
        Notes that are not bullets are ignored.
        - Second change.

        ### Not a release
        - Also ignored.

        ## 2.0.0
        - Older release.
        """

        let releases = ChangelogParser.parse(markdown)
        expect(releases.count == 2, "Only level-two release headings should be parsed")
        expect(releases[0].version == "2.1.0", "Releases should retain their source order")
        expect(releases[0].changes == ["First change.", "Second change."], "Bullets should be trimmed and collected")
        expect(releases[1].version == "2.0.0", "Each release heading should create an entry")
        expect(releases[1].changes == ["Older release."], "Empty bullets should be ignored")
    }

    private static func testVersionComparison() {
        expect(VersionComparator.isNewer("0.1.10", than: "0.1.9"), "Patch versions should compare numerically")
        expect(VersionComparator.isNewer("v0.2.0", than: "0.1.99"), "Leading v should be accepted")
        expect(VersionComparator.isNewer("1.0", than: "0.9.9"), "Missing trailing components should count as zero")
        expect(!VersionComparator.isNewer("0.1.2", than: "0.1.2"), "Equal versions are not newer")
        expect(!VersionComparator.isNewer("0.1.1", than: "0.1.2"), "Older versions are not newer")
        expect(!VersionComparator.isNewer("0.invalid.3", than: "0.1.2"), "Invalid version strings must not compare as newer")
    }

    private static func testUpdateCheckPolicy() {
        let now = Date()
        expect(
            UpdateCheckPolicy.shouldCheckAutomatically(installedVersion: "0.1.8", lastCheck: nil, now: now),
            "The first automatic check should run"
        )
        expect(
            UpdateCheckPolicy.shouldCheckAutomatically(
                installedVersion: "0.1.8",
                lastCheck: now.addingTimeInterval(-UpdateCheckPolicy.interval + 1),
                now: now
            ),
            "Beta builds should check on every launch"
        )
        expect(
            !UpdateCheckPolicy.shouldCheckAutomatically(
                installedVersion: "1.0",
                lastCheck: now.addingTimeInterval(-UpdateCheckPolicy.interval + 1),
                now: now
            ),
            "Stable builds should wait after a successful update check"
        )
        expect(
            UpdateCheckPolicy.shouldCheckAutomatically(
                installedVersion: "1.0",
                lastCheck: now.addingTimeInterval(-UpdateCheckPolicy.interval),
                now: now
            ),
            "Stable builds should check after the full week has elapsed"
        )
    }

    private static func testUpdateSignatureParsing() {
        let publicKey = Data(repeating: 7, count: 32).base64EncodedString()
        let signature = Data(repeating: 9, count: 64).base64EncodedString()
        expect(
            UpdateSignature.publicKeyData(from: "# comment\n\(publicKey)\n")?.count == 32,
            "A 32-byte public key should parse"
        )
        expect(
            UpdateSignature.signatureData(from: "\(signature)\n")?.count == 64,
            "A 64-byte signature should parse"
        )
        expect(
            UpdateSignature.publicKeyData(from: "# only comments\n") == nil,
            "A public key file with no key must be rejected"
        )
        expect(
            UpdateSignature.publicKeyData(from: Data(repeating: 1, count: 16).base64EncodedString()) == nil,
            "A short public key must be rejected"
        )
        expect(
            UpdateSignature.signatureData(from: "not-base64") == nil,
            "A malformed signature must be rejected"
        )
        expect(
            UpdateSignature.hasPublicKey("# comment only") == false,
            "Missing public keys must fail closed"
        )
        expect(
            UpdateSignature.archiveAssetName == "Grok.app.zip",
            "Current releases still publish Grok.app.zip for the existing updater"
        )
        expect(
            UpdateSignature.signatureAssetName == "Grok.app.zip.sig",
            "Signed builds publish a matching signature asset"
        )
    }

    private static func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
        guard condition() else {
            fatalError(message)
        }
    }
}
