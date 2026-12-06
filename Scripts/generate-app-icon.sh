#!/bin/bash
set -euo pipefail

SOURCE="${SRCROOT}/Grok/Resources/GrokAppIcon.png"
OUTPUT_DIR="${SRCROOT}/Grok/Assets.xcassets/AppIcon.appiconset"

mkdir -p "$OUTPUT_DIR"
while IFS=' ' read -r name size; do
  /usr/bin/sips -z "$size" "$size" "$SOURCE" --out "$OUTPUT_DIR/icon-$name.png" >/dev/null
done <<'SIZES'
16 16
16@2x 32
32 32
32@2x 64
128 128
128@2x 256
256 256
256@2x 512
512 512
512@2x 1024
SIZES
