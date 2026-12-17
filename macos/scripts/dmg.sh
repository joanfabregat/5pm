#!/bin/bash
# Puts an app into a disk image with the installer window: scripts/dmg.sh <5pm.app> <output.dmg>
# dmgbuild writes the window's layout itself, so this needs no Finder and opens no window.
set -euo pipefail
app="$(cd "$1" && pwd)" out="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"
cd "$(dirname "$0")/.."
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
python3 -m venv "$work/venv"
"$work/venv/bin/pip" install --quiet --disable-pip-version-check --require-hashes --only-binary :all: \
    -r scripts/dmg-requirements.txt
"$work/venv/bin/dmgbuild" -s scripts/dmg-settings.py -D app="$app" -D resources="$PWD/Resources" 5pm "$out"
# Finder's marks on an app, such as a hidden extension, would break its signature.
mkdir "$work/mount"
hdiutil attach -quiet -nobrowse -readonly -mountpoint "$work/mount" "$out"
trap 'hdiutil detach -quiet "$work/mount" || true; rm -rf "$work"' EXIT
codesign --verify --deep --strict "$work/mount/5pm.app"
