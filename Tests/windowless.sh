#!/bin/bash
# Opt-in live test; needs a macOS GUI session and Accessibility for the terminal.
# Uses only a disposable app with a unique bundle ID; no BarBar preferences are changed.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d "${TMPDIR:-/tmp}/barbar-windowless.XXXXXXXX")
tmp=$(cd "$tmp" && pwd -P)
app="$tmp/WindowFixture.app"
bid="local.barbar.windowless-test.${tmp##*.}"
cleanup() {
  /usr/bin/pkill -fx "$app/Contents/MacOS/WindowFixture" 2>/dev/null || true
  rm -rf "$tmp"
}
trap cleanup EXIT
mkdir -p "$app/Contents/MacOS"
/usr/bin/clang -fobjc-arc -Wall -Wextra -ISources -framework AppKit -framework ApplicationServices -framework CoreMedia -framework CoreVideo -framework QuartzCore -framework ScreenCaptureKit \
  Tests/windowless.m Tests/windowless-panel.m Sources/{AppStore,SettingsStore,ChromeWindows,NotchReveal,PermissionGuide,PinnedWindow,WindowPreview}.m -o "$tmp/check"
"$tmp/check" --preflight
cp "$tmp/check" "$app/Contents/MacOS/WindowFixture"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>WindowFixture</string>
<key>CFBundleIdentifier</key><string>$bid</string>
<key>CFBundleName</key><string>WindowFixture</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>NSPrincipalClass</key><string>NSApplication</string>
</dict></plist>
PLIST
/usr/bin/codesign --force --sign - "$app"
for mode in 0 1; do
  echo "Testing panel mode $mode (0=list, 1=grid)"
  /usr/bin/open -g "$app"
  "$tmp/check" "$bid" -barbar.settings.displayMode "$mode"
done
