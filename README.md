# Grok for macOS

## Download the Mac app

**[Download Grok for macOS](https://github.com/CaedmonCrosby/Grok-for-macOS/releases/latest/download/Grok-for-macOS.dmg)**

Click that link. That is the app. The green **Code** button is only the source code, not the app.

1. Open the downloaded file
2. Double-click **Install Grok for macOS**
3. If you see **Done** and **Move to Trash**, click **Done** (not Move to Trash)
4. Open **System Settings → Privacy & Security**, scroll down, click **Open Anyway**, then **Open**

That installs it, opens it, and puts it on the Dock. After Open Anyway once, next opens are normal.

Open-source macOS client for [Grok](https://grok.com) using Apple’s native **WKWebView**.

## Features

- Loads `https://grok.com` in a native WebKit view
- **Control+K** opens a sheet to paste a Grok conversation share link
- Accepts `grok.com/share/…`, `grok.x.ai/share/…`, and legacy `share.x.ai/…` URLs
- Back / Forward / Reload toolbar
- App icon matched to the Grok iOS mark (black-hole “G” with slash)
- Checks GitHub Releases on launch and can update itself from `Grok.app.zip`

## Requirements

- macOS 14 Sonoma or later
- Xcode 15 or later

Grok for macOS installs into Applications, opens, and adds itself to the Dock. Next time, click it on the Dock.

Press **Control+K** to paste a Grok share link. If a share link is already copied, it is filled in for you.

After install, Grok for macOS checks GitHub Releases on launch. If a newer build exists, it asks to update, then replaces itself and reopens.

## Feedback

Choose **Help → Send Feedback…** in the app to open an email draft to caedcros@gmail.com. Review and send it from your email app; the app does not send diagnostics automatically.

New public releases are published when you **tag** a version or run the **Release macOS app** workflow manually. Pushes to `main` still build and upload artifacts for checking, but do not bump “latest” automatically.

The download is not notarized (no Apple fee). Recent macOS versions show **Done / Move to Trash** instead of Open; **Open Anyway** in Privacy & Security is the Mac’s own bypass.

## Build

```bash
git clone https://github.com/CaedmonCrosby/Grok-for-macOS.git
cd Grok-for-macOS
open Grok.xcodeproj
```

In Xcode, select the **Grok** scheme and press **Run** (⌘R).
The macOS app icon size variants are generated during the build from one 1024×1024 source image.

### Build the downloadables yourself (on a Mac)

```bash
xcodebuild -project Grok.xcodeproj -scheme Grok -configuration Release \
  -derivedDataPath DerivedData CODE_SIGN_IDENTITY="-" CODE_SIGNING_ALLOWED=NO build
chmod +x Scripts/*.command Scripts/*.sh
Scripts/package-release.sh "$(find DerivedData -type d -name Grok.app | head -n 1)"
```

## Open a share link

1. Press **Control+K** (or choose **File → Open Share Link…**)
2. Paste a link such as `https://grok.com/share/…`
3. Click **Open**

Invalid links stay in the sheet with a short error; the web view is unchanged.

## License

MIT. See [LICENSE](LICENSE).

Grok and the Grok logo are trademarks of their respective owners. This project is unofficial and not affiliated with SpaceXSI.
