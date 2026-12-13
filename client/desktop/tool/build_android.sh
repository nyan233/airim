#!/usr/bin/env bash
set -euo pipefail

app=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$app"
exec "${FLUTTER:-flutter}" build apk --release --target-platform android-arm64,android-x64 "$@"
