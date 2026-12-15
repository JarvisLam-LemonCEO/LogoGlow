#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
: "${LOGOGLOW_SIGN_IDENTITY:?Set your Developer ID Application identity.}"
: "${LOGOGLOW_NOTARY_PROFILE:?Set the name of a notarytool Keychain profile.}"
[[ "$LOGOGLOW_SIGN_IDENTITY" == 'Developer ID Application:'* ]] || { echo 'Developer ID Application identity required.' >&2; exit 1; }
bash package.sh
dmg="dist/LogoGlow-2.2.7-$(uname -m).dmg"
xcrun notarytool submit "$dmg" --keychain-profile "$LOGOGLOW_NOTARY_PROFILE" --wait
xcrun stapler staple "$dmg"
xcrun stapler validate "$dmg"
spctl -a -t open --context context:primary-signature -v "$dmg"
(cd dist && shasum -a 256 "$(basename "$dmg")" > "$(basename "$dmg").sha256")
python3 make-update-manifest.py "$dmg"
echo "Notarized disk image: $dmg. Verify installation on a physical Mac before publishing."
