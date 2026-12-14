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
hdiutil create -volname LogoGlow -srcfolder "$stage" -format UDZO -ov "dist/LogoGlow-1.1.5-$(uname -m).dmg"
hdiutil verify "dist/LogoGlow-1.1.5-$(uname -m).dmg"
echo "Disk image created in dist/ (local ad-hoc signing; not notarized)."
