#!/bin/bash
# One-icon disk image: big instructions in the background, one installer to double-click.
set -euo pipefail

STAGE="${1:?Usage: $0 /path/to/staged-folder /path/to/out.dmg}"
DMG="${2:?Usage: $0 /path/to/staged-folder /path/to/out.dmg}"
VOL="GrokShare"
WORKDIR="$(mktemp -d)"
TMP_DMG="$WORKDIR/pack.dmg"
MOUNT="/Volumes/GrokShare-$$"

cleanup() {
  if [[ -d "$MOUNT" ]] && mount | grep -q "$MOUNT"; then
    hdiutil detach "$MOUNT" >/dev/null 2>&1 || hdiutil detach -force "$MOUNT" >/dev/null 2>&1 || true
  fi
  sudo rmdir "$MOUNT" >/dev/null 2>&1 || true
  rm -rf "$WORKDIR"
}
trap cleanup EXIT

# /Volumes is root-only on the build machine.
sudo mkdir -p "$MOUNT"
sudo chown "$(id -u):$(id -g)" "$MOUNT"
SIZE_KB=$(du -sk "$STAGE" | awk '{print $1}')
SIZE_MB=$(( (SIZE_KB / 1024) + 80 ))

rm -f "$DMG"
hdiutil create -size "${SIZE_MB}m" -fs HFS+ -volname "$VOL" "$TMP_DMG" >/dev/null
hdiutil attach -readwrite -noverify -noautoopen -mountpoint "$MOUNT" "$TMP_DMG" >/dev/null

ditto "$STAGE" "$MOUNT/"
chmod +x "$MOUNT/Install GrokShare.command"
chflags hidden "$MOUNT/App" || true
/usr/bin/xattr -cr "$MOUNT" || true

ICON_PNG="$(cd "$(dirname "$0")/.." && pwd)/GrokShare/Resources/GrokAppIcon.png"
if [[ -f "$ICON_PNG" ]]; then
  osascript <<EOF || true
use framework "AppKit"
set image to current application's NSImage's alloc()'s initWithContentsOfFile:"${ICON_PNG}"
current application's NSWorkspace's sharedWorkspace()'s setIcon:image forFile:"${MOUNT}/Install GrokShare.command" options:0
EOF
fi

# Lay the window out so the only thing to click sits under the instructions.
osascript <<EOF || echo "Finder layout skipped"
tell application "Finder"
  tell disk "$VOL"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set bounds of container window to {200, 80, 1000, 580}
    set theView to icon view options of container window
    set arrangement of theView to not arranged
    set icon size of theView to 160
    try
      set background picture of theView to file ".background:background.png"
    end try
    set position of item "Install GrokShare.command" to {400, 300}
    try
      set extension hidden of item "Install GrokShare.command" to true
    end try
    update without registering applications
    delay 1
    close
    open
  end tell
end tell
EOF

chflags hidden "$MOUNT/.background" || true
sync
sleep 2

hdiutil detach "$MOUNT" >/dev/null
sudo rmdir "$MOUNT" >/dev/null 2>&1 || true
trap - EXIT
hdiutil convert "$TMP_DMG" -format UDZO -imagekey zlib-level=9 -o "$DMG" >/dev/null
rm -rf "$WORKDIR"
echo "Created $DMG"
