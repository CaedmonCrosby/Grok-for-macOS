# GrokShare

Open-source desktop client for [Grok](https://grok.com). grok.com runs in Chromium (Electron), which is what makes sign-in and the site work. An earlier WKWebView build could not.

## Features

- Loads `https://grok.com`
- **Control+K** opens a window to paste a Grok conversation share link
- Accepts `grok.com/share/…`, `grok.x.ai/share/…`, and legacy `share.x.ai/…` URLs
- Back / Forward / Reload
- App icon matched to the Grok iOS mark (black-hole “G” with slash)
- Checks GitHub Releases on launch and can open the download page for a newer version

## Download

**[Releases](https://github.com/CaedmonCrosby/GrokShare/releases)**

Mac: open the `.dmg`, drag **GrokShare** to Applications, then open it. If the Mac asks the first time, right-click GrokShare and choose **Open**.

Windows: run `GrokShare-Setup-….exe`.

Press **Control+K** to paste a Grok share link. If a share link is already copied, it is filled in for you.

New public releases are published when you **tag** a version or run the **Release desktop app** workflow manually. Pushes to `main` still build, but do not bump “latest” automatically.

The download is not notarized (no Apple fee).

## Build

```bash
git clone https://github.com/CaedmonCrosby/GrokShare.git
cd GrokShare/desktop
npm install
npm start
```

Packaging (Mac universal disk image, or the Windows setup) is `npm run dist:mac` or `npm run dist:win` inside `desktop/`.

## Open a share link

1. Press **Control+K** (or choose **File → Open Share Link…**)
2. Paste a link such as `https://grok.com/share/…`
3. Click **Open**

Invalid links stay in the window with a short error.

## License

MIT. See [LICENSE](LICENSE).

Grok and the Grok logo are trademarks of their respective owners. This project is unofficial and not affiliated with SpaceXSI.
