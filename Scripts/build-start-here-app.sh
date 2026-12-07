#!/bin/bash
# Builds a double-clickable macOS .app installer (no Xcode needed).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:?Usage: $0 /path/to/1. START HERE - Install GrokShare.app}"
SRC="$ROOT/Scripts/StartHereApp"
ICON_PNG="$ROOT/GrokShare/Resources/GrokAppIcon.png"

rm -rf "$OUT"
mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources"
cp "$SRC/Info.plist" "$OUT/Contents/Info.plist"
cp "$SRC/install" "$OUT/Contents/MacOS/install"
chmod +x "$OUT/Contents/MacOS/install"
printf 'APPL????' > "$OUT/Contents/PkgInfo"

# Official Grok app icon on the installer so it is obvious in the DMG
if [[ -f "$ICON_PNG" ]] && command -v sips >/dev/null 2>&1 && command -v iconutil >/dev/null 2>&1; then
  ICONSET="$(mktemp -d)/AppIcon.iconset"
  mkdir -p "$ICONSET"
  for size in 16 32 128 256 512; do
    sips -z "$size" "$size" "$ICON_PNG" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
    dub=$((size * 2))
    sips -z "$dub" "$dub" "$ICON_PNG" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
  done
  iconutil -c icns "$ICONSET" -o "$OUT/Contents/Resources/AppIcon.icns"
  rm -rf "$(dirname "$ICONSET")"
elif [[ -f "$ICON_PNG" ]]; then
  cp "$ICON_PNG" "$OUT/Contents/Resources/AppIcon.png"
fi

echo "Built $OUT"
