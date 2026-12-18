#!/bin/bash
# Archives the iPhone and iPad app and exports it, signed for the App Store, as ios/build/FivePM.ipa.
# scripts/upload.sh sends it to App Store Connect.
#   VERSION=2.1.0 BUILD=130 scripts/archive.sh
# Needs Xcode, XcodeGen, the Apple Distribution certificate in the keychain and the profiles in Profiles/.
set -euo pipefail
cd "$(dirname "$0")/.."

: "${VERSION:?}" "${BUILD:?}"
# The App Store takes plain versions, such as 2.0.0.
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Not an App Store version: $VERSION" >&2; exit 1; }

# Xcode looks for profiles by name in its own folders: the older one, and the one of Xcode 16 and later.
for profile in Profiles/*.mobileprovision; do
    uuid="$(security cms -D -i "$profile" | plutil -extract UUID raw -)"
    for dir in "$HOME/Library/MobileDevice/Provisioning Profiles" \
        "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"; do
        mkdir -p "$dir"
        cp "$profile" "$dir/$uuid.mobileprovision"
    done
done

xcodegen generate --quiet
rm -rf build
xcodebuild archive -project FivePM.xcodeproj -scheme FivePM -configuration Release \
    -destination 'generic/platform=iOS' -archivePath build/FivePM.xcarchive \
    MARKETING_VERSION="$VERSION" CURRENT_PROJECT_VERSION="$BUILD"
xcodebuild -exportArchive -archivePath build/FivePM.xcarchive -exportOptionsPlist ExportOptions.plist \
    -exportPath build/export
# The export is named after the app's display name, 5pm, so give it the name upload.sh looks for.
ipas=(build/export/*.ipa)
[[ ${#ipas[@]} -eq 1 && -f "${ipas[0]}" ]] || { echo "Expected one .ipa in build/export" >&2; exit 1; }
mv "${ipas[0]}" build/FivePM.ipa
echo "Built $PWD/build/FivePM.ipa"
