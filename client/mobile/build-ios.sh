#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 1 ]]; then
    echo "usage: bash client/mobile/build-ios.sh OUTPUT_DIR" >&2
    exit 2
fi

clang=$(xcrun --sdk iphoneos --find clang)
sdk=$(xcrun --sdk iphoneos --show-sdk-path)
client=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
mkdir -p "$1"
output=$(cd "$1" && pwd)

CGO_ENABLED=1 GOOS=ios GOARCH=arm64 \
    CC="\"$clang\" -target arm64-apple-ios13.0 -isysroot \"$sdk\"" \
    go -C "$client" build -buildmode=c-archive -o "$output/libairim.a" ./cmd/airim-c
