#!/bin/bash
# Build the download: one disk image with Install Grok for macOS + apply-app.sh.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="${1:-}"
OUT_DIR="$ROOT/dist"
STAGE="$OUT_DIR/stage"
DMG="$OUT_DIR/Grok-for-macOS.dmg"
APP_ZIP="$OUT_DIR/Grok.app.zip"

if [[ -z "$APP" ]]; then
  for candidate in \
    "$ROOT/build/Release/Grok.app" \
    "$ROOT/DerivedData/Build/Products/Release/Grok.app"
  do
    if [[ -d "$candidate" ]]; then
      APP="$candidate"
      break
    fi
  done
fi

if [[ -z "${APP}" || ! -d "$APP" ]]; then
  echo "Usage: $0 /path/to/Grok.app" >&2
  exit 1
fi

/usr/bin/codesign --force --deep --sign - "$APP"

rm -rf "$STAGE"
mkdir -p "$STAGE/App" "$STAGE/.background" "$OUT_DIR"
ditto "$APP" "$STAGE/App/Grok.app"
cp "$ROOT/Scripts/Install-Grok.command" "$STAGE/Install Grok for macOS.command"
cp "$ROOT/HOW-TO-OPEN.txt" "$STAGE/If the Mac blocks it.txt"
cp "$ROOT/HOW-TO-OPEN.html" "$STAGE/If the Mac blocks it.html"
cp "$ROOT/Scripts/apply-app.sh" "$STAGE/apply-app.sh"
cp "$ROOT/Scripts/dmg-background.png" "$STAGE/.background/background.png"
chmod 755 "$STAGE/Install Grok for macOS.command" "$STAGE/apply-app.sh"
# Hide helper script; users only need Install Grok for macOS.
chflags hidden "$STAGE/apply-app.sh" 2>/dev/null || true

rm -f "$DMG" "$APP_ZIP"
ditto -c -k --sequesterRsrc --keepParent "$STAGE/App/Grok.app" "$APP_ZIP"
"$ROOT/Scripts/make-dmg.sh" "$STAGE" "$DMG"

echo "Created $DMG"
echo "Created $APP_ZIP"
