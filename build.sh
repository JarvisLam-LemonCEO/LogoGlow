#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ "$(uname -s)" != Darwin ]]; then echo 'Build on a Mac with Xcode Command Line Tools.' >&2; exit 1; fi
if ! xcode-select -p >/dev/null 2>&1; then echo 'First run: xcode-select --install' >&2; exit 1; fi
APP="$PWD/build/LogoGlow.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
rm -f "$APP/Contents/Resources/agents.py"
cp Hooks/*.py Resources/LogoGlow.icns "$APP/Contents/Resources/"
cp Info.plist "$APP/Contents/Info.plist"
xcrun clang -fobjc-arc -arch "$(uname -m)" -mmacosx-version-min=14.0 -c Sources/Bridge.m -o build/Bridge.o
xcrun swiftc -swift-version 5 -parse-as-library -O -target "$(uname -m)-apple-macosx14.2" -import-objc-header Sources/Bridge.h Sources/*.swift build/Bridge.o -framework IOKit -framework AVFoundation -framework CoreAudio -framework AudioToolbox -framework CoreMedia -framework ServiceManagement -framework Carbon -o "$APP/Contents/MacOS/LogoGlow"
xcrun clang -fobjc-arc -arch "$(uname -m)" -mmacosx-version-min=14.0 Helpers/LidGuard.m -framework Foundation -framework IOKit -framework CoreGraphics -o "$APP/Contents/MacOS/LogoGlowLidGuard"
codesign --force --sign - "$APP/Contents/MacOS/LogoGlowLidGuard"
codesign --force --sign - "$APP"
codesign --verify --strict "$APP"
echo "Built: $APP"
echo 'Open with: open build/LogoGlow.app'
