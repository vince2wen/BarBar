#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app="$PWD/dist/BarBar.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" .build
cc=(/usr/bin/clang -fobjc-arc -Wall -Wextra -ISources -framework AppKit -framework ApplicationServices -framework CoreMedia -framework CoreVideo -framework ScreenCaptureKit -framework QuartzCore)
"${cc[@]}" Sources/AppStore.m Sources/NotchReveal.m Sources/SettingsStore.m Sources/ChromeWindows.m Tests/title.m -o .build/title-test
.build/title-test
"${cc[@]}" Sources/AppStore.m Sources/NotchReveal.m Sources/SettingsStore.m Sources/ChromeWindows.m Sources/WindowPreview.m Sources/PinnedWindow.m Sources/PermissionGuide.m Sources/main.m -o .build/BarBar
# Stop only an existing copy from this build path, not another installed app.
/usr/bin/pkill -fx "$app/Contents/MacOS/BarBar" || true
cp .build/BarBar "$app/Contents/MacOS/BarBar"
cp Sources/Info.plist "$app/Contents/Info.plist"
if [ -f Resources/AppIcon.icns ]; then
  cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
fi
/usr/bin/codesign --force --sign - "$app"
/usr/bin/open -g "$app"
