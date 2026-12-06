#!/bin/bash
# Builds a double-clickable macOS .app installer (no Xcode needed).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:?Usage: $0 /path/to/1. START HERE - Install GrokShare.app}"
SRC="$ROOT/Scripts/StartHereApp"

rm -rf "$OUT"
mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources"
cp "$SRC/Info.plist" "$OUT/Contents/Info.plist"
cp "$SRC/install" "$OUT/Contents/MacOS/install"
chmod +x "$OUT/Contents/MacOS/install"

# PkgInfo marks this as an application package
printf 'APPL????' > "$OUT/Contents/PkgInfo"

echo "Built $OUT"
