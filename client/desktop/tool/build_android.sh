#!/usr/bin/env bash
set -euo pipefail

app=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$app"
if [[ ${1:-} == --universal ]]; then
    shift
else
    set -- --split-per-abi "$@"
fi
exec "${FLUTTER:-flutter}" build apk --release --target-platform android-arm64,android-x64 "$@"
