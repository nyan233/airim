#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
project="airim-ci-$(date +%s)-$$"
compose=(docker compose --project-name "$project" --file "$root/infra/deploy/compose.yaml")

export AIRIM_ENV=test
export AIRIM_IMAGE_PREFIX=airim-ci/
export AIRIM_VERSION="$project"
export AIRIM_GATEWAY_HTTP_BIND="127.0.0.1:${AIRIM_CI_GATEWAY_PORT:-18080}"
export AIRIM_STORAGE_HTTP_BIND="127.0.0.1:${AIRIM_CI_STORAGE_PORT:-18081}"
export AIRIM_MQTT_WS_PORT="${AIRIM_CI_MQTT_PORT:-17749}"
export AIRIM_TEST_GATEWAY_URL="http://$AIRIM_GATEWAY_HTTP_BIND"
export AIRIM_STORAGE_PUBLIC_URL="http://$AIRIM_STORAGE_HTTP_BIND"
export AIRIM_MQTT_PUBLIC_URL="ws://127.0.0.1:$AIRIM_MQTT_WS_PORT/mqtt"
export AIRIM_STORAGE_APPLY_TOKEN
export AIRIM_MEDIA_STORAGE_KEY
AIRIM_STORAGE_APPLY_TOKEN=$(openssl rand -hex 32)
AIRIM_MEDIA_STORAGE_KEY=$(openssl rand -base64 32)
unset AIRIM_GATEWAY_METHODS

docker compose version

cleanup() {
    local result=$?
    trap - EXIT
    if (( result != 0 )); then
        "${compose[@]}" ps --all || true
        "${compose[@]}" logs --no-color --tail=150 || true
    fi
    if ! "${compose[@]}" down --volumes --remove-orphans --rmi all --timeout 10 && (( result == 0 )); then
        result=1
    fi
    exit "$result"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

"${compose[@]}" --parallel 2 build
"${compose[@]}" up -d --no-build --pull never --wait --wait-timeout 180
go -C "$root/service/message" test -tags integration -run '^TestCompose' -count=1 -timeout 3m -v
