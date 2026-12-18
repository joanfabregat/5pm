#!/bin/bash
# Builds the App Store edition into macos/build/store/5pm.pkg and, with UPLOAD=1, sends it to App Store Connect,
# where it becomes a TestFlight build. Nothing is ever submitted for review here: that is done by hand.
#   VERSION=2.0.0-beta.8 BUILD=95 UPLOAD=1 scripts/store.sh
# Environment:
#   ASC_KEY, ASC_KEY_ID, ASC_ISSUER_ID   App Store Connect API key (a file path and two IDs), to upload.
#   SIGN_IDENTITY, INSTALLER_IDENTITY    The certificates that sign the app and the package.
set -euo pipefail
cd "$(dirname "$0")/.."

: "${VERSION:?}" "${BUILD:?}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$ ]] || { echo "Not a version: $VERSION" >&2; exit 1; }
# The App Store takes plain versions: a beta of 2.0.0 is 2.0.0 there, told apart from the others by its build.
export VERSION="${VERSION%%-*}" BUILD EDITION=store SIGN_IDENTITY="${SIGN_IDENTITY:-Apple Distribution}"
# Apple names that certificate "3rd Party Mac Developer Installer" or "Mac Installer Distribution".
INSTALLER_IDENTITY="${INSTALLER_IDENTITY:-$(security find-identity -v | grep -m1 -o '"[^"]*Installer[^"]*"' | tr -d '"')}"
[[ -n "$INSTALLER_IDENTITY" ]] || { echo "No installer certificate found" >&2; exit 1; }
APP="build/store/5pm.app"
PKG="build/store/5pm.pkg"

scripts/bundle.sh
# macOS refuses to start an app whose iCloud permissions don't match its provisioning profile. The App
# Store signature is not valid outside the App Store, so this checks the permissions only.
codesign -d --entitlements - --xml "$APP" | plutil -extract com\\.apple\\.developer\\.icloud-container-identifiers.0 raw -
security cms -D -i "$APP/Contents/embedded.provisionprofile" >/dev/null
rm -f "$PKG"
productbuild --component "$APP" /Applications --sign "$INSTALLER_IDENTITY" "$PKG"
echo "Built $PWD/$PKG"

[[ -n "${UPLOAD:-}" ]] || exit 0
: "${ASC_KEY:?}" "${ASC_KEY_ID:?}" "${ASC_ISSUER_ID:?}"
# altool reads the key from a folder, under the name Apple gives it.
keys="$(mktemp -d)"
trap 'rm -rf "$keys"' EXIT
cp "$ASC_KEY" "$keys/AuthKey_$ASC_KEY_ID.p8"
API_PRIVATE_KEYS_DIR="$keys" xcrun altool --upload-app --type macos --file "$PKG" \
    --apiKey "$ASC_KEY_ID" --apiIssuer "$ASC_ISSUER_ID" --output-format normal
