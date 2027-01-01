#!/bin/bash
# Give an installed copy the visible name Grok for macOS.
# The update zip still contains Grok.app so the current updater can find it.
# Finder, the Dock, and permission prompts follow the bundle filename, so the
# installed copy is renamed to "Grok for macOS.app".
#
# Usage: adopt-visible-app-name.sh /path/to/Grok.app
# Prints the resulting app path.
set -euo pipefail

APP="${1:?app path required}"
VISIBLE_NAME="Grok for macOS.app"
BUNDLE_ID="com.caedmoncrosby.Grok"

bundle_id() {
  local app="$1"
  local plist="$app/Contents/Info.plist"
  if [[ -x /usr/libexec/PlistBuddy ]]; then
    /usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$plist" 2>/dev/null || true
  elif [[ -f "$plist" ]]; then
    grep -o 'com\.caedmoncrosby\.Grok' "$plist" | head -n 1 || true
  fi
}

retarget_dock() {
  local old_path="$1"
  local new_path="$2"
  [[ -x /usr/bin/defaults ]] || return 0
  local old_url="file://${old_path}/"
  local new_url="file://${new_path}/"
  local current
  current="$(/usr/bin/defaults read com.apple.dock persistent-apps 2>/dev/null || true)"
  [[ "$current" == *"$old_path"* ]] || return 0
  /usr/bin/python3 - "$old_url" "$new_url" <<'PY' || return 0
import plistlib, subprocess, sys
old_url, new_url = sys.argv[1], sys.argv[2]
raw = subprocess.check_output(["/usr/bin/defaults", "export", "com.apple.dock", "-"])
dock = plistlib.loads(raw)
changed = False
for tile in dock.get("persistent-apps", []):
    data = tile.get("tile-data", {}).get("file-data", {})
    if data.get("_CFURLString") == old_url:
        data["_CFURLString"] = new_url
        changed = True
if changed:
    subprocess.run(
        ["/usr/bin/defaults", "import", "com.apple.dock", "-"],
        input=plistlib.dumps(dock),
        check=True,
    )
PY
  /usr/bin/killall Dock >/dev/null 2>&1 || true
}

if [[ ! -d "$APP" ]]; then
  echo "adopt-visible-app-name: app missing: $APP" >&2
  exit 1
fi

id="$(bundle_id "$APP")"
if [[ "$id" != "$BUNDLE_ID" ]]; then
  echo "adopt-visible-app-name: unexpected bundle id in $APP: ${id:-none}" >&2
  exit 1
fi

base="$(basename "$APP")"
if [[ "$base" == "$VISIBLE_NAME" ]]; then
  printf '%s\n' "$APP"
  exit 0
fi

if [[ "$base" != "Grok.app" ]]; then
  printf '%s\n' "$APP"
  exit 0
fi

parent="$(cd "$(dirname "$APP")" && pwd)"
dest="$parent/$VISIBLE_NAME"

if [[ -e "$dest" ]]; then
  dest_id="$(bundle_id "$dest")"
  if [[ "$dest_id" != "$BUNDLE_ID" ]]; then
    echo "adopt-visible-app-name: $dest is not this app; leaving $APP in place" >&2
    printf '%s\n' "$APP"
    exit 0
  fi
  rm -rf "$dest"
fi

if ! mv "$APP" "$dest"; then
  echo "adopt-visible-app-name: could not rename $APP" >&2
  printf '%s\n' "$APP"
  exit 1
fi

retarget_dock "$parent/Grok.app" "$dest"
printf '%s\n' "$dest"
