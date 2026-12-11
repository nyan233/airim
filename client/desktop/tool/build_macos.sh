#!/usr/bin/env bash
set -euo pipefail
app=$(cd "$(dirname "$0")/.." && pwd)
cd "$app/.."
mkdir -p "$app/native"
# Match the host architecture used by flutter build macos.
export CGO_ENABLED=1
export GOARCH=$(go env GOHOSTARCH)
go build -buildmode=c-shared -o "$app/native/libairim.dylib" ./cmd/airim-c
cd "$app"
flutter build macos --release
bundle="$app/build/macos/Build/Products/Release/AirIM.app"
echo "Built $bundle"
