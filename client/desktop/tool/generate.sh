#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/../../.." && pwd)
cd "$root"
mkdir -p client/desktop/.dart_tool
# Install with: dart pub global activate protoc_plugin 25.1.0
export PATH="${PUB_CACHE:-$HOME/.pub-cache}/bin:$PATH"
# Generate only the client protocol and its dependencies. The runtime supplies
# the well-known Any type. Dart clients don't implement protobuf servers.
archive=client/desktop/.dart_tool/client-protos.zip
protoc -I pb ${PROTOC_INCLUDE:+-I "$PROTOC_INCLUDE"} --dart_out="$archive" \
  client/{bindings,protocol,runtime}.proto common/error.proto options/method.proto \
  {bot,call,contact,group,key,media,message,timeline,user}/api.proto \
  infra/{cronjob,gateway,mq,mqtt}/api.proto infra/mqtt/events.proto google/protobuf/empty.proto
unzip -Z1 "$archive" | grep -E '\.pb(enum)?\.dart$' | xargs unzip -oq "$archive" -d client/desktop/lib/generated
