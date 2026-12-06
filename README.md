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

## Download / install (no Apple Developer fee)

macOS locks downloaded apps before they can start. So we ship an installer that unlocks **and opens** GrokShare in one go.

**Users:** unzip → double-click **Install GrokShare.command**  
(If macOS warns, right-click it → **Open** once.)

If you cloned the repo and see “do not have appropriate access privileges,” run this once in Terminal from the project folder:

```bash
chmod +x Scripts/*.command Scripts/*.sh Scripts/pkg/postinstall
```

That script:
1. Copies the app into **Applications**
2. Clears the lock
3. Opens GrokShare automatically

Optional: on a Mac you can also build a real installer package that does the same at the end of Setup:

```bash
chmod +x Scripts/*.command Scripts/*.sh Scripts/pkg/postinstall
Scripts/package-release.sh /path/to/GrokShare.app   # zip with Install GrokShare.command
Scripts/build-pkg.sh /path/to/GrokShare.app         # dist/GrokShare.pkg (auto-opens after install)
```

Fully silent with no warnings still needs Apple notarization ($99/year).

## Open a share link

1. Press **Ctrl+K** (or choose **Share → Open Share Link…**)
2. Paste a link such as `https://grok.com/share/…`
3. Click **Open**

Invalid links stay in the sheet with a short error; the web view is unchanged.

## License

MIT. See [LICENSE](LICENSE).

Grok and the Grok logo are trademarks of their respective owners. This project is unofficial and not affiliated with SpaceXSI.
