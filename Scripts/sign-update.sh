#!/bin/bash
# Sign Grok.app.zip with the Ed25519 update key.
# Writes <zip>.sig as a one-line base64 signature of the zip's SHA-256 digest.
#
# Required:
#   UPDATE_SIGNING_PRIVATE_KEY  PEM private key, or a path to that PEM file
# Optional:
#   UPDATE_SIGNING_PUBLIC_KEY_FILE  defaults to Grok/update-signing-public-key.txt
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ZIP="${1:-}"
PUBLIC_KEY_FILE="${UPDATE_SIGNING_PUBLIC_KEY_FILE:-$ROOT/Grok/update-signing-public-key.txt}"

if [[ -z "$ZIP" || ! -f "$ZIP" ]]; then
  echo "Usage: $0 /path/to/Grok.app.zip" >&2
  exit 1
fi

if [[ -z "${UPDATE_SIGNING_PRIVATE_KEY:-}" ]]; then
  echo "UPDATE_SIGNING_PRIVATE_KEY is not set. Add that GitHub Actions secret before publishing." >&2
  exit 1
fi

if [[ ! -f "$PUBLIC_KEY_FILE" ]]; then
  echo "Missing public key file: $PUBLIC_KEY_FILE" >&2
  exit 1
fi

WORKDIR="$(mktemp -d)"
cleanup() { rm -rf "$WORKDIR"; }
trap cleanup EXIT

PRIVATE_KEY_FILE="$WORKDIR/update-private.pem"
if [[ -f "$UPDATE_SIGNING_PRIVATE_KEY" ]]; then
  cp "$UPDATE_SIGNING_PRIVATE_KEY" "$PRIVATE_KEY_FILE"
else
  printf '%s\n' "$UPDATE_SIGNING_PRIVATE_KEY" > "$PRIVATE_KEY_FILE"
fi
chmod 600 "$PRIVATE_KEY_FILE"

PUBLIC_FROM_PRIVATE="$WORKDIR/from-private.pub.pem"
if ! openssl pkey -in "$PRIVATE_KEY_FILE" -pubout -out "$PUBLIC_FROM_PRIVATE" >/dev/null 2>&1; then
  echo "UPDATE_SIGNING_PRIVATE_KEY is not a usable Ed25519 private key." >&2
  exit 1
fi

python3 - "$PUBLIC_KEY_FILE" "$PUBLIC_FROM_PRIVATE" <<'PY'
import base64, pathlib, subprocess, sys

public_file = pathlib.Path(sys.argv[1])
from_private = pathlib.Path(sys.argv[2])

committed = None
for raw in public_file.read_text().splitlines():
    line = raw.strip()
    if line and not line.startswith("#"):
        committed = line
        break
if not committed:
    print("The update public key file has no key yet. Generate one with Scripts/generate-update-signing-key.sh and commit the public key.", file=sys.stderr)
    sys.exit(1)

try:
    committed_bytes = base64.b64decode(committed, validate=True)
except Exception:
    print("The committed update public key is not valid base64.", file=sys.stderr)
    sys.exit(1)
if len(committed_bytes) != 32:
    print("The committed update public key must decode to 32 bytes.", file=sys.stderr)
    sys.exit(1)

der = subprocess.check_output(["openssl", "pkey", "-pubin", "-in", str(from_private), "-outform", "DER"])
derived = der[-32:]
if derived != committed_bytes:
    print("UPDATE_SIGNING_PRIVATE_KEY does not match the committed update public key.", file=sys.stderr)
    sys.exit(1)
PY

DIGEST="$WORKDIR/digest.bin"
SIG_BIN="$WORKDIR/sig.bin"
openssl dgst -sha256 -binary -out "$DIGEST" "$ZIP"
openssl pkeyutl -sign -inkey "$PRIVATE_KEY_FILE" -rawin -in "$DIGEST" -out "$SIG_BIN"

SIG_FILE="${ZIP}.sig"
base64 < "$SIG_BIN" | tr -d '\n' > "$SIG_FILE"
printf '\n' >> "$SIG_FILE"

"$ROOT/Scripts/verify-update.sh" "$ZIP" "$SIG_FILE" "$PUBLIC_KEY_FILE"
echo "Wrote $SIG_FILE"
