#!/bin/bash
# Build a release zip that includes the app and the one-click opener.
# Run on a Mac from the repo root after: xcodebuild -scheme GrokShare -configuration Release
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="${1:-}"
OUT_DIR="$ROOT/dist"
STAGE="$OUT_DIR/GrokShare"
ZIP="$OUT_DIR/GrokShare-macOS.zip"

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
chmod +x "$STAGE/Scripts/Open-GrokShare.command"

# Drop a top-level alias-style opener for discoverability
cp "$STAGE/Scripts/Open-GrokShare.command" "$STAGE/Open GrokShare.command"
chmod +x "$STAGE/Open GrokShare.command"

# Clear quarantine on the staged bundle before zipping when packaging locally
/usr/bin/xattr -cr "$STAGE" 2>/dev/null || true

mkdir -p "$OUT_DIR"
rm -f "$ZIP"
(
  cd "$OUT_DIR"
  ditto -c -k --sequesterRsrc --keepParent GrokShare "GrokShare-macOS.zip"
)

echo "Created $ZIP"
echo "Users should unzip, then double-click \"Open GrokShare.command\"."
