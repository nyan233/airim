#!/bin/sh
set -eu
port=$(jq -er --arg name "$1" --arg kind "$2" '.[] | select(.service == $name) | .ports[] | select(.kind == $kind) | .port' "$AIRIM_SERVICES_FILE")
if [ "$1" = metakv ]; then
    exec metakvctl --addr "127.0.0.1:$port" get __airim_readiness__
fi
exec nc -z -w 2 127.0.0.1 "$port"
