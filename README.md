# Grok for macOS

An unofficial macOS app for Grok.

## Install

1. Download the [latest DMG](https://github.com/CaedmonCrosby/Grok-for-macOS/releases/latest/download/Grok-for-macOS.dmg).
2. Open it and double-click **Install Grok for macOS**.
3. If macOS says **Done** or **Move to Trash**, click **Done** and follow [HOW-TO-OPEN.txt](HOW-TO-OPEN.txt). This is a one-time step.

Grok for macOS requires **macOS 14 or later**. Xcode is not needed to install it.

## Use

- Browse Grok in a native macOS window.
- Press **Control+K** or choose **File → Open Share Link…** to open a shared conversation.
- Use the toolbar to go back, forward, or reload.

## Feedback

Choose **Help → Send Feedback…** to open an email draft to [caedcros@gmail.com](mailto:caedcros@gmail.com). Review and send it yourself; the app does not send diagnostics.

## Build from source

Requires **Xcode 15 or later**:

```bash
git clone https://github.com/CaedmonCrosby/Grok-for-macOS.git
cd Grok-for-macOS
open Grok.xcodeproj
```

In Xcode, select the **Grok** scheme and press **Run**. App icon sizes are generated from `Grok/Resources/GrokAppIcon.png` with `bash Scripts/generate-app-icon.sh`.

## License

MIT. See [LICENSE](LICENSE). This unofficial project is not affiliated with Grok or its owners.
