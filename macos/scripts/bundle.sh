#!/bin/bash
# Builds macos/build/5pm.app, or with EDITION=store macos/build/store/5pm.app: sandboxed and without Sparkle.
#   VERSION=1.5.0 BUILD=10500 ARCHS="arm64 x86_64" SIGN_IDENTITY="Developer ID Application: ..." scripts/bundle.sh
# Without SIGN_IDENTITY the app gets an ad hoc signature, for local use only.
# SPARKLE_PUBLIC_KEY, the EdDSA key that verifies updates, is optional: without it the app has no updater.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="${VERSION:-0.0.0}"
# macOS caches an app's list of widgets by build number, so local builds each need their own. The leading
# zero keeps them older than any release.
BUILD="${BUILD:-0.$(date +%s)}"
ARCHS="${ARCHS:-arm64 x86_64}"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
EDITION="${EDITION:-github}"
case "$EDITION" in
    github) APP="build/5pm.app" SCRATCH=".build" ENTITLEMENTS="Resources/App.entitlements" traits=() ;;
    # A scratch path of its own, so that going from one edition to the other does not build everything again.
    store)
        APP="build/store/5pm.app" SCRATCH=".build/store" ENTITLEMENTS="Resources/AppStore.entitlements"
        traits=(--disable-default-traits) ;;
    *) echo "EDITION must be github or store" >&2; exit 1 ;;
esac
SPARKLE="$APP/Contents/Frameworks/Sparkle.framework"
WIDGET="$APP/Contents/PlugIns/FivePMWidget.appex"

rm -rf "$APP"
mkdir -p "$APP/Contents/"{MacOS,Resources} "$WIDGET/Contents/"{MacOS,Resources}

# One scratch path per architecture: SwiftPM otherwise overwrites the products.
app_bins=() widget_bins=()
# SwiftPM records the oldest supported macOS as the SDK, and macOS keeps the older look for such apps.
# Liquid Glass needs the real one.
sdk="$(xcrun --sdk macosx --show-sdk-version)"
for arch in $ARCHS; do
    flags=(-c release --arch "$arch" --scratch-path "$SCRATCH/$arch" ${traits[@]+"${traits[@]}"}
        -Xlinker -platform_version -Xlinker macos -Xlinker 14.0 -Xlinker "$sdk")
    swift build "${flags[@]}"
    bin="$(swift build "${flags[@]}" --show-bin-path)"
    app_bins+=("$bin/FivePM") widget_bins+=("$bin/FivePMWidget")
done
lipo -create "${app_bins[@]}" -output "$APP/Contents/MacOS/FivePM"
lipo -create "${widget_bins[@]}" -output "$WIDGET/Contents/MacOS/FivePMWidget"

if [[ "$EDITION" == github ]]; then
    # The app is not sandboxed, so Sparkle does not need its XPC services. Headers are for building only.
    mkdir "$APP/Contents/Frameworks"
    ditto "$bin/Sparkle.framework" "$SPARKLE"
    rm -rf "$SPARKLE/"{,Versions/B/}{XPCServices,Headers,PrivateHeaders,Modules}
fi

cp Resources/AppIcon.icns Resources/SpaceGrotesk.woff2 "$APP/Contents/Resources/"
cp Resources/SpaceGrotesk.woff2 "$WIDGET/Contents/Resources/"
cp Resources/PrivacyInfo.xcprivacy "$APP/Contents/Resources/"
cp Resources/App-Info.plist "$APP/Contents/Info.plist"
cp Resources/Widget-Info.plist "$WIDGET/Contents/Info.plist"
for plist in "$APP/Contents/Info.plist" "$WIDGET/Contents/Info.plist"; do
    plutil -replace CFBundleShortVersionString -string "$VERSION" "$plist"
    plutil -replace CFBundleVersion -string "$BUILD" "$plist"
done
if [[ "$EDITION" == store ]]; then
    for key in SUFeedURL SUEnableAutomaticChecks SUAllowsAutomaticUpdates; do
        plutil -remove "$key" "$APP/Contents/Info.plist"
    done
elif [[ -n "${SPARKLE_PUBLIC_KEY:-}" ]]; then
    plutil -insert SUPublicEDKey -string "$SPARKLE_PUBLIC_KEY" "$APP/Contents/Info.plist"
fi

# Sign from the inside out. Ad hoc builds go without the hardened runtime: its library validation
# rejects Sparkle.framework when there is no team identifier to match.
sign=(codesign --force --sign "$SIGN_IDENTITY")
[[ "$SIGN_IDENTITY" == "-" ]] || sign+=(--options runtime --timestamp)
if [[ "$EDITION" == github ]]; then
    "${sign[@]}" "$SPARKLE/Versions/B/Autoupdate"
    "${sign[@]}" "$SPARKLE/Versions/B/Updater.app"
    "${sign[@]}" "$SPARKLE"
fi
"${sign[@]}" --entitlements Resources/Widget.entitlements "$WIDGET"
"${sign[@]}" --entitlements "$ENTITLEMENTS" "$APP"
codesign --verify --deep --strict "$APP"
# macOS keeps the replaced build's widget process running, and would ask it which widgets exist.
pkill -f "^$PWD/$WIDGET/" || true
echo "Built $PWD/$APP"
