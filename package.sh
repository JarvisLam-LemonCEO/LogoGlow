#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
bash build.sh
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp -R build/LogoGlow.app "$stage/"
ln -s /Applications "$stage/Applications"
cp README.md "$stage/Read Me.md"
cp -R docs "$stage/docs"
mkdir -p dist
hdiutil create -volname LogoGlow -srcfolder "$stage" -format UDZO -ov "dist/LogoGlow-2.2.7-$(uname -m).dmg"
hdiutil verify "dist/LogoGlow-2.2.7-$(uname -m).dmg"
dmg="dist/LogoGlow-2.2.7-$(uname -m).dmg"
if [[ "${LOGOGLOW_SIGN_IDENTITY:--}" != "-" ]]; then
    codesign --force --timestamp --sign "$LOGOGLOW_SIGN_IDENTITY" "$dmg"
    codesign --verify --strict "$dmg"
fi
(cd dist && shasum -a 256 "$(basename "$dmg")" > "$(basename "$dmg").sha256")
python3 make-update-manifest.py "$dmg"
echo "Disk image and SHA-256 created in dist/. Not notarized unless notarize.sh is run."
