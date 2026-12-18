#!/bin/bash
# Builds macos/build/5pm.app. With the App Store certificate, scripts/package.sh then packages it for the App
# Store, which is the only way 5pm ships.
#   VERSION=2.0.0 BUILD=120 ARCHS="arm64 x86_64" SIGN_IDENTITY="Apple Distribution" scripts/bundle.sh
# Without SIGN_IDENTITY the app gets an ad hoc signature, for local use only.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="${VERSION:-0.0.0}"
# macOS caches an app's list of widgets by build number, so local builds each need their own. The leading
# zero keeps them older than any release.
BUILD="${BUILD:-0.$(date +%s)}"
ARCHS="${ARCHS:-arm64 x86_64}"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
APP="build/5pm.app"
WIDGET="$APP/Contents/PlugIns/FivePMWidget.appex"
ENTITLEMENTS="build/App.entitlements"
WIDGET_ENTITLEMENTS="build/Widget.entitlements"

rm -rf "$APP"
mkdir -p "$APP/Contents/"{MacOS,Resources} "$WIDGET/Contents/"{MacOS,Resources}

# One scratch path per architecture: SwiftPM otherwise overwrites the products.
app_bins=() widget_bins=()
# SwiftPM records the oldest supported macOS as the SDK, and macOS keeps the older look for such apps.
# Liquid Glass needs the real one.
sdk="$(xcrun --sdk macosx --show-sdk-version)"
for arch in $ARCHS; do
    flags=(-c release --arch "$arch" --scratch-path ".build/$arch"
        -Xlinker -platform_version -Xlinker macos -Xlinker 14.0 -Xlinker "$sdk")
    swift build "${flags[@]}"
    bin="$(swift build "${flags[@]}" --show-bin-path)"
    app_bins+=("$bin/FivePM") widget_bins+=("$bin/FivePMWidget")
done
lipo -create "${app_bins[@]}" -output "$APP/Contents/MacOS/FivePM"
lipo -create "${widget_bins[@]}" -output "$WIDGET/Contents/MacOS/FivePMWidget"

cp Resources/AppIcon.icns Resources/SpaceGrotesk.woff2 "$APP/Contents/Resources/"
cp Resources/SpaceGrotesk.woff2 "$WIDGET/Contents/Resources/"
cp Resources/PrivacyInfo.xcprivacy "$APP/Contents/Resources/"
# The licences of what the app contains, taken from the dependencies themselves so that they stay up to date.
{
    notice() { printf '%s\n\n' "$1"; cat "$2"; printf '\n%s\n\n' "$(printf '=%.0s' {1..78})"; }
    printf '5pm uses this open-source software. Thank you to its authors.\n\n'
    notice "Space Grotesk, https://github.com/floriankarsten/space-grotesk" Resources/SpaceGrotesk-OFL.txt
} >"$APP/Contents/Resources/Acknowledgements.txt"
cp Resources/App-Info.plist "$APP/Contents/Info.plist"
cp Resources/Widget-Info.plist "$WIDGET/Contents/Info.plist"
for plist in "$APP/Contents/Info.plist" "$WIDGET/Contents/Info.plist"; do
    plutil -replace CFBundleShortVersionString -string "$VERSION" "$plist"
    plutil -replace CFBundleVersion -string "$BUILD" "$plist"
done
cp Resources/App.entitlements "$ENTITLEMENTS"

# iCloud, for releases only: macOS starts an app with these permissions only if it carries the provisioning
# profile that allows them, and is signed with a certificate named in it. Other builds have no iCloud and hide
# the switch. The App Store also wants the widget to carry a profile of its own.
cp Resources/Widget.entitlements "$WIDGET_ENTITLEMENTS"
profile="" widget_profile=""
if [[ "$SIGN_IDENTITY" == "Apple Distribution"* ]]; then
    profile=Resources/5pm-store.provisionprofile widget_profile=Resources/5pm-widget-store.provisionprofile
fi
if [[ -n "$profile" ]]; then
    id="$(plutil -extract CFBundleIdentifier raw "$APP/Contents/Info.plist")"
    team="$(plutil -extract com\\.apple\\.security\\.application-groups.0 raw "$ENTITLEMENTS" | cut -d. -f1)"
    cp "$profile" "$APP/Contents/embedded.provisionprofile"
    plutil -insert 'com\.apple\.application-identifier' -string "$team.$id" "$ENTITLEMENTS"
    plutil -insert 'com\.apple\.developer\.team-identifier' -string "$team" "$ENTITLEMENTS"
    plutil -insert 'com\.apple\.developer\.icloud-services' -json '["CloudKit"]' "$ENTITLEMENTS"
    plutil -insert 'com\.apple\.developer\.icloud-container-identifiers' -json "[\"iCloud.$id\"]" "$ENTITLEMENTS"
    plutil -insert 'com\.apple\.developer\.icloud-container-environment' -string Production "$ENTITLEMENTS"
    # Other Macs' changes are announced by push.
    plutil -insert 'com\.apple\.developer\.aps-environment' -string production "$ENTITLEMENTS"
fi
if [[ -n "$widget_profile" ]]; then
    widget_id="$(plutil -extract CFBundleIdentifier raw "$WIDGET/Contents/Info.plist")"
    cp "$widget_profile" "$WIDGET/Contents/embedded.provisionprofile"
    plutil -insert 'com\.apple\.application-identifier' -string "$team.$widget_id" "$WIDGET_ENTITLEMENTS"
    plutil -insert 'com\.apple\.developer\.team-identifier' -string "$team" "$WIDGET_ENTITLEMENTS"
fi

# Sign from the inside out.
sign=(codesign --force --sign "$SIGN_IDENTITY")
[[ "$SIGN_IDENTITY" == "-" ]] || sign+=(--options runtime --timestamp)
"${sign[@]}" --entitlements "$WIDGET_ENTITLEMENTS" "$WIDGET"
"${sign[@]}" --entitlements "$ENTITLEMENTS" "$APP"
codesign --verify --deep --strict "$APP"
# macOS keeps the replaced build's widget process running, and would ask it which widgets exist.
pkill -f "^$PWD/$WIDGET/" || true
echo "Built $PWD/$APP"
