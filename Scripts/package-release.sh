#!/bin/bash
# Build the download: a disk image that shows only the setup guide.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="${1:-}"
OUT_DIR="$ROOT/dist"
STAGE="$OUT_DIR/stage"
DMG="$OUT_DIR/Grok-for-macOS.dmg"
APP_ZIP="$OUT_DIR/Grok.app.zip"
TOOLS="$STAGE/.install"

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
mkdir -p "$TOOLS/App" "$STAGE/.background" "$OUT_DIR"
ditto "$APP" "$TOOLS/App/Grok.app"
cp "$ROOT/Scripts/Install-Grok.command" "$TOOLS/Install Grok for macOS.command"
cp "$ROOT/HOW-TO-OPEN.txt" "$TOOLS/If the Mac blocks it.txt"
cp "$ROOT/HOW-TO-OPEN.html" "$STAGE/Start here.html"
cp "$ROOT/Scripts/apply-app.sh" "$TOOLS/apply-app.sh"
cp "$ROOT/Scripts/dmg-background.png" "$STAGE/.background/background.png"
chmod 755 "$TOOLS/Install Grok for macOS.command" "$TOOLS/apply-app.sh"

rm -f "$DMG" "$APP_ZIP"
ditto -c -k --sequesterRsrc --keepParent "$TOOLS/App/Grok.app" "$APP_ZIP"
"$ROOT/Scripts/make-dmg.sh" "$STAGE" "$DMG"

echo "Created $DMG"
echo "Created $APP_ZIP"
