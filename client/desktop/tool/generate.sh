#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/../../.." && pwd)
# Install with npm --prefix client/web ci and dart pub global activate protoc_plugin 25.1.0
export PATH="${PUB_CACHE:-$HOME/.pub-cache}/bin:$PATH"
exec node "$root/client/web/scripts/build-core.mjs" dart
