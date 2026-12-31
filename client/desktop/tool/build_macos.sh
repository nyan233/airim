#!/usr/bin/env bash
set -euo pipefail
app=$(cd "$(dirname "$0")/.." && pwd)
cd "$app/.."
mkdir -p "$app/native"
# Match the host architecture used by flutter build macos.
export CGO_ENABLED=1
export GOARCH=$(go env GOHOSTARCH)
go build -trimpath -ldflags="-s -w" -buildmode=c-shared -o "$app/native/libairim.dylib" ./cmd/airim-c
go build -trimpath -ldflags="-s -w" -o "$app/native/airim-host" ./cmd/airim-desktop
cd "$app"
flutter build macos --release "$@"
bundle="$app/build/macos/Build/Products/Release/AirIM.app"
cp "$app/native/airim-host" "$bundle/Contents/MacOS/airim-host"
codesign --force --sign "${AIRIM_CODESIGN_IDENTITY:--}" --entitlements "$app/macos/Runner/Host.entitlements" "$bundle/Contents/MacOS/airim-host"
# Incremental Xcode builds can retain an outer seal from before the embedded
# frameworks changed. Refresh the local build signature, preserving entitlements.
if ! codesign --verify --deep --strict "$bundle" 2>/dev/null; then
  codesign --force --sign "${AIRIM_CODESIGN_IDENTITY:--}" \
    --preserve-metadata=entitlements,flags,runtime "$bundle"
fi
codesign --verify --deep --strict "$bundle"
echo "Built $bundle"
