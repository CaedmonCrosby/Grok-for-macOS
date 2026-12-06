# GrokShare

## Download the Mac app

**[Download GrokShare-macOS.dmg](https://github.com/CaedmonCrosby/GrokShare/releases/latest/download/GrokShare-macOS.dmg)**

Click that link. That is the app. The green **Code** button is only the source code, not the app.

Then open the file, double-click **Install GrokShare**, and if the Mac asks, click **Open**.

Open-source macOS client for [Grok](https://grok.com) using Apple’s native **WKWebView**.

## Features

- Loads `https://grok.com` in a native WebKit view
- **Control+K** opens a sheet to paste a Grok conversation share link
- Accepts `grok.com/share/…`, `grok.x.ai/share/…`, and legacy `share.x.ai/…` URLs
- Back / Forward / Reload toolbar
- App icon matched to the Grok iOS mark (black-hole “G” with slash)
- Checks GitHub Releases on launch and can update itself from `GrokShare.app.zip`

## Requirements

- macOS 14 Sonoma or later
- Xcode 15 or later

GrokShare installs into Applications, opens, and adds itself to the Dock. Next time, click it on the Dock.

Press **Control+K** to paste a Grok share link. If a share link is already copied, it is filled in for you.

After install, GrokShare checks GitHub Releases on launch. If a newer build exists, it asks to update, then replaces itself and reopens.

New public releases are published when you **tag** a version or run the **Release macOS app** workflow manually. Pushes to `main` still build and upload artifacts for checking, but do not bump “latest” automatically.

The download is not notarized (no Apple fee). The one **Open** click the first time is the Mac's own question.

## Build

```bash
git clone https://github.com/CaedmonCrosby/GrokShare.git
cd GrokShare
open GrokShare.xcodeproj
```

In Xcode, select the **GrokShare** scheme and press **Run** (⌘R).

### Build the downloadables yourself (on a Mac)

```bash
xcodebuild -project GrokShare.xcodeproj -scheme GrokShare -configuration Release \
  -derivedDataPath DerivedData CODE_SIGN_IDENTITY="-" CODE_SIGNING_ALLOWED=NO build
chmod +x Scripts/*.command Scripts/*.sh
Scripts/package-release.sh "$(find DerivedData -type d -name GrokShare.app | head -n 1)"
```

## Open a share link

1. Press **Control+K** (or choose **File → Open Share Link…**)
2. Paste a link such as `https://grok.com/share/…`
3. Click **Open**

Invalid links stay in the sheet with a short error; the web view is unchanged.

## License

MIT. See [LICENSE](LICENSE).

Grok and the Grok logo are trademarks of their respective owners. This project is unofficial and not affiliated with SpaceXSI.
