#!/bin/bash
# Packages the App Store build of macos/build/5pm.app, made by scripts/bundle.sh, into macos/build/5pm.pkg.
# scripts/upload.sh sends that package to App Store Connect.
#   VERSION=2.0.0 BUILD=110 SIGN_IDENTITY="Apple Distribution" scripts/bundle.sh && scripts/package.sh
# Environment:
#   INSTALLER_IDENTITY   The certificate that signs the package; found in the keychain by default.
set -euo pipefail
cd "$(dirname "$0")/.."

# Apple names that certificate "3rd Party Mac Developer Installer" or "Mac Installer Distribution".
INSTALLER_IDENTITY="${INSTALLER_IDENTITY:-$(security find-identity -v | grep -m1 -o '"[^"]*Installer[^"]*"' | tr -d '"' || true)}"
[[ -n "$INSTALLER_IDENTITY" ]] || { echo "No installer certificate found" >&2; exit 1; }
APP="build/5pm.app"
PKG="build/5pm.pkg"

# macOS refuses to start an app whose iCloud permissions don't match its provisioning profile. The App
# Store signature is not valid outside the App Store, so this checks the permissions only.
codesign -d --entitlements - --xml "$APP" | plutil -extract com\\.apple\\.developer\\.icloud-container-identifiers.0 raw -
security cms -D -i "$APP/Contents/embedded.provisionprofile" >/dev/null
rm -f "$PKG"
productbuild --component "$APP" /Applications --sign "$INSTALLER_IDENTITY" "$PKG"
echo "Built $PWD/$PKG"
