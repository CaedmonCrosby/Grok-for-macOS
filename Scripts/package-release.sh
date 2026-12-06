#!/bin/bash
# Build a release zip that includes the app and the one-click opener.
# Run on a Mac from the repo root after: xcodebuild -scheme GrokShare -configuration Release
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="${1:-}"
OUT_DIR="$ROOT/dist"
STAGE="$OUT_DIR/GrokShare"
ZIP="$OUT_DIR/GrokShare-macOS.zip"
DMG="$OUT_DIR/GrokShare-macOS.dmg"
APP_ZIP="$OUT_DIR/GrokShare.app.zip"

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

rm -rf "$STAGE"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/GrokShare.app"
mkdir -p "$STAGE/Scripts"
cp "$ROOT/Scripts/Open-GrokShare.command" "$STAGE/Scripts/Open-GrokShare.command"
cp "$ROOT/Scripts/Install-GrokShare.command" "$STAGE/Scripts/Install-GrokShare.command"
chmod +x "$STAGE/Scripts/Open-GrokShare.command" "$STAGE/Scripts/Install-GrokShare.command"

# Top-level: one-click install (copy + unlock + open)
cp "$STAGE/Scripts/Install-GrokShare.command" "$STAGE/Install GrokShare.command"
chmod +x "$STAGE/Install GrokShare.command"

# Clear quarantine on the staged bundle before zipping when packaging locally
/usr/bin/xattr -cr "$STAGE" 2>/dev/null || true

mkdir -p "$OUT_DIR"
rm -f "$ZIP" "$DMG" "$APP_ZIP"

# Standalone .app zip (Finder-friendly)
ditto -c -k --sequesterRsrc --keepParent "$STAGE/GrokShare.app" "$APP_ZIP"

# Folder zip with installer
(
  cd "$OUT_DIR"
  ditto -c -k --sequesterRsrc --keepParent GrokShare "GrokShare-macOS.zip"
)

# DMG with app + installer
"$ROOT/Scripts/make-dmg.sh" "$STAGE" "$DMG"

echo "Created $APP_ZIP"
echo "Created $ZIP"
echo "Created $DMG"
echo "Users: open the DMG, then double-click \"Install GrokShare.command\"."
