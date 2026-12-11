#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
project="airim-ci-$(date +%s)-$$"
compose=(docker compose --project-name "$project"
    --file "$root/infra/deploy/compose.yaml" --file "$root/infra/deploy/compose.ci.yaml")

export AIRIM_ENV=test
export AIRIM_IMAGE_PREFIX=airim-ci/
export AIRIM_VERSION="$project"
export AIRIM_GATEWAY_HTTP_BIND="127.0.0.1:${AIRIM_CI_GATEWAY_PORT:-18080}"
export AIRIM_STORAGE_HTTP_BIND="127.0.0.1:${AIRIM_CI_STORAGE_PORT:-18081}"
export AIRIM_MQTT_WS_PORT="${AIRIM_CI_MQTT_PORT:-17749}"
export AIRIM_TEST_GATEWAY_URL="http://$AIRIM_GATEWAY_HTTP_BIND"
export AIRIM_ADMIN_HTTP_PORT="${AIRIM_CI_ADMIN_PORT:-18082}"
export AIRIM_TEST_ADMIN_URL="http://127.0.0.1:$AIRIM_ADMIN_HTTP_PORT"
export AIRIM_STORAGE_PUBLIC_URL="http://$AIRIM_STORAGE_HTTP_BIND"
export AIRIM_MQTT_PUBLIC_URL="ws://127.0.0.1:$AIRIM_MQTT_WS_PORT/mqtt"
export AIRIM_STORAGE_APPLY_TOKEN
export AIRIM_MEDIA_STORAGE_KEY
AIRIM_STORAGE_APPLY_TOKEN=$(openssl rand -hex 32)
AIRIM_MEDIA_STORAGE_KEY=$(openssl rand -base64 32)
unset AIRIM_GATEWAY_METHODS
unset AIRIM_ADMIN_BOOTSTRAP_PASSWORD

docker compose version
profile_dir=$(mktemp -d)
export AIRIM_CI_SOKV_SECCOMP_PROFILE="$profile_dir/sokv.json"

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
    rm -f -- "$profile_dir/default.json" "$AIRIM_CI_SOKV_SECCOMP_PROFILE"
    rmdir -- "$profile_dir"
    exit "$result"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# sokv requires Linux io_uring. Keep the pinned Moby default rules and allow
# only its three queue syscalls for the two storage containers in this stack.
curl --fail --silent --show-error --location --max-time 30 --retry 2 \
    https://raw.githubusercontent.com/moby/profiles/a0fa70805f742f7da15b367770d802ea2a86c68b/seccomp/default.json \
    --output "$profile_dir/default.json"
(
    cd "$profile_dir"
    printf '%s  default.json\n' 3320527d4568265ac97a077609b1bfd4cfd0d789eeb9239b7e094b1526675406 | sha256sum --check --status
)
jq '.syscalls += [
    {names: ["io_uring_setup", "io_uring_enter", "io_uring_register"], action: "SCMP_ACT_ALLOW"}
]' "$profile_dir/default.json" > "$AIRIM_CI_SOKV_SECCOMP_PROFILE"

"${compose[@]}" --parallel 2 build
"${compose[@]}" up -d --no-build --pull never --wait --wait-timeout 180
go -C "$root/service/message" test -tags integration -run '^TestCompose' -count=1 -timeout 3m -v
go -C "$root/service/admin" test -tags integration -run '^TestCompose' -count=1 -timeout 3m -v
go -C "$root/client" test -tags integration ./core -run '^TestComposeClient' -count=1 -timeout 2m -v
