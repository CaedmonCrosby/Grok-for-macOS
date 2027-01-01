#!/bin/bash
# Signs and verifies a throwaway zip. Does not use or create the production key.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORKDIR="$(mktemp -d)"
cleanup() { rm -rf "$WORKDIR"; }
trap cleanup EXIT

fail() {
  echo "sign-update test failed: $1" >&2
  exit 1
}

PRIVATE_KEY="UPDATE_SIGNING_PRIVATE_KEY"
unset UPDATE_SIGNING_PRIVATE_KEY || true

"$ROOT/Scripts/generate-update-signing-key.sh" "$WORKDIR/test-private.pem" > "$WORKDIR/generate.out"
PUBLIC_KEY="$(awk '/^[A-Za-z0-9+\/=]+$/ { print; exit }' "$WORKDIR/generate.out")"
[[ -n "$PUBLIC_KEY" ]] || fail "generate script did not print a public key"
printf '# test key\n%s\n' "$PUBLIC_KEY" > "$WORKDIR/public.txt"

printf 'fake grok zip\n' > "$WORKDIR/Grok.app.zip"
if UPDATE_SIGNING_PUBLIC_KEY_FILE="$WORKDIR/public.txt" "$ROOT/Scripts/sign-update.sh" "$WORKDIR/Grok.app.zip"; then
  fail "signing without a private key should fail"
fi

export UPDATE_SIGNING_PRIVATE_KEY
UPDATE_SIGNING_PRIVATE_KEY="$(cat "$WORKDIR/test-private.pem")"
UPDATE_SIGNING_PUBLIC_KEY_FILE="$WORKDIR/public.txt" "$ROOT/Scripts/sign-update.sh" "$WORKDIR/Grok.app.zip"
"$ROOT/Scripts/verify-update.sh" "$WORKDIR/Grok.app.zip" "$WORKDIR/Grok.app.zip.sig" "$WORKDIR/public.txt"

printf 'tampered\n' >> "$WORKDIR/Grok.app.zip"
if "$ROOT/Scripts/verify-update.sh" "$WORKDIR/Grok.app.zip" "$WORKDIR/Grok.app.zip.sig" "$WORKDIR/public.txt"; then
  fail "tampered zip should fail verification"
fi

# A second throwaway key must not verify the first signature.
printf 'fake grok zip\n' > "$WORKDIR/Grok.app.zip"
"$ROOT/Scripts/generate-update-signing-key.sh" "$WORKDIR/other-private.pem" > "$WORKDIR/other.out"
OTHER_PUBLIC="$(awk '/^[A-Za-z0-9+\/=]+$/ { print; exit }' "$WORKDIR/other.out")"
printf '%s\n' "$OTHER_PUBLIC" > "$WORKDIR/other-public.txt"
if "$ROOT/Scripts/verify-update.sh" "$WORKDIR/Grok.app.zip" "$WORKDIR/Grok.app.zip.sig" "$WORKDIR/other-public.txt"; then
  fail "signature from a different key should fail"
fi

echo "sign-update tests passed."
