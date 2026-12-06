#!/bin/bash
# Create a simple DMG from a staged release folder (contains GrokShare.app + installer).
set -euo pipefail

STAGE="${1:?Usage: $0 /path/to/staged/GrokShare /path/to/out.dmg}"
DMG="${2:?Usage: $0 /path/to/staged/GrokShare /path/to/out.dmg}"
VOL="GrokShare"
TMP="$(mktemp -d)/$VOL"

rm -rf "$TMP"
mkdir -p "$TMP"
ditto "$STAGE" "$TMP"
/usr/bin/xattr -cr "$TMP" 2>/dev/null || true

rm -f "$DMG"
hdiutil create \
  -volname "$VOL" \
  -srcfolder "$TMP" \
  -ov \
  -format UDZO \
  "$DMG"

rm -rf "$(dirname "$TMP")"
echo "Created $DMG"
