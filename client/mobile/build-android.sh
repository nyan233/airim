#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 1 ]]; then
    echo "usage: bash client/mobile/build-android.sh OUTPUT_DIR" >&2
    exit 2
fi

ndk=${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}
if [[ -z "$ndk" ]]; then
    echo "set ANDROID_NDK_HOME to the Android NDK directory" >&2
    exit 2
fi
ndk=$(cd "$ndk" && pwd)
case "$(uname -s)" in
    Linux) host=linux-x86_64 ;;
    Darwin) host=darwin-x86_64 ;;
    *) echo "use a Linux or macOS host with the Android NDK" >&2; exit 2 ;;
esac
compiler="$ndk/toolchains/llvm/prebuilt/$host/bin/aarch64-linux-android24-clang"
if [[ ! -x "$compiler" ]]; then
    echo "Android arm64 compiler not found: $compiler" >&2
    exit 2
fi

client=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
mkdir -p "$1/arm64-v8a"
output=$(cd "$1/arm64-v8a" && pwd)
CGO_ENABLED=1 GOOS=android GOARCH=arm64 CC="\"$compiler\"" \
    go -C "$client" build -buildmode=c-shared -ldflags="-extldflags=-Wl,-z,max-page-size=16384" \
    -o "$output/libairim.so" ./cmd/airim-c
