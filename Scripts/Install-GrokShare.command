#!/bin/bash
# Double-click installer. Terminal (signed by Apple) runs this, then this
# unlocks GrokShare, opens it, and pins it to the Dock. Dialogs only.
LOG="${HOME}/Library/Logs/GrokShare-install.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1
echo "---- $(date) ----"

osascript -e 'tell application "Terminal" to set miniaturized of front window to true' >/dev/null 2>&1 || true

fail() {
  osascript <<EOF
display alert "GrokShare could not finish installing" message "$1" as critical
EOF
  exit 1
}

HERE="$(cd "$(dirname "$0")" && pwd)"
SRC=""
for candidate in \
  "$HERE/App/GrokShare.app" \
  "$HERE/GrokShare.app" \
  "$HERE/../App/GrokShare.app" \
  "$HERE/../build/Release/GrokShare.app"
do
  if [[ -d "$candidate" ]]; then
    SRC="$candidate"
    break
  fi
done

if [[ -z "$SRC" ]]; then
  fail "The GrokShare app was not next to this installer. Open the GrokShare disk image again and double-click Install GrokShare."
fi

osascript -e 'display notification "Installing GrokShare…" with title "GrokShare"' >/dev/null 2>&1 || true

# Quit an old copy so we can replace it.
osascript -e 'tell application "GrokShare" to quit' >/dev/null 2>&1 || true
sleep 0.4

install_to() {
  local dest="$1"
  rm -rf "$dest"
  /usr/bin/ditto "$SRC" "$dest" || return 1
  /usr/bin/xattr -cr "$dest" || true
  return 0
}

DEST="/Applications/GrokShare.app"
if ! install_to "$DEST"; then
  mkdir -p "${HOME}/Applications"
  DEST="${HOME}/Applications/GrokShare.app"
  install_to "$DEST" || fail "Could not copy GrokShare into Applications. Drag is not required — try again, or restart the Mac and double-click Install GrokShare once more."
fi

# Ad-hoc signature keeps Apple Silicon from killing an unsigned app.
if ! /usr/bin/codesign -dv "$DEST" >/dev/null 2>&1; then
  /usr/bin/codesign --force --deep --sign - "$DEST" || true
fi

# Unlock + open first. After this, Dock clicks just launch the app.
if ! /usr/bin/open "$DEST"; then
  fail "GrokShare is installed, but the Mac still blocked it.

Open System Settings.
Click Privacy & Security.
Scroll down and click Open Anyway.
Then click Open."
fi

# Pin to Dock after a successful open (skip if already there).
add_to_dock() {
  local app_path="$1"
  local url="file://${app_path}/"
  local plist="${HOME}/Library/Preferences/com.apple.dock.plist"

  if [[ -f "$plist" ]] && /usr/bin/defaults read com.apple.dock persistent-apps 2>/dev/null | /usr/bin/grep -q "GrokShare.app"; then
    echo "Dock already has GrokShare"
    return 0
  fi

  /usr/bin/defaults write com.apple.dock persistent-apps -array-add "\
<dict>\
  <key>tile-data</key>\
  <dict>\
    <key>file-data</key>\
    <dict>\
      <key>_CFURLString</key>\
      <string>${url}</string>\
      <key>_CFURLStringType</key>\
      <integer>15</integer>\
    </dict>\
  </dict>\
  <key>tile-type</key>\
  <string>file-tile</string>\
</dict>"

  /usr/bin/killall Dock >/dev/null 2>&1 || true
  echo "Added GrokShare to Dock"
}

add_to_dock "$DEST" || true

osascript <<'EOF'
display dialog "GrokShare is installed, open, and on your Dock.

Next time, click GrokShare on the Dock.

To open a shared chat, press Control+K and paste the link." buttons {"OK"} default button 1 with title "GrokShare"
EOF

osascript <<'EOF' >/dev/null 2>&1 || true
tell application "Terminal"
  close (every window whose name contains "Install GrokShare")
end tell
EOF
exit 0
