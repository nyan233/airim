#!/usr/bin/env bash
set -euo pipefail

app=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$app"
case "${1:-}" in
    --x86_64) shift; set -- --target-platform=android-x64 --split-per-abi "$@" ;;
    --all-abis) shift; set -- --target-platform=android-arm64,android-x64 --split-per-abi "$@" ;;
    --universal) shift; set -- --target-platform=android-arm64,android-x64 "$@" ;;
    *) set -- --target-platform=android-arm64 --split-per-abi "$@" ;;
esac
exec "${FLUTTER:-flutter}" build apk --release "$@"
