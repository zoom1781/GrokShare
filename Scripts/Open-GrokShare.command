#!/bin/bash
# Clears the download quarantine flag and opens GrokShare.
# Double-click this file (or run it from Terminal) after unzipping a release.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP=""

for candidate in \
  "$ROOT/GrokShare.app" \
  "$ROOT/build/Release/GrokShare.app" \
  "$ROOT/build/Debug/GrokShare.app" \
  "/Applications/GrokShare.app"
do
  if [[ -d "$candidate" ]]; then
    APP="$candidate"
    break
  fi
done

if [[ -z "$APP" ]]; then
  osascript -e 'display alert "GrokShare not found" message "Place GrokShare.app next to the Scripts folder, in /Applications, or build it from Xcode first." as critical'
  exit 1
fi

# Remove Gatekeeper quarantine so Launch Services treats the app as user-approved.
/usr/bin/xattr -cr "$APP" 2>/dev/null || true

# Open without bringing Terminal to the front longer than needed.
/usr/bin/open "$APP"

# Close this Terminal window if we were double-clicked as a .command
osascript -e 'tell application "Terminal" to close (first window whose name contains "Open-GrokShare")' >/dev/null 2>&1 || true
exit 0
