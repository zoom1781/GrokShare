#!/bin/bash
# Build a macOS .pkg that installs to /Applications and auto-opens GrokShare.
# Run on a Mac after a Release build.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="${1:-}"
OUT_DIR="$ROOT/dist"
SCRIPTS="$OUT_DIR/pkg-scripts"
COMPONENT="$OUT_DIR/GrokShare-component.pkg"
PKG="$OUT_DIR/GrokShare.pkg"
PAYLOAD="$OUT_DIR/pkg-payload"

if [[ -z "$APP" ]]; then
  for candidate in \
    "$ROOT/build/Release/GrokShare.app" \
    "$ROOT/DerivedData/Build/Products/Release/GrokShare.app"
  do
    if [[ -d "$candidate" ]]; then
      APP="$candidate"
      break
    fi
  done
fi

if [[ -z "${APP}" || ! -d "$APP" ]]; then
  echo "Usage: $0 /path/to/GrokShare.app" >&2
  exit 1
fi

rm -rf "$PAYLOAD" "$SCRIPTS"
mkdir -p "$PAYLOAD/Applications" "$SCRIPTS" "$OUT_DIR"
ditto "$APP" "$PAYLOAD/Applications/GrokShare.app"
/usr/bin/xattr -cr "$PAYLOAD" 2>/dev/null || true

cp "$ROOT/Scripts/pkg/postinstall" "$SCRIPTS/postinstall"
chmod 755 "$SCRIPTS/postinstall"

pkgbuild \
  --root "$PAYLOAD" \
  --scripts "$SCRIPTS" \
  --identifier "com.caedmoncrosby.GrokShare" \
  --version "1.0.0" \
  --install-location "/" \
  "$COMPONENT"

# Unsigned product archive (users may still need right-click Open on the .pkg once)
productbuild --package "$COMPONENT" "$PKG"
rm -f "$COMPONENT"

echo "Created $PKG"
echo "User flow: open the pkg → finish install → GrokShare launches by itself."
