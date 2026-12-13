#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 ]]; then
    echo "usage: bash client/mobile/build-ios.sh OUTPUT_DIR [iphoneos|iphonesimulator [arm64|x86_64 ...]]" >&2
    exit 2
fi

mkdir -p "$1"
output=$(cd "$1" && pwd)
shift
platform=${1:-iphoneos}
if [[ $# -gt 0 ]]; then shift; fi
if [[ $# -eq 0 ]]; then set -- arm64; fi

case "$platform" in
    iphoneos) target_suffix="" ;;
    iphonesimulator) target_suffix="-simulator" ;;
    *) echo "unsupported iOS platform: $platform" >&2; exit 2 ;;
esac

clang=$(xcrun --sdk "$platform" --find clang)
sdk=$(xcrun --sdk "$platform" --show-sdk-path)
client=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
go_binary=${AIRIM_GO:-go}
deployment=${IPHONEOS_DEPLOYMENT_TARGET:-15.0}
archives=()

for arch in "$@"; do
    case "$platform/$arch" in
        iphoneos/arm64|iphonesimulator/arm64) goarch=arm64 ;;
        iphonesimulator/x86_64) goarch=amd64 ;;
        *) echo "unsupported iOS target: $platform/$arch" >&2; exit 2 ;;
    esac
    slice="$output/$platform-$arch"
    mkdir -p "$slice"
    CGO_ENABLED=1 GOOS=ios GOARCH="$goarch" \
        CC="\"$clang\" -target $arch-apple-ios$deployment$target_suffix -isysroot \"$sdk\"" \
        "$go_binary" -C "$client" build -buildmode=c-archive -o "$slice/libairim.a" ./cmd/airim-c
    archives+=("$slice/libairim.a")
done

cp "$slice/libairim.h" "$output/libairim.h"
if [[ ${#archives[@]} -eq 1 ]]; then
    cp "${archives[0]}" "$output/libairim.a"
else
    xcrun lipo -create "${archives[@]}" -output "$output/libairim.a"
fi
