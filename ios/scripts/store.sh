#!/bin/bash
# Archives the iPhone and iPad app into ios/build/FivePM.ipa and, with UPLOAD=1, sends it to App Store Connect,
# where it becomes a TestFlight build of the same app as the Mac's. Nothing is ever submitted for review here.
#   VERSION=2.1.0 BUILD=130 UPLOAD=1 scripts/store.sh
# Needs Xcode, XcodeGen, the Apple Distribution certificate in the keychain and the profiles in Profiles/.
# Environment:
#   ASC_KEY, ASC_KEY_ID, ASC_ISSUER_ID   App Store Connect API key (a file path and two IDs), to upload.
set -euo pipefail
cd "$(dirname "$0")/.."

: "${VERSION:?}" "${BUILD:?}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$ ]] || { echo "Not a version: $VERSION" >&2; exit 1; }
# The App Store takes plain versions: a beta of 2.0.0 is 2.0.0 there, told apart from the others by its build.
VERSION="${VERSION%%-*}"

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
    -exportPath build
echo "Built $PWD/build/FivePM.ipa"

[[ -n "${UPLOAD:-}" ]] || exit 0
: "${ASC_KEY:?}" "${ASC_KEY_ID:?}" "${ASC_ISSUER_ID:?}"
# altool reads the key from a folder, under the name Apple gives it.
keys="$(mktemp -d)"
trap 'rm -rf "$keys"' EXIT
cp "$ASC_KEY" "$keys/AuthKey_$ASC_KEY_ID.p8"
API_PRIVATE_KEYS_DIR="$keys" xcrun altool --upload-app --type ios --file build/FivePM.ipa \
    --apiKey "$ASC_KEY_ID" --apiIssuer "$ASC_ISSUER_ID" --output-format normal
