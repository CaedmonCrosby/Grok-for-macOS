# GrokShare

Open-source macOS client for [Grok](https://grok.com) using Apple’s native **WKWebView**.

## Features

- Loads `https://grok.com` in a sandboxed native WebKit view
- **Ctrl+K** opens a sheet to paste a Grok conversation share link
- Accepts `grok.com/share/…`, `grok.x.ai/share/…`, and legacy `share.x.ai/…` URLs
- Back / Forward / Reload toolbar
- App icon matched to the Grok iOS mark (black-hole “G” with slash)

## Requirements

- macOS 14 Sonoma or later
- Xcode 15 or later

## Build

```bash
git clone https://github.com/CaedmonCrosby/GrokShare.git
cd GrokShare
open GrokShare.xcodeproj
```

In Xcode, select the **GrokShare** scheme and press **Run** (⌘R).

## Download / first open (no Apple Developer fee)

Gatekeeper blocks an app **before** it starts, so GrokShare cannot unblock itself on first launch. Releases should include **Open GrokShare.command**, which runs in Terminal and:

1. Clears the download quarantine (`xattr -cr`) on `GrokShare.app`
2. Opens the app

**Users:** unzip the release → double-click **Open GrokShare.command** → if macOS warns about the script, right-click it → **Open** once.

To package after a Release build on a Mac:

```bash
chmod +x Scripts/*.command Scripts/*.sh
Scripts/package-release.sh /path/to/GrokShare.app
```

That writes `dist/GrokShare-macOS.zip` with the app and opener. Fully silent installs still need Apple notarization ($99/year).

## Open a share link

1. Press **Ctrl+K** (or choose **Share → Open Share Link…**)
2. Paste a link such as `https://grok.com/share/…`
3. Click **Open**

Invalid links stay in the sheet with a short error; the web view is unchanged.

## License

MIT. See [LICENSE](LICENSE).

Grok and the Grok logo are trademarks of their respective owners. This project is unofficial and not affiliated with xAI.
