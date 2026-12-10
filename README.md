# Grok for macOS

## Download the Mac app

**[Download Grok for macOS](https://github.com/CaedmonCrosby/Grok-for-macOS/releases/latest/download/Grok-for-macOS.dmg)**

Click that link. That is the app. The green **Code** button is only the source code, not the app.

If the Mac says **Done** and **Move to Trash**, click **Done**. Then follow [HOW-TO-OPEN.txt](HOW-TO-OPEN.txt). It is one command to paste into Terminal. You do it once. After that, open Grok for macOS from the Dock.

If the Mac does not warn you, open the downloaded file and double-click **Install Grok for macOS**.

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

The download is not notarized (no Apple fee). [HOW-TO-OPEN.txt](HOW-TO-OPEN.txt) is the one-time way past **Done / Move to Trash**.

## Build

```bash
git clone https://github.com/CaedmonCrosby/Grok-for-macOS.git
cd Grok-for-macOS
open Grok.xcodeproj
```

In Xcode, select the **Grok** scheme and press **Run** (⌘R).
The macOS app icon sizes are generated from one 1024×1024 source image at `Grok/Resources/GrokAppIcon.png`. If you change that image, run `bash Scripts/generate-app-icon.sh` and include the regenerated asset-catalog images.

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
