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

echo "adopt-visible-app-name tests passed."
