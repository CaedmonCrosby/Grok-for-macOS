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
osascript -e 'tell application "Grok" to quit' >/dev/null 2>&1 || true
osascript -e 'tell application "Grok for macOS" to quit' >/dev/null 2>&1 || true
sleep 0.4

remove_legacy_copy() {
  local legacy="$1"
  [[ -d "$legacy" ]] || return 0
  local plist="$legacy/Contents/Info.plist"
  local id=""
  if [[ -x /usr/libexec/PlistBuddy ]]; then
    id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$plist" 2>/dev/null || true)"
  fi
  [[ "$id" == "com.caedmoncrosby.Grok" ]] || return 0
  rm -rf "$legacy"
}

DEST="/Applications/Grok for macOS.app"
if ! /bin/bash "$APPLY" "$SRC" "$DEST"; then
  mkdir -p "${HOME}/Applications"
  DEST="${HOME}/Applications/Grok for macOS.app"
  /bin/bash "$APPLY" "$SRC" "$DEST" || fail "Could not copy Grok for macOS into Applications."
fi
remove_legacy_copy "$(dirname "$DEST")/Grok.app"
ADOPT="$DEST/Contents/Resources/adopt-visible-app-name.sh"
if [[ -f "$ADOPT" ]]; then
  /bin/bash "$ADOPT" "$DEST" >/dev/null || true
fi

# Prefer launching the cleared copy. If Gatekeeper still blocks, send the user
# straight to Privacy & Security (macOS Sequoia: Done / Move to Trash → Open Anyway).
if ! /usr/bin/open "$DEST"; then
  /usr/bin/open "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension" >/dev/null 2>&1 \
    || /usr/bin/open "x-apple.systempreferences:com.apple.preference.security" >/dev/null 2>&1 \
    || true
  fail "Grok for macOS is installed, but the Mac still blocked it.

Click Done if you see Done and Move to Trash (do not click Move to Trash).
In Privacy & Security, scroll down, click Open Anyway, then Open."
fi

add_to_dock() {
  local app_path="$1"
  local url="file://${app_path}/"
  if /usr/bin/defaults read com.apple.dock persistent-apps 2>/dev/null | /usr/bin/grep -Fq "$app_path"; then
    return 0
  fi
  if ! /usr/bin/defaults write com.apple.dock persistent-apps -array-add "\
<dict>\
  <key>tile-data</key>\
  <dict>\
    <key>file-label</key>\
    <string>Grok for macOS</string>\
    <key>bundle-identifier</key>\
    <string>com.caedmoncrosby.Grok</string>\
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
</dict>"; then
    echo "Could not add $app_path to the Dock preferences." >&2
    return 1
  fi

  /usr/bin/killall Dock >/dev/null 2>&1 || true
  for attempt in {1..10}; do
    if /usr/bin/defaults read com.apple.dock persistent-apps 2>/dev/null | /usr/bin/grep -Fq "$app_path"; then
      return 0
    fi
    sleep 0.3
  done

  echo "Grok for macOS was not found in the Dock after updating Dock preferences." >&2
  return 1
}

if add_to_dock "$DEST"; then
  osascript <<'EOF'
display dialog "Grok for macOS is installed, open, and on your Dock.

Next time, click Grok for macOS on the Dock.

To open a shared chat, press Command+Shift+K and paste the link." buttons {"OK"} default button 1 with title "Grok for macOS"
EOF
else
  osascript <<'EOF'
display dialog "Grok for macOS is installed and open, but macOS did not add it to your Dock.

Open Applications and drag Grok for macOS onto the Dock to pin it.

To open a shared chat, press Command+Shift+K and paste the link." buttons {"OK"} default button 1 with title "Grok for macOS"
EOF
fi

osascript <<'EOF' >/dev/null 2>&1 || true
tell application "Terminal"
  close (every window whose name contains "Install Grok for macOS")
end tell
EOF
exit 0
