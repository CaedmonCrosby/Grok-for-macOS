#!/bin/bash
# Linux/macOS tests for safe app replacement. Does not need the Mac app.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APPLY="$ROOT/Scripts/apply-app.sh"
WORKDIR="$(mktemp -d)"
cleanup() {
  chmod -R u+w "$WORKDIR" 2>/dev/null || true
  rm -rf "$WORKDIR"
}
trap cleanup EXIT

fail() {
  echo "apply-app test failed: $1" >&2
  exit 1
}

make_app() {
  local app="$1"
  local marker="$2"
  mkdir -p "$app/Contents/MacOS"
  cat > "$app/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key>
  <string>com.caedmoncrosby.Grok</string>
</dict>
</plist>
EOF
  printf '%s\n' "$marker" > "$app/Contents/MacOS/Grok"
  printf '%s\n' "$marker" > "$app/marker.txt"
}

assert_marker() {
  local app="$1"
  local expected="$2"
  [[ -d "$app" ]] || fail "missing $app"
  local actual
  actual="$(cat "$app/marker.txt")"
  [[ "$actual" == "$expected" ]] || fail "$app has marker '$actual', expected '$expected'"
}

chmod +x "$APPLY"

# Successful replace keeps the new app and removes the old marker.
SRC="$WORKDIR/success/new/Grok.app"
DEST="$WORKDIR/success/Grok.app"
make_app "$SRC" "new"
make_app "$DEST" "old"
"$APPLY" "$SRC" "$DEST"
assert_marker "$DEST" "new"
[[ ! -e "${DEST}.incoming" ]] || fail "incoming leftover after success"
[[ ! -e "${DEST}.previous" ]] || fail "previous leftover after success"

# Copy failure must leave the working app untouched.
# apply-app.sh copies with /usr/bin/ditto on macOS and cp only when ditto is absent,
# so make the destination folder unwritable instead of stubbing one copy tool.
SRC="$WORKDIR/copyfail/new/Grok.app"
DEST="$WORKDIR/copyfail/install/Grok.app"
make_app "$SRC" "new"
make_app "$DEST" "old"
chmod a-w "$WORKDIR/copyfail/install"
if "$APPLY" "$SRC" "$DEST"; then
  chmod u+w "$WORKDIR/copyfail/install"
  fail "copy failure should not succeed"
fi
chmod u+w "$WORKDIR/copyfail/install"
assert_marker "$DEST" "old"
[[ ! -e "${DEST}.incoming" ]] || fail "failed copy should remove the incomplete incoming app"

# A bad source must not delete the working app.
SRC="$WORKDIR/badsrc/new/Grok.app"
DEST="$WORKDIR/badsrc/Grok.app"
mkdir -p "$SRC"
make_app "$DEST" "old"
if "$APPLY" "$SRC" "$DEST"; then
  fail "invalid source should not succeed"
fi
assert_marker "$DEST" "old"

# Stage then finish matches the updater path.
SRC="$WORKDIR/stage/new/Grok.app"
DEST="$WORKDIR/stage/Grok.app"
make_app "$SRC" "new"
make_app "$DEST" "old"
"$APPLY" --stage "$SRC" "$DEST"
assert_marker "$DEST" "old"
assert_marker "${DEST}.incoming" "new"
"$APPLY" --finish "$DEST"
assert_marker "$DEST" "new"

echo "apply-app tests passed."
