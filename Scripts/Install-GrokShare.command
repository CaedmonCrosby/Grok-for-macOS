#!/bin/bash
# One-step install: copy to Applications, unlock Gatekeeper quarantine, open the app.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
SOURCE_APP=""

for candidate in \
  "$HERE/GrokShare.app" \
  "$(cd "$HERE/.." && pwd)/GrokShare.app" \
  "$HERE/build/Release/GrokShare.app" \
  "$(cd "$HERE/.." && pwd)/build/Release/GrokShare.app" \
  "$HERE/build/Debug/GrokShare.app"
do
  if [[ -d "$candidate" ]]; then
    SOURCE_APP="$candidate"
    break
  fi
done

DEST="/Applications/GrokShare.app"

if [[ -z "${SOURCE_APP}" ]]; then
  osascript -e 'display alert "GrokShare not found" message "Put GrokShare.app in the same folder as this installer (or build it first), then try again." as critical'
  exit 1
fi

rm -rf "$DEST"
ditto "$SOURCE_APP" "$DEST"

/usr/bin/xattr -cr "$DEST" 2>/dev/null || true
/usr/bin/open "$DEST"

osascript -e 'display notification "GrokShare is in Applications and ready to use." with title "GrokShare"'
osascript -e 'tell application "Terminal" to close (first window whose name contains "Install")' >/dev/null 2>&1 || true
exit 0
