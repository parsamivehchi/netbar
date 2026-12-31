#!/bin/bash
# Archive NetBar for Mac TestFlight / the Mac App Store and upload with altool.
#
# Requires App Sandbox (Mac TestFlight uses App Store builds). Signing uses
# automatic provisioning for team K7K67WU5T3. App Store Connect API auth comes
# from the environment; this script never prints those values.
#
# Env (all required to archive+upload):
#   APP_STORE_CONNECT_API_KEY_ID
#   APP_STORE_CONNECT_ISSUER_ID
#   APP_STORE_CONNECT_API_KEY_P8   PEM contents of the .p8 key
#
# Optional:
#   SKIP_UPLOAD=1   archive and export only
set -euo pipefail
cd "$(dirname "$0")/.."

TEAM_ID="K7K67WU5T3"
BUNDLE_ID="com.parsa.netbar"

need() {
  local name="$1"
  if [[ -z "${!name:-}" ]]; then
    echo "$name is not set; refusing to archive or upload." >&2
    exit 1
  fi
}

need APP_STORE_CONNECT_API_KEY_ID
need APP_STORE_CONNECT_ISSUER_ID
need APP_STORE_CONNECT_API_KEY_P8

if ! command -v xcodegen >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    brew install xcodegen
  else
    echo "xcodegen is required (brew install xcodegen)" >&2
    exit 1
  fi
fi

WORKDIR="$PWD/build/testflight"
ARCHIVE="$WORKDIR/NetBar.xcarchive"
EXPORT_DIR="$WORKDIR/export"
KEY_DIR="$WORKDIR/private_keys"
KEY_FILE="$KEY_DIR/AuthKey_${APP_STORE_CONNECT_API_KEY_ID}.p8"
EXPORT_PLIST="$WORKDIR/ExportOptions.plist"

cleanup() {
  rm -f "$KEY_FILE"
}
trap cleanup EXIT

rm -rf "$WORKDIR"
mkdir -p "$KEY_DIR" "$EXPORT_DIR"
# Restrictive perms; the key never goes on argv.
umask 077
printf '%s\n' "$APP_STORE_CONNECT_API_KEY_P8" > "$KEY_FILE"

echo "==> xcodegen generate"
xcodegen generate

echo "==> archive (automatic signing, App Sandbox)"
xcodebuild -project NetBar.xcodeproj -scheme NetBar -configuration Release \
  -destination 'generic/platform=macOS' \
  -archivePath "$ARCHIVE" \
  -derivedDataPath "$PWD/build/DerivedData-Release" \
  -allowProvisioningUpdates \
  -authenticationKeyPath "$KEY_FILE" \
  -authenticationKeyID "$APP_STORE_CONNECT_API_KEY_ID" \
  -authenticationKeyIssuerID "$APP_STORE_CONNECT_ISSUER_ID" \
  DEVELOPMENT_TEAM="$TEAM_ID" \
  CODE_SIGN_STYLE=Automatic \
  CODE_SIGNING_ALLOWED=YES \
  CODE_SIGNING_REQUIRED=YES \
  ENABLE_APP_SANDBOX=YES \
  ENABLE_HARDENED_RUNTIME=YES \
  CODE_SIGN_ENTITLEMENTS="$PWD/NetBar.entitlements" \
  PRODUCT_BUNDLE_IDENTIFIER="$BUNDLE_ID" \
  archive

cat > "$EXPORT_PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key>
	<string>app-store-connect</string>
	<key>teamID</key>
	<string>${TEAM_ID}</string>
	<key>signingStyle</key>
	<string>automatic</string>
	<key>destination</key>
	<string>export</string>
</dict>
</plist>
EOF

echo "==> export App Store package"
xcodebuild -exportArchive \
  -archivePath "$ARCHIVE" \
  -exportPath "$EXPORT_DIR" \
  -exportOptionsPlist "$EXPORT_PLIST" \
  -allowProvisioningUpdates \
  -authenticationKeyPath "$KEY_FILE" \
  -authenticationKeyID "$APP_STORE_CONNECT_API_KEY_ID" \
  -authenticationKeyIssuerID "$APP_STORE_CONNECT_ISSUER_ID"

PKG="$(find "$EXPORT_DIR" -name '*.pkg' -o -name '*.ipa' | head -n 1)"
if [[ -z "$PKG" ]]; then
  echo "export produced no .pkg/.ipa in $EXPORT_DIR" >&2
  ls -la "$EXPORT_DIR" >&2
  exit 1
fi

if [[ "${SKIP_UPLOAD:-}" == "1" ]]; then
  echo "SKIP_UPLOAD=1; package is at $PKG"
  exit 0
fi

echo "==> upload to App Store Connect (internal TestFlight after processing)"
# altool reads AuthKey_<id>.p8 from ./private_keys or ~/.appstoreconnect/private_keys.
# Copy into the working private_keys dir already used above; do not echo the key.
(
  cd "$WORKDIR"
  xcrun altool --upload-app --type macos --file "$PKG" \
    --apiKey "$APP_STORE_CONNECT_API_KEY_ID" \
    --apiIssuer "$APP_STORE_CONNECT_ISSUER_ID"
)

echo "Upload submitted. Internal testers get the build after App Store Connect processing."
echo "Do not submit the build for external TestFlight review from this script."
