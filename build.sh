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

# App icon. The PNGs in the appiconset already carry the iconset names (16 and 32 px are drawn
# for those sizes), and iconutil ships with macOS. Resources/Assets.car is the same pictures
# compiled ahead of time, so Xcode is still not needed here: without it macOS 27 draws the small
# sizes shrunk inside a second tile. After changing a picture, remake it on a Mac with Xcode:
#   xcrun actool Resources/Assets.xcassets --compile Resources --app-icon AppIcon \
#     --platform macosx --minimum-deployment-target 26.0 --output-partial-info-plist /tmp/p.plist
#   rm Resources/AppIcon.icns
ICONSET=build/AppIcon.iconset
rm -rf "$ICONSET"
mkdir -p "$ICONSET" "$APP/Contents/Resources"
cp Resources/Assets.xcassets/AppIcon.appiconset/icon_*.png "$ICONSET/"
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
cp Resources/Assets.car "$APP/Contents/Resources/Assets.car"

# Ad-hoc sign (TCC location attribution + SMAppService want a signed bundle).
codesign --force --sign - "$APP"

echo "Built $APP"
