#!/bin/bash
# Runs the unit tests. The command line tools keep the Testing macros outside the default plugin path.
set -euo pipefail
cd "$(dirname "$0")/.."
plugins="$(xcode-select -p)/usr/lib/swift/host/plugins/testing"
flags=()
[[ -d "$plugins" ]] && flags=(-Xswiftc -plugin-path -Xswiftc "$plugins")
swift test ${flags[@]+"${flags[@]}"} "$@"
