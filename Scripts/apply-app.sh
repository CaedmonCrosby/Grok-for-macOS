#!/bin/bash
# Canonical replace/unlock for GrokShare.app.
# Usage: apply-app.sh <source.app> <dest.app> [--open]
set -euo pipefail

SRC="${1:?source .app required}"
DEST="${2:?dest .app required}"
DO_OPEN=0
if [[ "${3:-}" == "--open" ]]; then
  DO_OPEN=1
fi

if [[ ! -d "$SRC" ]]; then
  echo "apply-app: source missing: $SRC" >&2
  exit 1
fi

mkdir -p "$(dirname "$DEST")"
rm -rf "$DEST"
/usr/bin/ditto "$SRC" "$DEST"
/usr/bin/xattr -cr "$DEST" || true
/usr/bin/codesign --force --deep --sign - "$DEST" || true

if [[ "$DO_OPEN" -eq 1 ]]; then
  /usr/bin/open "$DEST"
fi
