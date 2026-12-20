#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

APP="$PWD/build/Audio Notify Toggle.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
TARGET="$(uname -m)-apple-macosx13.0"
xcrun swiftc Sources/ToggleMarker.swift -o "$APP/Contents/MacOS/ToggleMarker" -target "$TARGET" -O
codesign --force --sign - "$APP/Contents/MacOS/ToggleMarker"
xcrun swiftc Sources/AudioNotifyToggleApp.swift \
    -o "$APP/Contents/MacOS/AudioNotifyToggle" \
    -target "$TARGET" \
    -framework AppKit -framework SwiftUI -O
cp Resources/Info.plist "$APP/Contents/Info.plist"
xcrun swift scripts/make-icon.swift "$PWD/build"
iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$APP"
echo "Built $APP"
