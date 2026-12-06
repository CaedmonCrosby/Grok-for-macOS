#!/bin/bash
# Double-click installer. Terminal runs this, then unlocks GrokShare, opens it, pins Dock.
LOG="${HOME}/Library/Logs/GrokShare-install.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1
echo "---- $(date) ----"

osascript -e 'tell application "Terminal" to set miniaturized of front window to true' >/dev/null 2>&1 || true

fail() {
  osascript <<EOF
display alert "GrokShare could not finish installing" message "$1" as critical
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
  "$HERE/App/GrokShare.app" \
  "$HERE/GrokShare.app" \
  "$HERE/../App/GrokShare.app" \
  "$HERE/../build/Release/GrokShare.app"
do
  if [[ -d "$candidate" ]]; then
    SRC="$candidate"
    break
  fi
done
[[ -n "$SRC" ]] || fail "The GrokShare app was not next to this installer. Open the GrokShare disk image again and double-click Install GrokShare."

osascript -e 'display notification "Installing GrokShare…" with title "GrokShare"' >/dev/null 2>&1 || true
osascript -e 'tell application "GrokShare" to quit' >/dev/null 2>&1 || true
sleep 0.4

DEST="/Applications/GrokShare.app"
if ! /bin/bash "$APPLY" "$SRC" "$DEST"; then
  mkdir -p "${HOME}/Applications"
  DEST="${HOME}/Applications/GrokShare.app"
  /bin/bash "$APPLY" "$SRC" "$DEST" || fail "Could not copy GrokShare into Applications."
fi

if ! /usr/bin/open "$DEST"; then
  fail "GrokShare is installed, but the Mac still blocked it.

Open System Settings.
Click Privacy & Security.
Scroll down and click Open Anyway.
Then click Open."
fi

add_to_dock() {
  local app_path="$1"
  local url="file://${app_path}/"
  if /usr/bin/defaults read com.apple.dock persistent-apps 2>/dev/null | /usr/bin/grep -q "GrokShare.app"; then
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
display dialog "GrokShare is installed, open, and on your Dock.

Next time, click GrokShare on the Dock.

To open a shared chat, press Control+K and paste the link." buttons {"OK"} default button 1 with title "GrokShare"
EOF

osascript <<'EOF' >/dev/null 2>&1 || true
tell application "Terminal"
  close (every window whose name contains "Install GrokShare")
end tell
EOF
exit 0
