#!/bin/bash
# Sends ios/build/FivePM.ipa, made by scripts/archive.sh, to App Store Connect, where it becomes a TestFlight
# build of the same app as the Mac's. Nothing is ever submitted for App Store review here: that is done by hand.
# Environment:
#   ASC_KEY, ASC_KEY_ID, ASC_ISSUER_ID   App Store Connect API key (a file path and two IDs).
set -euo pipefail
cd "$(dirname "$0")/.."

: "${ASC_KEY:?}" "${ASC_KEY_ID:?}" "${ASC_ISSUER_ID:?}"
# altool reads the key from a folder, under the name Apple gives it.
keys="$(mktemp -d)"
trap 'rm -rf "$keys"' EXIT
cp "$ASC_KEY" "$keys/AuthKey_$ASC_KEY_ID.p8"
API_PRIVATE_KEYS_DIR="$keys" xcrun altool --upload-app --type ios --file build/FivePM.ipa \
    --apiKey "$ASC_KEY_ID" --apiIssuer "$ASC_ISSUER_ID" --output-format normal
