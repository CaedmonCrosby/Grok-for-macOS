#!/bin/bash
# Create an Ed25519 update signing key pair.
# Prints the public key to commit. Writes the private key only to the path you choose.
# Never commit the private key. Store a backup, then add the private key as the
# GitHub Actions secret UPDATE_SIGNING_PRIVATE_KEY.
set -euo pipefail

PRIVATE_KEY_PATH="${1:-}"
if [[ -z "$PRIVATE_KEY_PATH" ]]; then
  echo "Usage: $0 /absolute/path/outside-the-repo/grok-update-private.pem" >&2
  exit 1
fi

if [[ -e "$PRIVATE_KEY_PATH" ]]; then
  echo "Refusing to overwrite $PRIVATE_KEY_PATH" >&2
  exit 1
fi

mkdir -p "$(dirname "$PRIVATE_KEY_PATH")"
umask 077
openssl genpkey -algorithm ED25519 -out "$PRIVATE_KEY_PATH"
chmod 600 "$PRIVATE_KEY_PATH"

PUBLIC_B64="$(
  openssl pkey -in "$PRIVATE_KEY_PATH" -pubout -outform DER | tail -c 32 | base64 | tr -d '\n'
)"

cat <<EOF
Public key (commit this as the only non-comment line in Grok/update-signing-public-key.txt):
$PUBLIC_B64

Private key written to:
$PRIVATE_KEY_PATH

Keep a backup of that private key. If it is lost, installed copies cannot accept later updates.

Add the private key as a GitHub Actions secret named:
UPDATE_SIGNING_PRIVATE_KEY

Do not commit the private key.
EOF
