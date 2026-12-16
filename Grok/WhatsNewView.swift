import SwiftUI

struct WhatsNewView: View {
    private struct Release: Identifiable {
        let version: String
        let changes: [String]

        var id: String { version }
    }

    private let releases = [
        Release(version: "1.0.3", changes: [
            "What’s New is now also in the Help menu."
        ]),
        Release(version: "1.0.2", changes: [
            "Added an in-app What’s New window with a release history."
        ]),
        Release(version: "1.0.0", changes: [
            "Window titles reflect the open Grok page.",
            "Improved shared-link validation and update reliability.",
            "Command+W closes the app window.",
            "The installer can add Grok to the Dock."
        ]),
        Release(version: "0.1.12", changes: [
            "Open Share Link now uses Command+Shift+K, avoiding Grok.com’s Command+K shortcut."
        ]),
        Release(version: "0.1.11", changes: [
            "The HTML setup guide is the first thing to open from the disk image."
        ]),
        Release(version: "0.1.10", changes: [
            "Added a Copy command button to the HTML setup guide."
        ]),
        Release(version: "0.1.9", changes: [
            "Beta versions check for updates every time the app launches."
        ]),
        Release(version: "0.1.8", changes: [
            "Changed the macOS app and menu-bar name to Grok."
        ]),
        Release(version: "0.1.7", changes: [
            "Added manual update checks, clearer update status, and retry after a failed check.",
            "Added a retry screen for pages that fail to load."
        ]),
        Release(version: "0.1.6", changes: [
            "Improved installer Dock-pin verification."
        ]),
        Release(version: "0.1.5", changes: [
            "Set the app window title to Grok."
        ]),
        Release(version: "0.1.4", changes: [
            "Removed unused logo files from the app."
        ]),
        Release(version: "0.1.3", changes: [
            "Added keyboard shortcuts for Back, Forward, and Reload."
        ]),
        Release(version: "0.1.2", changes: [
            "Added automatic update checks for beta versions."
        ]),
        Release(version: "0.1.1", changes: [
            "Restored the metallic Grok app icon."
        ]),
        Release(version: "0.1.0", changes: [
            "First pre-1.0 beta release."
        ])
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("What’s New")
                        .font(.largeTitle.bold())
                    Text("Grok for macOS version \(currentVersion)")
                        .foregroundStyle(.secondary)
                }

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
