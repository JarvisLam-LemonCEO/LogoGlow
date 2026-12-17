#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
swiftc Sources/ModeUpgrades.swift Sources/LightingCore.swift Sources/MorseCode.swift Sources/BeatDetector.swift Sources/UpdateCore.swift Sources/ProFeatures.swift Tests/main.swift -o "$TMP/portable-tests"
"$TMP/portable-tests"
python3 Tests/test.py
swiftc -frontend -parse Sources/*.swift
for script in build.sh package.sh notarize.sh; do bash -n "$script"; done
python3 -c 'import plistlib; d=plistlib.load(open("Info.plist","rb")); assert d["CFBundleShortVersionString"]=="2.3.1"'
echo "Portable validation passed. macOS SDK build and hardware checks are separate."
