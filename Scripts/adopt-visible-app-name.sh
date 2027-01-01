#!/bin/bash
# Give an installed copy the visible name Grok for macOS.
# The update zip still contains Grok.app so the current updater can find it.
# Finder, the Dock, and permission prompts follow the bundle filename, so the
# installed copy is renamed to "Grok for macOS.app".
# Dock tiles also keep a stored file-label, so pinned and recent items are
# relabeled even when the pin URL already points at the renamed app.
#
# Usage: adopt-visible-app-name.sh /path/to/App.app
# Prints the resulting app path.
set -euo pipefail

APP="${1:?app path required}"
VISIBLE_NAME="Grok for macOS.app"
VISIBLE_LABEL="Grok for macOS"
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

repair_dock() {
  local new_path="$1"
  local legacy_path="$2"
  local dock_plist="${ADOPT_DOCK_PLIST:-}"
  local python=""
  if [[ -x /usr/bin/python3 ]]; then
    python="/usr/bin/python3"
  elif command -v python3 >/dev/null 2>&1; then
    python="$(command -v python3)"
  else
    return 0
  fi
  if [[ -z "$dock_plist" ]]; then
    [[ -x /usr/bin/defaults ]] || return 0
  fi
  "$python" - "$new_path" "$legacy_path" "$VISIBLE_LABEL" "$BUNDLE_ID" "$dock_plist" <<'PY' || return 0
import os, plistlib, subprocess, sys
from urllib.parse import unquote, urlparse

new_path, legacy_path, label, bundle_id, dock_plist = sys.argv[1:6]
home = os.path.expanduser("~")
known_paths = {
    legacy_path.rstrip("/"),
    new_path.rstrip("/"),
    "/Applications/Grok.app",
    "/Applications/Grok for macOS.app",
    os.path.join(home, "Applications", "Grok.app"),
    os.path.join(home, "Applications", "Grok for macOS.app"),
}

def normalize(url):
    if not url:
        return ""
    parsed = urlparse(url)
    path = unquote(parsed.path or url)
    return path.rstrip("/")

def tile_path(tile):
    data = tile.get("tile-data", {}).get("file-data", {})
    return normalize(data.get("_CFURLString", ""))

def is_our_tile(tile):
    data = tile.get("tile-data", {})
    if data.get("bundle-identifier") == bundle_id:
        return True
    return tile_path(tile) in known_paths

def dock_url(path):
    # Keep spaces unencoded so the installer can still find the pin by path.
    return "file://" + path.rstrip("/") + "/"

if dock_plist:
    with open(dock_plist, "rb") as handle:
        dock = plistlib.load(handle)
else:
    raw = subprocess.check_output(["/usr/bin/defaults", "export", "com.apple.dock", "-"])
    dock = plistlib.loads(raw)

changed = False
new_url = dock_url(new_path)
for key in ("persistent-apps", "recent-apps"):
    for tile in dock.get(key, []):
        if not is_our_tile(tile):
            continue
        data = tile.setdefault("tile-data", {})
        file_data = data.setdefault("file-data", {})
        tile_changed = False
        if file_data.get("_CFURLString") != new_url:
            file_data["_CFURLString"] = new_url
            file_data["_CFURLStringType"] = 15
            tile_changed = True
        if data.get("file-label") != label:
            data["file-label"] = label
            tile_changed = True
        if data.get("bundle-identifier") != bundle_id:
            data["bundle-identifier"] = bundle_id
            tile_changed = True
        if tile_changed and "book" in data:
            # A stale bookmark can keep the old Dock name after the URL changes.
            del data["book"]
        if tile_changed:
            changed = True

if not changed:
    raise SystemExit(0)

if dock_plist:
    with open(dock_plist, "wb") as handle:
        plistlib.dump(dock, handle)
else:
    subprocess.run(
        ["/usr/bin/defaults", "import", "com.apple.dock", "-"],
        input=plistlib.dumps(dock),
        check=True,
    )
    subprocess.run(["/usr/bin/killall", "Dock"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
PY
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
parent="$(cd "$(dirname "$APP")" && pwd)"
dest="$parent/$VISIBLE_NAME"
legacy="$parent/Grok.app"

if [[ "$base" == "$VISIBLE_NAME" ]]; then
  repair_dock "$dest" "$legacy"
  printf '%s\n' "$APP"
  exit 0
fi

if [[ "$base" != "Grok.app" ]]; then
  printf '%s\n' "$APP"
  exit 0
fi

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

repair_dock "$dest" "$legacy"
printf '%s\n' "$dest"
