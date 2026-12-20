#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

APP="$PWD/build/Audio Notify.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
TARGET="$(uname -m)-apple-macosx13.0"
xcrun swiftc Sources/Marker.swift -o "$APP/Contents/MacOS/Marker" -target "$TARGET" -O
codesign --force --sign - "$APP/Contents/MacOS/Marker"
xcrun swiftc Sources/AudioNotifyApp.swift \
    -o "$APP/Contents/MacOS/AudioNotify" \
    -target "$TARGET" \
    -framework AppKit -framework SwiftUI -O
cp Resources/Info.plist "$APP/Contents/Info.plist"
xcrun swift scripts/make-icon.swift "$PWD/build"
iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$APP"
echo "Built $APP"
