#!/bin/bash
# Builds macos/build/5pm.app.
#   VERSION=1.5.0 BUILD=10500 ARCHS="arm64 x86_64" SIGN_IDENTITY="Developer ID Application: ..." scripts/bundle.sh
# Without SIGN_IDENTITY the app gets an ad hoc signature, for local use only.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="${VERSION:-0.0.0}"
BUILD="${BUILD:-0}"
ARCHS="${ARCHS:-arm64 x86_64}"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
APP="build/5pm.app"
WIDGET="$APP/Contents/PlugIns/FivePMWidget.appex"

rm -rf "$APP"
mkdir -p "$APP/Contents/"{MacOS,Resources} "$WIDGET/Contents/"{MacOS,Resources}

# One scratch path per architecture: SwiftPM otherwise overwrites the products.
app_bins=() widget_bins=()
for arch in $ARCHS; do
    flags=(-c release --arch "$arch" --scratch-path ".build/$arch")
    swift build "${flags[@]}"
    bin="$(swift build "${flags[@]}" --show-bin-path)"
    app_bins+=("$bin/FivePM") widget_bins+=("$bin/FivePMWidget")
done
lipo -create "${app_bins[@]}" -output "$APP/Contents/MacOS/FivePM"
lipo -create "${widget_bins[@]}" -output "$WIDGET/Contents/MacOS/FivePMWidget"

cp Resources/AppIcon.icns Resources/SpaceGrotesk.woff2 "$APP/Contents/Resources/"
cp Resources/SpaceGrotesk.woff2 "$WIDGET/Contents/Resources/"
cp Resources/App-Info.plist "$APP/Contents/Info.plist"
cp Resources/Widget-Info.plist "$WIDGET/Contents/Info.plist"
for plist in "$APP/Contents/Info.plist" "$WIDGET/Contents/Info.plist"; do
    plutil -replace CFBundleShortVersionString -string "$VERSION" "$plist"
    plutil -replace CFBundleVersion -string "$BUILD" "$plist"
done

# Sign from the inside out.
sign=(codesign --force --options runtime --sign "$SIGN_IDENTITY")
[[ "$SIGN_IDENTITY" == "-" ]] || sign+=(--timestamp)
"${sign[@]}" --entitlements Resources/Widget.entitlements "$WIDGET"
"${sign[@]}" --entitlements Resources/App.entitlements "$APP"
codesign --verify --deep --strict "$APP"
echo "Built $PWD/$APP"
