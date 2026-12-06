#!/bin/bash
# Build downloadable zip + dmg with a foolproof "START HERE" installer app.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="${1:-}"
OUT_DIR="$ROOT/dist"
STAGE="$OUT_DIR/GrokShare"
ZIP="$OUT_DIR/GrokShare-macOS.zip"
DMG="$OUT_DIR/GrokShare-macOS.dmg"
APP_ZIP="$OUT_DIR/GrokShare.app.zip"
STARTER_NAME="1. START HERE - Install GrokShare.app"

if [[ -z "$APP" ]]; then
  for candidate in \
    "$ROOT/build/Release/GrokShare.app" \
    "$ROOT/DerivedData/Build/Products/Release/GrokShare.app"
  do
    if [[ -d "$candidate" ]]; then
      APP="$candidate"
      break
    fi
  done
fi

if [[ -z "${APP}" || ! -d "$APP" ]]; then
  echo "Usage: $0 /path/to/GrokShare.app" >&2
  echo "Build Release in Xcode (or xcodebuild) first." >&2
  exit 1
fi

chmod +x "$ROOT/Scripts/"*.command "$ROOT/Scripts/"*.sh "$ROOT/Scripts/pkg/postinstall" "$ROOT/Scripts/StartHereApp/install" 2>/dev/null || true

rm -rf "$STAGE"
mkdir -p "$STAGE"

# 1) Big obvious installer app (sorts first in Finder)
"$ROOT/Scripts/build-start-here-app.sh" "$STAGE/$STARTER_NAME"

# 2) Plain-English instructions
cp "$ROOT/Scripts/READ ME FIRST.txt" "$STAGE/READ ME FIRST.txt"

# 3) The real app
ditto "$APP" "$STAGE/GrokShare.app"

# Keep advanced scripts tucked away
mkdir -p "$STAGE/Advanced (optional)"
cp "$ROOT/Scripts/Open-GrokShare.command" "$STAGE/Advanced (optional)/Open-GrokShare.command"
cp "$ROOT/Scripts/Install-GrokShare.command" "$STAGE/Advanced (optional)/Install-GrokShare.command"
chmod +x "$STAGE/Advanced (optional)/"*.command

/usr/bin/xattr -cr "$STAGE" 2>/dev/null || true

mkdir -p "$OUT_DIR"
rm -f "$ZIP" "$DMG" "$APP_ZIP"

ditto -c -k --sequesterRsrc --keepParent "$STAGE/GrokShare.app" "$APP_ZIP"
(
  cd "$OUT_DIR"
  ditto -c -k --sequesterRsrc --keepParent GrokShare "GrokShare-macOS.zip"
)
"$ROOT/Scripts/make-dmg.sh" "$STAGE" "$DMG"

echo "Created $APP_ZIP"
echo "Created $ZIP"
echo "Created $DMG"
echo "Users: open the DMG → double-click \"$STARTER_NAME\"."
