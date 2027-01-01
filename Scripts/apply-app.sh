#!/bin/bash
# Canonical replace/unlock for Grok.app.
# Never deletes the working app until the new copy is in place and checked.
#
# Usage:
#   apply-app.sh <source.app> <dest.app> [--open]
#   apply-app.sh --stage <source.app> <dest.app>
#   apply-app.sh --finish <dest.app> [--open]
set -euo pipefail

copy_app() {
  local src="$1"
  local dest="$2"
  if [[ -x /usr/bin/ditto ]]; then
    /usr/bin/ditto "$src" "$dest"
  elif command -v ditto >/dev/null 2>&1; then
    ditto "$src" "$dest"
  else
    cp -R "$src" "$dest"
  fi
}

clear_attrs() {
  local app="$1"
  if [[ -x /usr/bin/xattr ]]; then
    /usr/bin/xattr -cr "$app" || true
  elif command -v xattr >/dev/null 2>&1; then
    xattr -cr "$app" || true
  fi
}

adhoc_sign() {
  local app="$1"
  if [[ -x /usr/bin/codesign ]]; then
    /usr/bin/codesign --force --deep --sign - "$app" || true
  elif command -v codesign >/dev/null 2>&1; then
    codesign --force --deep --sign - "$app" || true
  fi
}

open_app() {
  local app="$1"
  if [[ -x /usr/bin/open ]]; then
    /usr/bin/open "$app"
  elif command -v open >/dev/null 2>&1; then
    open "$app"
  fi
}

bundle_id() {
  local app="$1"
  local plist="$app/Contents/Info.plist"
  if [[ -x /usr/libexec/PlistBuddy ]]; then
    /usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$plist" 2>/dev/null || true
  elif [[ -f "$plist" ]]; then
    grep -o 'com\.caedmoncrosby\.Grok' "$plist" | head -n 1 || true
  fi
}

check_app() {
  local app="$1"
  if [[ ! -d "$app" ]]; then
    echo "apply-app: app missing: $app" >&2
    return 1
  fi
  if [[ ! -f "$app/Contents/Info.plist" ]]; then
    echo "apply-app: Info.plist missing in $app" >&2
    return 1
  fi
  if [[ ! -d "$app/Contents/MacOS" ]]; then
    echo "apply-app: MacOS folder missing in $app" >&2
    return 1
  fi
  local exe
  exe="$(find "$app/Contents/MacOS" -type f 2>/dev/null | head -n 1 || true)"
  if [[ -z "$exe" ]]; then
    echo "apply-app: executable missing in $app" >&2
    return 1
  fi
  local id
  id="$(bundle_id "$app")"
  if [[ "$id" != "com.caedmoncrosby.Grok" ]]; then
    echo "apply-app: unexpected bundle id in $app: ${id:-none}" >&2
    return 1
  fi
}

stage_app() {
  local src="$1"
  local dest="$2"
  local incoming="${dest}.incoming"

  if [[ ! -d "$src" ]]; then
    echo "apply-app: source missing: $src" >&2
    return 1
  fi
  if ! check_app "$src"; then
    echo "apply-app: source app failed the check; leaving $dest in place" >&2
    return 1
  fi

  mkdir -p "$(dirname "$dest")"
  rm -rf "$incoming"
  if ! copy_app "$src" "$incoming"; then
    rm -rf "$incoming"
    echo "apply-app: copy failed; leaving $dest in place" >&2
    return 1
  fi
  if ! check_app "$incoming"; then
    rm -rf "$incoming"
    echo "apply-app: copied app failed the check; leaving $dest in place" >&2
    return 1
  fi

  clear_attrs "$incoming"
  adhoc_sign "$incoming"
}

finish_app() {
  local dest="$1"
  local incoming="${dest}.incoming"
  local previous="${dest}.previous"

  if [[ ! -d "$incoming" ]]; then
    echo "apply-app: staged app missing: $incoming" >&2
    return 1
  fi

  rm -rf "$previous"
  if [[ -e "$dest" ]]; then
    if ! mv "$dest" "$previous"; then
      echo "apply-app: could not set aside the current app; leaving it in place" >&2
      return 1
    fi
  fi

  if ! mv "$incoming" "$dest"; then
    echo "apply-app: could not put the new app in place" >&2
    if [[ -e "$previous" && ! -e "$dest" ]]; then
      mv "$previous" "$dest" || true
    fi
    return 1
  fi

  if ! check_app "$dest"; then
    echo "apply-app: new app failed the check after it was put in place" >&2
    rm -rf "$dest"
    if [[ -e "$previous" ]]; then
      mv "$previous" "$dest" || true
    fi
    return 1
  fi

  rm -rf "$previous"
}

restore_if_needed() {
  local dest="$1"
  local previous="${dest}.previous"
  if [[ ! -e "$dest" && -e "$previous" ]]; then
    mv "$previous" "$dest" || true
  fi
}

MODE="replace"
SRC=""
DEST=""
DO_OPEN=0

if [[ "${1:-}" == "--stage" ]]; then
  MODE="stage"
  SRC="${2:?source .app required}"
  DEST="${3:?dest .app required}"
elif [[ "${1:-}" == "--finish" ]]; then
  MODE="finish"
  DEST="${2:?dest .app required}"
  if [[ "${3:-}" == "--open" ]]; then
    DO_OPEN=1
  fi
else
  SRC="${1:?source .app required}"
  DEST="${2:?dest .app required}"
  if [[ "${3:-}" == "--open" ]]; then
    DO_OPEN=1
  fi
fi

case "$MODE" in
  stage)
    stage_app "$SRC" "$DEST"
    ;;
  finish)
    if ! finish_app "$DEST"; then
      restore_if_needed "$DEST"
      exit 1
    fi
    if [[ "$DO_OPEN" -eq 1 ]]; then
      open_app "$DEST"
    fi
    ;;
  replace)
    if ! stage_app "$SRC" "$DEST"; then
      restore_if_needed "$DEST"
      exit 1
    fi
    if ! finish_app "$DEST"; then
      restore_if_needed "$DEST"
      exit 1
    fi
    if [[ "$DO_OPEN" -eq 1 ]]; then
      open_app "$DEST"
    fi
    ;;
esac
