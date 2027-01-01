#!/bin/bash
# Renames a fake Grok.app to Grok for macOS.app. Does not need the Mac app.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ADOPT="$ROOT/Scripts/adopt-visible-app-name.sh"
WORKDIR="$(mktemp -d)"
cleanup() { rm -rf "$WORKDIR"; }
trap cleanup EXIT

fail() {
  echo "adopt-visible-app-name test failed: $1" >&2
  exit 1
}

make_app() {
  local app="$1"
  local bundle_id="$2"
  mkdir -p "$app/Contents/MacOS"
  cat > "$app/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key>
  <string>${bundle_id}</string>
</dict>
</plist>
EOF
  printf 'marker\n' > "$app/Contents/MacOS/Grok"
}

chmod +x "$ADOPT"

SRC="$WORKDIR/ours/Grok.app"
make_app "$SRC" "com.caedmoncrosby.Grok"
RESULT="$("$ADOPT" "$SRC")"
[[ "$RESULT" == "$WORKDIR/ours/Grok for macOS.app" ]] || fail "expected visible bundle path, got $RESULT"
[[ -d "$WORKDIR/ours/Grok for macOS.app" ]] || fail "visible bundle missing"
[[ ! -e "$WORKDIR/ours/Grok.app" ]] || fail "legacy bundle should be gone"

AGAIN="$("$ADOPT" "$WORKDIR/ours/Grok for macOS.app")"
[[ "$AGAIN" == "$WORKDIR/ours/Grok for macOS.app" ]] || fail "already renamed app should stay put"

OTHER="$WORKDIR/other/Grok.app"
make_app "$OTHER" "com.example.Other"
if "$ADOPT" "$OTHER" >/dev/null; then
  fail "another app must not be renamed"
fi
[[ -d "$OTHER" ]] || fail "other app should stay in place"

# A pin whose URL already points at the renamed app can still keep the old label.
VISIBLE="$WORKDIR/ours/Grok for macOS.app"
DOCK="$WORKDIR/dock.plist"
python3 - "$DOCK" "$WORKDIR/ours/Grok.app" "$VISIBLE" <<'PY'
import plistlib, sys
dock_path, legacy, visible = sys.argv[1:4]
def url(path):
    return "file://" + path + "/"
dock = {
    "persistent-apps": [{
        "tile-type": "file-tile",
        "tile-data": {
            "file-label": "Grok",
            "bundle-identifier": "com.caedmoncrosby.Grok",
            "file-data": {"_CFURLString": url(visible), "_CFURLStringType": 15},
            "book": b"stale",
        },
    }],
    "recent-apps": [{
        "tile-type": "file-tile",
        "tile-data": {
            "file-label": "Grok",
            "file-data": {"_CFURLString": url(legacy), "_CFURLStringType": 15},
        },
    }],
}
dock["persistent-apps"].append({
    "tile-type": "file-tile",
    "tile-data": {
        "file-label": "Safari",
        "bundle-identifier": "com.apple.Safari",
        "file-data": {"_CFURLString": "file:///Applications/Safari.app/", "_CFURLStringType": 15},
    },
})
with open(dock_path, "wb") as handle:
    plistlib.dump(dock, handle)
PY
ADOPT_DOCK_PLIST="$DOCK" "$ADOPT" "$VISIBLE" >/dev/null
python3 - "$DOCK" "$VISIBLE" <<'PY'
import plistlib, sys
dock_path, visible = sys.argv[1:3]
with open(dock_path, "rb") as handle:
    dock = plistlib.load(handle)
expected = "file://" + visible + "/"
for key in ("persistent-apps", "recent-apps"):
    tile = dock[key][0]["tile-data"]
    label = tile.get("file-label")
    url = tile.get("file-data", {}).get("_CFURLString")
    if label != "Grok for macOS":
        raise SystemExit(f"{key} label is {label!r}")
    if url != expected:
        raise SystemExit(f"{key} url is {url!r}")
    if "book" in tile:
        raise SystemExit(f"{key} still has a stale bookmark")
other = dock["persistent-apps"][1]["tile-data"]
if other.get("file-label") != "Safari":
    raise SystemExit("another Dock app was changed")
print("dock labels updated")
PY

echo "adopt-visible-app-name tests passed."
