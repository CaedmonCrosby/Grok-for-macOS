#!/bin/bash
# Verify a Grok.app.zip signature against the committed Ed25519 public key.
# Usage: verify-update.sh <zip> [sig] [public-key-file]
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ZIP="${1:-}"
SIG="${2:-${ZIP}.sig}"
PUBLIC_KEY_FILE="${3:-$ROOT/Grok/update-signing-public-key.txt}"

if [[ -z "$ZIP" || ! -f "$ZIP" ]]; then
  echo "Usage: $0 /path/to/Grok.app.zip [signature] [public-key-file]" >&2
  exit 1
fi
if [[ ! -f "$SIG" ]]; then
  echo "Missing update signature: $SIG" >&2
  exit 1
fi
if [[ ! -f "$PUBLIC_KEY_FILE" ]]; then
  echo "Missing public key file: $PUBLIC_KEY_FILE" >&2
  exit 1
fi

WORKDIR="$(mktemp -d)"
cleanup() { rm -rf "$WORKDIR"; }
trap cleanup EXIT

python3 - "$PUBLIC_KEY_FILE" "$SIG" "$WORKDIR" <<'PY'
import base64, pathlib, sys

public_file = pathlib.Path(sys.argv[1])
sig_file = pathlib.Path(sys.argv[2])
work = pathlib.Path(sys.argv[3])

def first_value(path):
    for raw in path.read_text().splitlines():
        line = raw.strip()
        if line and not line.startswith("#"):
            return line
    return None

public_b64 = first_value(public_file)
sig_b64 = first_value(sig_file)
if not public_b64:
    print("The update public key file has no key.", file=sys.stderr)
    sys.exit(1)
if not sig_b64:
    print("The update signature file is empty.", file=sys.stderr)
    sys.exit(1)

try:
    public = base64.b64decode(public_b64, validate=True)
    signature = base64.b64decode(sig_b64, validate=True)
except Exception:
    print("The update public key or signature is not valid base64.", file=sys.stderr)
    sys.exit(1)
if len(public) != 32:
    print("The update public key must decode to 32 bytes.", file=sys.stderr)
    sys.exit(1)
if len(signature) != 64:
    print("The update signature must decode to 64 bytes.", file=sys.stderr)
    sys.exit(1)

# SubjectPublicKeyInfo prefix for a raw Ed25519 public key.
spki_prefix = bytes.fromhex("302a300506032b6570032100")
(work / "pub.der").write_bytes(spki_prefix + public)
(work / "sig.bin").write_bytes(signature)
PY

openssl pkey -pubin -inform DER -in "$WORKDIR/pub.der" -out "$WORKDIR/pub.pem" >/dev/null
openssl dgst -sha256 -binary -out "$WORKDIR/digest.bin" "$ZIP"
openssl pkeyutl -verify -pubin -inkey "$WORKDIR/pub.pem" -rawin -in "$WORKDIR/digest.bin" -sigfile "$WORKDIR/sig.bin" >/dev/null
echo "Update signature is valid."
