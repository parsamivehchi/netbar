#!/bin/bash
# Generate the Xcode project, build, test, launch NetBar, and capture screenshots.
# Intended for a Mac with Xcode (including a cloud Mac VM). Does not need a local
# developer Mac beyond this machine.
set -euo pipefail
cd "$(dirname "$0")/.."

if ! command -v xcodegen >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    brew install xcodegen
  else
    echo "xcodegen is required (brew install xcodegen)" >&2
    exit 1
  fi
fi

ARTIFACTS="${ARTIFACTS_DIR:-}"
if [[ -z "$ARTIFACTS" ]]; then
  if [[ -d /opt/cursor/artifacts ]]; then
    ARTIFACTS=/opt/cursor/artifacts
  else
    ARTIFACTS="$PWD/build/screenshots"
  fi
fi
mkdir -p "$ARTIFACTS" build

echo "==> xcodegen generate"
xcodegen generate

DEST='platform=macOS,arch=arm64'
DERIVED="$PWD/build/DerivedData"

echo "==> build"
xcodebuild -project NetBar.xcodeproj -scheme NetBar -configuration Debug \
  -destination "$DEST" -derivedDataPath "$DERIVED" build

echo "==> test"
xcodebuild -project NetBar.xcodeproj -scheme NetBar -configuration Debug \
  -destination "$DEST" -derivedDataPath "$DERIVED" test

APP="$DERIVED/Build/Products/Debug/NetBar.app"
if [[ ! -d "$APP" ]]; then
  echo "missing $APP" >&2
  exit 1
fi

echo "==> launch and screenshot"
# Privacy mode keeps live captures from showing network names or addresses.
# Write the unsandboxed prefs domain explicitly: a prior sandboxed run can make
# `defaults write com.parsa.netbar` land in the container instead.
mkdir -p "$HOME/Library/Preferences"
defaults write "$HOME/Library/Preferences/com.parsa.netbar" privacyMode -bool true
osascript -e 'tell application "NetBar" to quit' >/dev/null 2>&1 || true
pkill -x NetBar >/dev/null 2>&1 || true
sleep 1
open "$APP"

# Cold launch: wait until the status item is up, then a little longer so a click
# actually opens the panel (see docs/DESIGN-NOTES.md).
for _ in $(seq 1 20); do
  if osascript -e 'tell application "System Events" to tell process "NetBar" to get name of menu bar item 1 of menu bar 2' >/dev/null 2>&1; then
    break
  fi
  sleep 1
done
sleep 16

screencapture -x "$ARTIFACTS/netbar_menubar_live.png"

osascript -e 'tell application "System Events" to tell process "NetBar" to click menu bar item 1 of menu bar 2'
sleep 2
# If privacy did not load from defaults, turn the panel checkbox on before capture.
PRIVACY_ON="$(osascript -e 'tell application "System Events" to tell process "NetBar" to get value of checkbox 1 of group 1 of window 1' 2>/dev/null || echo 0)"
if [[ "$PRIVACY_ON" != "1" ]]; then
  osascript -e 'tell application "System Events" to tell process "NetBar" to click checkbox 1 of group 1 of window 1' >/dev/null
  sleep 1
fi
screencapture -x "$ARTIFACTS/netbar_panel_desktop.png"

# Capture the panel window itself when the window server still lists it.
WINDOW_ID="$(swift -e '
import Cocoa
let opts = CGWindowListOption(arrayLiteral: .optionOnScreenOnly)
guard let info = CGWindowListCopyWindowInfo(opts, kCGNullWindowID) as? [[String: Any]] else { exit(0) }
for w in info {
  let owner = w[kCGWindowOwnerName as String] as? String ?? ""
  let layer = w[kCGWindowLayer as String] as? Int ?? 0
  if owner == "NetBar", layer >= 100 {
    print(w[kCGWindowNumber as String] as? Int ?? 0)
    break
  }
}
' 2>/dev/null || true)"
if [[ -n "${WINDOW_ID}" && "${WINDOW_ID}" != "0" ]]; then
  screencapture -x -o -l "$WINDOW_ID" "$ARTIFACTS/netbar_panel_window.png"
fi

# Demo renders use synthetic fixture data only.
BIN="$APP/Contents/MacOS/NetBar"
NETBAR_DEMO=1 NETBAR_RENDER_PANEL="$ARTIFACTS/netbar_demo_panel.png" "$BIN"
NETBAR_DEMO=1 NETBAR_RENDER_LABEL="$ARTIFACTS/netbar_demo_menubar.png" "$BIN"

echo "Screenshots in $ARTIFACTS"
ls -la "$ARTIFACTS"/netbar_*.png
echo "verify.sh: ok"
