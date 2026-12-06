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

## Download (easiest)

1. Go to **[Releases](https://github.com/CaedmonCrosby/GrokShare/releases)**
2. Download **GrokShare-macOS.dmg**
3. Open the DMG
4. Double-click **1. START HERE - Install GrokShare**
5. If macOS warns you: **right-click** that same icon → **Open** → **Open**
6. Done — it installs and opens by itself

There is also a **READ ME FIRST.txt** inside the DMG with the same steps.

Builds are unsigned (no Apple fee). Fully silent open still needs notarization ($99/year).

### Build the downloadables yourself (on a Mac)

```bash
xcodebuild -project GrokShare.xcodeproj -scheme GrokShare -configuration Release \
  -derivedDataPath DerivedData CODE_SIGN_IDENTITY="-" CODE_SIGNING_ALLOWED=NO build
chmod +x Scripts/*.command Scripts/*.sh Scripts/pkg/postinstall Scripts/make-dmg.sh
Scripts/package-release.sh "$(find DerivedData -type d -name GrokShare.app | head -n 1)"
```

## Open a share link

1. Press **Ctrl+K** (or choose **Share → Open Share Link…**)
2. Paste a link such as `https://grok.com/share/…`
3. Click **Open**

Invalid links stay in the sheet with a short error; the web view is unchanged.

## License

MIT. See [LICENSE](LICENSE).

Grok and the Grok logo are trademarks of their respective owners. This project is unofficial and not affiliated with SpaceXSI.
