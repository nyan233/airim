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

client=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

build_abi() {
    local abi=$1 arch=$2 target=$3 compiler output
    compiler="$ndk/toolchains/llvm/prebuilt/$host/bin/${target}24-clang"
    if [[ ! -x "$compiler" ]]; then
        echo "Android $abi compiler not found: $compiler" >&2
        exit 2
    fi
    mkdir -p "$output_root/$abi"
    output=$(cd "$output_root/$abi" && pwd)
    CGO_ENABLED=1 GOOS=android GOARCH="$arch" CC="\"$compiler\"" \
        go -C "$client" build -buildmode=c-shared -ldflags="-extldflags=-Wl,-z,max-page-size=16384" \
        -o "$output/libairim.so" ./cmd/airim-c
}

output_root=$1
build_abi arm64-v8a arm64 aarch64-linux-android
build_abi x86_64 amd64 x86_64-linux-android
