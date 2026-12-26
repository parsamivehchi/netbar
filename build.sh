#!/bin/bash
# Build NetBar.app with the CommandLineTools toolchain (no Xcode required).
# On a machine with full Xcode, `xcodegen generate` + xcodebuild also works (project.yml).
set -euo pipefail
cd "$(dirname "$0")"

APP=build/NetBar.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"

swiftc -O -parse-as-library \
  -target arm64-apple-macos26.0 \
  Sources/*.swift Sources/*/*.swift \
  -o "$APP/Contents/MacOS/NetBar"

cp Info.plist "$APP/Contents/Info.plist"

# App icon: iconutil ships with macOS, so no Xcode is needed here either. The PNGs in the
# appiconset already carry the iconset names (16 and 32 px are drawn for those sizes).
ICONSET=build/AppIcon.iconset
rm -rf "$ICONSET"
mkdir -p "$ICONSET" "$APP/Contents/Resources"
cp Resources/Assets.xcassets/AppIcon.appiconset/icon_*.png "$ICONSET/"
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

# Ad-hoc sign (TCC location attribution + SMAppService want a signed bundle).
codesign --force --sign - "$APP"

echo "Built $APP"
