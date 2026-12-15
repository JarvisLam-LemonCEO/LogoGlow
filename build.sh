#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ "$(uname -s)" != Darwin ]]; then echo 'Build on a Mac with Xcode Command Line Tools.' >&2; exit 1; fi
if ! xcode-select -p >/dev/null 2>&1; then echo 'First run: xcode-select --install' >&2; exit 1; fi
APP="$PWD/build/LogoGlow.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
rm -f "$APP/Contents/Resources/agents.py"
cp Hooks/*.py Resources/LogoGlow.icns "$APP/Contents/Resources/"
cp -R Resources/*.lproj "$APP/Contents/Resources/"
cp Info.plist "$APP/Contents/Info.plist"
# Keep the publisher default in Info.plist, including builds outside a clone.
# Explicit override or GitHub Actions can point at a different public repository.
repo="${LOGOGLOW_GITHUB_REPOSITORY:-${GITHUB_REPOSITORY:-JarvisLam-LemonCEO/LogoGlow}}"
if [[ ! "$repo" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ || "$repo" == .* || "$repo" == */. || "$repo" == */.. ]]; then
    echo 'Invalid update repository; use owner/repository.' >&2; exit 1
fi
/usr/libexec/PlistBuddy -c "Set :LogoGlowUpdateRepository $repo" "$APP/Contents/Info.plist"
echo "Update repository: $repo"
# Optional native App Intents build needs full Xcode + XcodeGen for metadata extraction.
if [[ "${LOGOGLOW_NATIVE_SHORTCUTS:-0}" == 1 ]]; then
    command -v xcodegen >/dev/null || { echo 'Install XcodeGen and full Xcode for native App Intents.' >&2; exit 1; }
    xcodegen generate --spec project.yml
    xcodebuild -project LogoGlowNative.xcodeproj -scheme LogoGlow -configuration Release -derivedDataPath "$PWD/build/XcodeDerived" CODE_SIGNING_ALLOWED=NO build
    xapp="$PWD/build/XcodeDerived/Build/Products/Release/LogoGlow.app"
    cp "$xapp/Contents/MacOS/LogoGlow" "$APP/Contents/MacOS/LogoGlow"
    if [[ -d "$xapp/Contents/Resources/Metadata.appintents" ]]; then
        ditto "$xapp/Contents/Resources/Metadata.appintents" "$APP/Contents/Resources/Metadata.appintents"
    else
        echo 'App Intents metadata not generated; refusing to claim native Shortcuts support.' >&2; exit 1
    fi
else
    xcrun clang -fobjc-arc -arch "$(uname -m)" -mmacosx-version-min=14.0 -c Sources/Bridge.m -o build/Bridge.o
    xcrun swiftc -swift-version 5 -parse-as-library -O -target "$(uname -m)-apple-macosx14.2" -import-objc-header Sources/Bridge.h Sources/*.swift build/Bridge.o -framework IOKit -framework AVFoundation -framework CoreAudio -framework AudioToolbox -framework CoreMedia -framework ServiceManagement -framework Carbon -o "$APP/Contents/MacOS/LogoGlow"
fi
xcrun clang -fobjc-arc -arch "$(uname -m)" -mmacosx-version-min=14.0 Helpers/LidGuard.m -framework Foundation -framework IOKit -framework CoreGraphics -o "$APP/Contents/MacOS/LogoGlowLidGuard"
identity="${LOGOGLOW_SIGN_IDENTITY:--}"
if [[ "$identity" == "-" ]]; then
    codesign --force --sign - "$APP/Contents/MacOS/LogoGlowLidGuard"
    codesign --force --sign - "$APP"
else
    codesign --force --options runtime --timestamp --sign "$identity" "$APP/Contents/MacOS/LogoGlowLidGuard"
    codesign --force --options runtime --timestamp --sign "$identity" "$APP"
fi
codesign --verify --deep --strict "$APP"
echo "Built: $APP"
echo 'Open with: open build/LogoGlow.app'
