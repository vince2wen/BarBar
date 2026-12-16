#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."

APP_NAME="BarBar"
APP_VERSION="${APP_VERSION:-$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Sources/Info.plist)}"
BUILD_NUMBER="${BUILD_NUMBER:-$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' Sources/Info.plist)}"

BUILD_DIR="$PWD/.build/release"
DIST_DIR="$PWD/dist"
APP_BUNDLE="$DIST_DIR/${APP_NAME}.app"
DMG_STAGE="$BUILD_DIR/dmg-stage"
DMG_PATH="$DIST_DIR/${APP_NAME}.dmg"
SHA_PATH="$DIST_DIR/${APP_NAME}.dmg.sha256"

rm -rf "$BUILD_DIR" "$APP_BUNDLE" "$DMG_PATH" "$SHA_PATH"
mkdir -p "$BUILD_DIR" "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources" "$DMG_STAGE"

# Ensure app icon exists
if [ ! -f Resources/AppIcon.icns ]; then
  swift script/generate_icon.swift
fi

COMMON_FLAGS=(
  -fobjc-arc
  -O2
  -Wall
  -Wextra
  -ffile-prefix-map="$PWD"=BarBar
  -mmacosx-version-min=13.0
  -ISources
  -framework AppKit
  -framework ApplicationServices
  -framework CoreMedia
  -framework CoreVideo
  -framework ScreenCaptureKit
  -framework QuartzCore
)

SRC_CORE=(
  Sources/AppStore.m
  Sources/NotchReveal.m
  Sources/SettingsStore.m
  Sources/ChromeWindows.m
)

SRC_APP=(
  "${SRC_CORE[@]}"
  Sources/WindowPreview.m
  Sources/PinnedWindow.m
  Sources/PermissionGuide.m
  Sources/main.m
)

echo "==> Running unit tests..."
/usr/bin/clang "${COMMON_FLAGS[@]}" "${SRC_CORE[@]}" Tests/title.m -o "$BUILD_DIR/title-test"
"$BUILD_DIR/title-test"

echo "==> Compiling Universal Binary (arm64 + x86_64)..."
/usr/bin/clang -arch arm64  "${COMMON_FLAGS[@]}" "${SRC_APP[@]}" -o "$BUILD_DIR/${APP_NAME}-arm64"
/usr/bin/clang -arch x86_64 "${COMMON_FLAGS[@]}" "${SRC_APP[@]}" -o "$BUILD_DIR/${APP_NAME}-x86_64"
/usr/bin/lipo -create \
  "$BUILD_DIR/${APP_NAME}-arm64" \
  "$BUILD_DIR/${APP_NAME}-x86_64" \
  -output "$APP_BUNDLE/Contents/MacOS/${APP_NAME}"
/usr/bin/strip -x "$APP_BUNDLE/Contents/MacOS/${APP_NAME}"
/usr/bin/lipo -info "$APP_BUNDLE/Contents/MacOS/${APP_NAME}"

echo "==> Assembling ${APP_NAME}.app (v${APP_VERSION}, build ${BUILD_NUMBER})..."
cp Sources/Info.plist "$APP_BUNDLE/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString ${APP_VERSION}" "$APP_BUNDLE/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion ${BUILD_NUMBER}" "$APP_BUNDLE/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP_BUNDLE/Contents/Resources/AppIcon.icns"

echo "==> Scrubbing extended attributes & ad-hoc code signing..."
/usr/bin/xattr -cr "$APP_BUNDLE"
/usr/bin/codesign --force --deep --sign - "$APP_BUNDLE"
/usr/bin/codesign --verify --deep --strict "$APP_BUNDLE"

echo "==> Building ${APP_NAME}.dmg..."
COPYFILE_DISABLE=1 cp -R "$APP_BUNDLE" "$DMG_STAGE/${APP_NAME}.app"
find "$DMG_STAGE" -name '.DS_Store' -delete
/usr/bin/xattr -cr "$DMG_STAGE/${APP_NAME}.app"
ln -s /Applications "$DMG_STAGE/Applications"

/usr/bin/hdiutil create \
  -volname "${APP_NAME} ${APP_VERSION}" \
  -srcfolder "$DMG_STAGE" \
  -ov \
  -format UDZO \
  -imagekey zlib-level=9 \
  "$DMG_PATH"

(cd "$DIST_DIR" && /usr/bin/shasum -a 256 "${APP_NAME}.dmg" > "$(basename "$SHA_PATH")")

echo "==> Done:"
ls -lh "$DMG_PATH" "$SHA_PATH"
cat "$SHA_PATH"
