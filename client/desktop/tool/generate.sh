#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/../../.." && pwd)
cd "$root"
mkdir -p client/desktop/lib/generated
# Install with: dart pub global activate protoc_plugin 25.1.0
export PATH="${PUB_CACHE:-$HOME/.pub-cache}/bin:$PATH"
protoc -I pb ${PROTOC_INCLUDE:+-I "$PROTOC_INCLUDE"} --dart_out=client/desktop/lib/generated \
  $(rg --files pb/client pb/call/api.proto pb/bot pb/infra/mq pb/infra/cronjob/api.proto pb/common pb/user pb/contact pb/group pb/message pb/key pb/media pb/timeline pb/infra/mqtt pb/infra/gateway pb/options -g '*.proto' | sed 's|^pb/||') \
  google/protobuf/any.proto google/protobuf/empty.proto google/protobuf/descriptor.proto
