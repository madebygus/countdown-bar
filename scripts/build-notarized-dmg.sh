#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/work/notarized-release"
STAGE_DIR="$BUILD_DIR/stage"
APP_PATH="$BUILD_DIR/DerivedData/Build/Products/Release/CountdownBar.app"
DMG_PATH="$ROOT_DIR/outputs/CountdownBar.dmg"
SIGNING_IDENTITY="${DEVELOPER_ID_APPLICATION:-}"
NOTARY_PROFILE="${NOTARY_PROFILE:-CountdownNotary}"

if [[ -z "$SIGNING_IDENTITY" ]]; then
  echo "Set DEVELOPER_ID_APPLICATION to the full Developer ID Application identity." >&2
  echo 'Example: DEVELOPER_ID_APPLICATION="Developer ID Application: Example, Inc. (ABCDE12345)"' >&2
  exit 2
fi

if ! security find-identity -v -p codesigning | grep -Fq "$SIGNING_IDENTITY"; then
  echo "Signing identity is not available in the keychain: $SIGNING_IDENTITY" >&2
  echo "Install a valid Developer ID Application certificate with its private key first." >&2
  exit 2
fi

mkdir -p "$BUILD_DIR" "$ROOT_DIR/outputs"
rm -rf "$STAGE_DIR"

xcodebuild \
  -project "$ROOT_DIR/CountdownBar.xcodeproj" \
  -scheme CountdownBar \
  -configuration Release \
  -sdk macosx \
  -derivedDataPath "$BUILD_DIR/DerivedData" \
  ARCHS='arm64 x86_64' \
  ONLY_ACTIVE_ARCH=NO \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY="$SIGNING_IDENTITY" \
  CODE_SIGNING_REQUIRED=YES \
  CODE_SIGNING_ALLOWED=YES \
  ENABLE_HARDENED_RUNTIME=YES \
  build

codesign --verify --deep --strict --verbose=2 "$APP_PATH"

APP_ZIP="$BUILD_DIR/CountdownBar-notarization.zip"
rm -f "$APP_ZIP"
 ditto -c -k --keepParent "$APP_PATH" "$APP_ZIP"
xcrun notarytool submit "$APP_ZIP" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$APP_PATH"
xcrun stapler validate "$APP_PATH"

mkdir -p "$STAGE_DIR"
ditto --norsrc --noextattr "$APP_PATH" "$STAGE_DIR/CountdownBar.app"
ln -s /Applications "$STAGE_DIR/Applications"
cp "$ROOT_DIR/Install.txt" "$STAGE_DIR/Install.txt"
rm -f "$DMG_PATH"
hdiutil create -volname Countdown -srcfolder "$STAGE_DIR" -ov -format UDZO "$DMG_PATH"

xcrun notarytool submit "$DMG_PATH" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$DMG_PATH"
xcrun stapler validate "$DMG_PATH"
spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG_PATH"

echo "Notarized installer is ready: $DMG_PATH"
