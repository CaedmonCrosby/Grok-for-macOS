#!/bin/bash
# Double-click installer. Terminal runs this, then unlocks Grok for macOS, opens it, pins Dock.
LOG="${HOME}/Library/Logs/Grok-install.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1
echo "---- $(date) ----"

osascript -e 'tell application "Terminal" to set miniaturized of front window to true' >/dev/null 2>&1 || true

fail() {
  osascript <<EOF
display alert "Grok for macOS could not finish installing" message "$1" as critical
EOF
  exit 1
}

HERE="$(cd "$(dirname "$0")" && pwd)"
APPLY="$HERE/apply-app.sh"
if [[ ! -x "$APPLY" ]]; then
  APPLY="$(cd "$HERE/.." && pwd)/Scripts/apply-app.sh"
fi
[[ -f "$APPLY" ]] || fail "Missing apply-app.sh next to the installer."

SRC=""
for candidate in \
  "$HERE/App/Grok.app" \
  "$HERE/Grok.app" \
  "$HERE/../App/Grok.app" \
  "$HERE/../build/Release/Grok.app"
do
  if [[ -d "$candidate" ]]; then
    SRC="$candidate"
    break
  fi
done
[[ -n "$SRC" ]] || fail "The Grok for macOS app was not next to this installer. Open the disk image again and double-click Install Grok for macOS."

osascript -e 'display notification "Installing Grok for macOS…" with title "Grok for macOS"' >/dev/null 2>&1 || true
osascript -e 'tell application "Grok for macOS" to quit' >/dev/null 2>&1 || true
sleep 0.4

DEST="/Applications/Grok.app"
if ! /bin/bash "$APPLY" "$SRC" "$DEST"; then
  mkdir -p "${HOME}/Applications"
  DEST="${HOME}/Applications/Grok.app"
  /bin/bash "$APPLY" "$SRC" "$DEST" || fail "Could not copy Grok for macOS into Applications."
fi

if ! /usr/bin/open "$DEST"; then
  fail "Grok for macOS is installed, but the Mac still blocked it.

Open System Settings.
Click Privacy & Security.
Scroll down and click Open Anyway.
Then click Open."
fi

add_to_dock() {
  local app_path="$1"
  local url="file://${app_path}/"
  if /usr/bin/defaults read com.apple.dock persistent-apps 2>/dev/null | /usr/bin/grep -q "Grok.app"; then
    return 0
  fi
  /usr/bin/defaults write com.apple.dock persistent-apps -array-add "\
<dict>\
  <key>tile-data</key>\
  <dict>\
    <key>file-data</key>\
    <dict>\
      <key>_CFURLString</key>\
      <string>${url}</string>\
      <key>_CFURLStringType</key>\
      <integer>15</integer>\
    </dict>\
  </dict>\
  <key>tile-type</key>\
  <string>file-tile</string>\
</dict>"
  /usr/bin/killall Dock >/dev/null 2>&1 || true
}

add_to_dock "$DEST" || true

osascript <<'EOF'
display dialog "Grok for macOS is installed, open, and on your Dock.

Next time, click Grok for macOS on the Dock.

To open a shared chat, press Control+K and paste the link." buttons {"OK"} default button 1 with title "Grok for macOS"
EOF

osascript <<'EOF' >/dev/null 2>&1 || true
tell application "Terminal"
  close (every window whose name contains "Install Grok for macOS")
end tell
EOF
exit 0
