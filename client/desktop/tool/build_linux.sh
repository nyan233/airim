#!/usr/bin/env bash
set -euo pipefail
app=$(cd "$(dirname "$0")/.." && pwd)
cd "$app/.."
mkdir -p "$app/native"
export CGO_ENABLED=1
go build -trimpath -ldflags="-s -w" -o "$app/native/airim-host" ./cmd/airim-desktop
go build -trimpath -ldflags="-s -w" -buildmode=c-shared -o "$app/native/libairim.so" ./cmd/airim-c
cd "$app"
flutter build linux --release "$@"
