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
IFS=, read -ra abis <<< "${AIRIM_ANDROID_ABIS:-arm64-v8a,x86_64}"
for abi in "${abis[@]}"; do
    case "$abi" in
        arm64-v8a) build_abi "$abi" arm64 aarch64-linux-android ;;
        x86_64) build_abi "$abi" amd64 x86_64-linux-android ;;
        *) echo "unsupported AirIM Android ABI: $abi" >&2; exit 2 ;;
    esac
done
