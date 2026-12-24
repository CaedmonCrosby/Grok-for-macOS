import SwiftUI

struct WhatsNewView: View {
    private let releases: [ChangelogRelease]?

    init() {
        guard let url = Bundle.main.url(forResource: "CHANGELOG", withExtension: "md") else {
            NSLog("Bundled CHANGELOG.md is missing")
            releases = nil
            return
        }

        do {
            let markdown = try String(contentsOf: url, encoding: .utf8)
            let parsedReleases = ChangelogParser.parse(markdown)
            releases = parsedReleases.isEmpty ? nil : parsedReleases
        } catch {
            NSLog("Could not read bundled CHANGELOG.md: %@", error.localizedDescription)
            releases = nil
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("What’s New")
                        .font(.largeTitle.bold())
                    Text("Grok for macOS version \(currentVersion)")
                        .foregroundStyle(.secondary)
                }

                if let releases, !releases.isEmpty {
                    ForEach(releases) { release in
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Version \(release.version)")
                                .font(.title3.weight(.semibold))

                            ForEach(release.changes, id: \.self) { change in
                                HStack(alignment: .firstTextBaseline, spacing: 8) {
                                    Text("•")
                                        .foregroundStyle(.secondary)
                                    Text(change)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 12))
                    }
                } else {
                    Text("Release notes couldn’t be loaded. You can view the release history on GitHub.")
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, 12)
                }

                Link(
                    "View releases on GitHub",
                    destination: URL(string: "https://github.com/CaedmonCrosby/Grok-for-macOS/releases")!
                )
                .padding(.top, 4)
            }
            .padding(24)
            .frame(maxWidth: 620, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .frame(minWidth: 480, minHeight: 420)
    }

    private var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Unknown"
    }
}
