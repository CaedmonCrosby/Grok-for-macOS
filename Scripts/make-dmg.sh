#!/bin/bash
# Disk image that shows only Start here.html. The installer lives in .install.
set -euo pipefail

STAGE="${1:?Usage: $0 /path/to/staged-folder /path/to/out.dmg}"
DMG="${2:?Usage: $0 /path/to/staged-folder /path/to/out.dmg}"
VOL="Grok for macOS"
WORKDIR="$(mktemp -d)"
TMP_DMG="$WORKDIR/pack.dmg"
MOUNT="/Volumes/Grok-$$"

cleanup() {
  if [[ -d "$MOUNT" ]] && mount | grep -q "$MOUNT"; then
    hdiutil detach "$MOUNT" >/dev/null 2>&1 || hdiutil detach -force "$MOUNT" >/dev/null 2>&1 || true
  fi
  sudo rmdir "$MOUNT" >/dev/null 2>&1 || true
  rm -rf "$WORKDIR"
}
trap cleanup EXIT

# /Volumes is root-only on the build machine.
sudo mkdir -p "$MOUNT"
sudo chown "$(id -u):$(id -g)" "$MOUNT"
SIZE_KB=$(du -sk "$STAGE" | awk '{print $1}')
SIZE_MB=$(( (SIZE_KB / 1024) + 80 ))

rm -f "$DMG"
hdiutil create -size "${SIZE_MB}m" -fs HFS+ -volname "$VOL" "$TMP_DMG" >/dev/null
hdiutil attach -readwrite -noverify -noautoopen -mountpoint "$MOUNT" "$TMP_DMG" >/dev/null

ditto "$STAGE" "$MOUNT/"
chmod +x "$MOUNT/.install/Install Grok for macOS.command" "$MOUNT/.install/apply-app.sh"
/usr/bin/xattr -cr "$MOUNT" || true

# The HTML guide is the only visible item. It copies the command that runs the installer.
osascript <<EOF || echo "Finder layout skipped"
tell application "Finder"
  tell disk "$VOL"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set bounds of container window to {200, 80, 1000, 580}
    set theView to icon view options of container window
    set arrangement of theView to not arranged
    set icon size of theView to 160
    try
      set background picture of theView to file ".background:background.png"
    end try
    set position of item "Start here.html" to {400, 300}
    update without registering applications
    delay 1
    close
    open
  end tell
end tell
EOF

chflags hidden "$MOUNT/.background" "$MOUNT/.install" || true
SetFile -a V "$MOUNT/.background" "$MOUNT/.install" 2>/dev/null || true
sync
sleep 2

VISIBLE="$(ls -1 "$MOUNT")"
if [[ "$VISIBLE" != "Start here.html" ]]; then
  echo "Disk image must show only Start here.html. Visible items:" >&2
  echo "$VISIBLE" >&2
  exit 1
fi
test -f "$MOUNT/.install/Install Grok for macOS.command"
test -x "$MOUNT/.install/apply-app.sh"
test -d "$MOUNT/.install/App/Grok.app"

hdiutil detach "$MOUNT" >/dev/null
sudo rmdir "$MOUNT" >/dev/null 2>&1 || true
trap - EXIT
hdiutil convert "$TMP_DMG" -format UDZO -imagekey zlib-level=9 -o "$DMG" >/dev/null
rm -rf "$WORKDIR"
echo "Created $DMG"
