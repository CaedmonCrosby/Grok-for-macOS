#!/bin/bash
# Double-click installer. Terminal runs this, unlocks Grok for macOS, and opens it.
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

osascript <<'EOF'
display dialog "Grok for macOS is installed and open.

You can find it in Applications. macOS may also show it in the Dock.

To open a shared chat, press Control+K and paste the link." buttons {"OK"} default button 1 with title "Grok for macOS"
EOF

osascript <<'EOF' >/dev/null 2>&1 || true
tell application "Terminal"
  close (every window whose name contains "Install Grok for macOS")
end tell
EOF
exit 0
