#!/bin/bash
# Builds, signs and notarizes a release, and writes the files to attach to it in macos/build/release.
#   VERSION=2.0.0 BUILD=120 SIGN_IDENTITY="Developer ID Application" scripts/release.sh
# Environment:
#   NOTARY_KEY, NOTARY_KEY_ID, NOTARY_ISSUER_ID   App Store Connect API key (a file path and two IDs).
#   SPARKLE_PRIVATE_KEY                           Signs the updates of 2.0 and later.
#   TAURI_SIGNING_PRIVATE_KEY(_PASSWORD)          Signs the update for 1.x, which was a Tauri app.
#   SKIP_NOTARIZATION=1                           For trying the script out. Never publish the result.
set -euo pipefail
cd "$(dirname "$0")/.."

: "${VERSION:?}" "${BUILD:?}" "${SIGN_IDENTITY:?}" "${SPARKLE_PRIVATE_KEY:?}" "${TAURI_SIGNING_PRIVATE_KEY:?}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$ ]] || { echo "Not a version: $VERSION" >&2; exit 1; }
TAURI_CLI="@tauri-apps/cli@2.9.6"
# From the public key built into 1.x. An update signed with any other key would be refused there.
TAURI_KEY_ID="${TAURI_KEY_ID:-5A4808783C19BF67}"
SPARKLE_PUBLIC_KEY="${SPARKLE_PUBLIC_KEY:-$(cat Resources/SparklePublicKey.txt)}"
export VERSION BUILD SIGN_IDENTITY SPARKLE_PUBLIC_KEY

APP="build/5pm.app"
OUT="build/release"
DMG="$OUT/5pm_$VERSION.dmg"
ARCHIVE="$OUT/update-from-1.x.app.tar.gz"
URL="https://github.com/joanfabregat/5pm/releases/download/v$VERSION"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

notarize() { # <file to submit> <file to staple>
    [[ -z "${SKIP_NOTARIZATION:-}" ]] || { echo "Skipping the notarization of $2"; return; }
    local auth=(--key "$NOTARY_KEY" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER_ID") result id
    result="$(xcrun notarytool submit "$1" "${auth[@]}" --wait --timeout 30m --output-format json)" || true
    echo "$result"
    if [[ "$(jq -r .status <<<"$result")" != Accepted ]]; then
        id="$(jq -r '.id // empty' <<<"$result")"
        [[ -z "$id" ]] || xcrun notarytool log "$id" "${auth[@]}" >&2 || true
        echo "Apple did not notarize $2" >&2
        exit 1
    fi
    xcrun stapler staple "$2"
}

rm -rf "$OUT"
mkdir -p "$OUT"
scripts/bundle.sh
# macOS refuses to start an app whose iCloud permissions don't match its provisioning profile.
if [[ -f "$APP/Contents/embedded.provisionprofile" ]]; then
    "$APP/Contents/MacOS/FivePM" &
    sleep 10
    kill -0 $! || { echo "The signed app does not start" >&2; exit 1; }
    kill $!
fi
ditto -c -k --keepParent "$APP" "$WORK/5pm.zip"
notarize "$WORK/5pm.zip" "$APP"

# The disk image, for new downloads and for updates from 2.0 on.
scripts/dmg.sh "$APP" "$DMG"
codesign --sign "$SIGN_IDENTITY" --timestamp "$DMG"
notarize "$DMG" "$DMG"

(cd "$OUT" && shasum -a 256 "$(basename "$DMG")" >"$(basename "$DMG").sha256")

mkdir "$WORK/appcast"
cp "$DMG" "$WORK/appcast/"
.build/arm64/artifacts/sparkle/Sparkle/bin/generate_appcast --ed-key-file - --download-url-prefix "$URL/" \
    --link "https://github.com/joanfabregat/5pm" -o "$OUT/appcast.xml" "$WORK/appcast" <<<"$SPARKLE_PRIVATE_KEY"
# generate_appcast only warns when the private key does not belong to the app's public key.
signature="$(sed -n 's/.*sparkle:edSignature="\([^"]*\)".*/\1/p' "$OUT/appcast.xml")"
[[ -n "$signature" ]] || { echo "The Sparkle keys do not match" >&2; exit 1; }

# The update for 1.x. Its updater drops the first folder of each path and unpacks the rest as is, so there
# must be no "./" prefix and no "._" files.
COPYFILE_DISABLE=1 tar --no-xattrs --no-mac-metadata -czf "$ARCHIVE" -C build 5pm.app
TAURI_PRIVATE_KEY="$TAURI_SIGNING_PRIVATE_KEY" TAURI_PRIVATE_KEY_PASSWORD="${TAURI_SIGNING_PRIVATE_KEY_PASSWORD:-}" \
    npx --yes "$TAURI_CLI" signer sign "$ARCHIVE" >/dev/null
# Bytes 2 to 10 of a minisign signature are the ID of its key, in reverse.
key_id="$(base64 -d <"$ARCHIVE.sig" | sed -n 2p | base64 -d | xxd -p -s 2 -l 8 | fold -w 2 | tail -r | tr -d '\n' | tr a-f A-F)"
[[ "$key_id" == "$TAURI_KEY_ID" ]] || { echo "1.x would refuse this key: $key_id" >&2; exit 1; }
jq -n --arg version "$VERSION" --arg date "$(date -u +%Y-%m-%dT%H:%M:%SZ)" --arg url "$URL/$(basename "$ARCHIVE")" \
    --rawfile signature "$ARCHIVE.sig" '
    {version: $version, notes: "", pub_date: $date, platforms: (
        ["darwin-aarch64", "darwin-aarch64-app", "darwin-x86_64", "darwin-x86_64-app"]
        | map({(.): {signature: $signature, url: $url}}) | add)}' >"$OUT/latest.json"

if [[ -z "${SKIP_NOTARIZATION:-}" ]]; then
    spctl --assess --type execute --verbose "$APP"
    spctl --assess --type open --context context:primary-signature --verbose "$DMG"
fi
ls -l "$OUT"
