#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
project="airim-ci-$(date +%s)-$$"
compose=(docker compose --project-name "$project"
    --file "$root/infra/deploy/compose.yaml" --file "$root/infra/deploy/compose.s3.yaml"
    --file "$root/infra/deploy/compose.ci.yaml")

export AIRIM_ENV=test
export AIRIM_IMAGE_PREFIX=airim-ci/
export AIRIM_VERSION="$project"
export AIRIM_GATEWAY_HTTP_BIND="127.0.0.1:${AIRIM_CI_GATEWAY_PORT:-18080}"
export AIRIM_OBJECTS_HTTP_PORT="${AIRIM_CI_S3_PORT:-18333}"
export AIRIM_MQTT_WS_PORT="${AIRIM_CI_MQTT_PORT:-17749}"
export AIRIM_TEST_GATEWAY_URL="http://$AIRIM_GATEWAY_HTTP_BIND"
export AIRIM_ADMIN_HTTP_PORT="${AIRIM_CI_ADMIN_PORT:-18082}"
export AIRIM_TEST_ADMIN_URL="http://127.0.0.1:$AIRIM_ADMIN_HTTP_PORT"
export AIRIM_PG_PASSWORD
AIRIM_PG_PASSWORD=$(openssl rand -hex 32)
export PGHOST=127.0.0.1 PGUSER=airim PGSSLMODE=disable PGPORT="${AIRIM_CI_PG_PORT:-18522}"
export PGPASSWORD="$AIRIM_PG_PASSWORD" AIRIM_TEST_POSTGRES=1
unset AIRIM_PG_PASSWORD_FILE
export AIRIM_STORAGE_S3_PUBLIC_URL="http://127.0.0.1:$AIRIM_OBJECTS_HTTP_PORT"
export AIRIM_MQTT_PUBLIC_URL="ws://127.0.0.1:$AIRIM_MQTT_WS_PORT/mqtt"
export AIRIM_STORAGE_APPLY_TOKEN
export AIRIM_RPC_IDENTITY_KEY
AIRIM_RPC_IDENTITY_KEY=$(openssl rand -hex 32)
export AIRIM_VALKEY_PASSWORD
AIRIM_VALKEY_PASSWORD=$(openssl rand -hex 32)
export AIRIM_GATEWAY_TEST_VALKEY_ADDR="127.0.0.1:${AIRIM_CI_VALKEY_PORT:-18679}"
export AIRIM_GATEWAY_TEST_VALKEY_PASSWORD="$AIRIM_VALKEY_PASSWORD"
export AIRIM_STORAGE_KEY AIRIM_STORAGE_ADMIN_TOKEN AIRIM_MEDIA_INSPECT_TOKEN
AIRIM_STORAGE_KEY=$(openssl rand -base64 32)
AIRIM_STORAGE_ADMIN_TOKEN=$(openssl rand -hex 32)
AIRIM_MEDIA_INSPECT_TOKEN=$(openssl rand -hex 32)
export AIRIM_MEDIA_STORAGE_KEY
AIRIM_STORAGE_APPLY_TOKEN=$(openssl rand -hex 32)
AIRIM_MEDIA_STORAGE_KEY=$(openssl rand -base64 32)
unset AIRIM_GATEWAY_METHODS
unset AIRIM_ADMIN_BOOTSTRAP_PASSWORD

docker compose version
profile_dir=$(mktemp -d)
export AIRIM_SEAWEED_S3_FILE="$profile_dir/s3.json"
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
    rm -f -- "$AIRIM_SEAWEED_S3_FILE" "$profile_dir/default.json" "$AIRIM_CI_SOKV_SECCOMP_PROFILE"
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
profile_digest=$(openssl dgst -sha256 "$profile_dir/default.json")
[[ "${profile_digest##* }" == 3320527d4568265ac97a077609b1bfd4cfd0d789eeb9239b7e094b1526675406 ]]
jq '.syscalls += [
    {names: ["io_uring_setup", "io_uring_enter", "io_uring_register"], action: "SCMP_ACT_ALLOW"}
]' "$profile_dir/default.json" > "$AIRIM_CI_SOKV_SECCOMP_PROFILE"

# Scoped to the disposable CI network. Keep credentials out of process arguments.
export AIRIM_STORAGE_S3_READ AIRIM_STORAGE_S3_WRITE
AIRIM_STORAGE_S3_READ="ci-read:$(openssl rand -hex 32)"
AIRIM_STORAGE_S3_WRITE="ci-write:$(openssl rand -hex 32)"
(umask 077; openssl rand -hex 32 | jq -R '
  def signer($name; $value; $actions):
    {name:$name,credentials:[($value|split(":")|{accessKey:.[0],secretKey:.[1]})],actions:$actions};
  {identities:[
    {name:"ci",credentials:[{accessKey:"ci-local",secretKey:.}],actions:["Admin","Read","Write","List","Tagging"]},
    signer("read";env.AIRIM_STORAGE_S3_READ;["Read:airim-im"]),
    signer("write";env.AIRIM_STORAGE_S3_WRITE;["Write:airim-im","Write:airim-admin"]),
    {name:"anonymous",actions:["Read:airim-public"]}
  ]}' > "$AIRIM_SEAWEED_S3_FILE")
"${compose[@]}" pull valkey postgres seaweedfs traefik
"${compose[@]}" --parallel 2 build
bash "$root/infra/deploy/test-ingress.sh"
"${compose[@]}" up -d --no-build --pull never --wait --wait-timeout 180
go -C "$root/infra" test ./database -count=1 -timeout 1m
go -C "$root/service/message" test -tags integration -run '^Test(MessageStoreMigration|PrivateHintsOnlyAfterCommit|PrivateMQRecoveryAndBatchSync|StreamExpiryDatabase)$' -count=1 -timeout 3m
export AIRIM_SESSION_TEST_VALKEY_ADDR="$AIRIM_GATEWAY_TEST_VALKEY_ADDR"
export AIRIM_SESSION_TEST_VALKEY_PASSWORD="$AIRIM_VALKEY_PASSWORD"
go -C "$root/infra" test ./service/gateway ./session ./service/mqtt -run '^TestValkey' -count=1 -timeout 1m -v
go -C "$root/service/media" test . -run '^TestMediaOwnerAndDownloadScope$' -count=1 -timeout 1m
go -C "$root/service/admin" test . -run '^TestAdminSessionRequiresCurrentRecord$' -count=1 -timeout 1m
AIRIM_SESSION_VALKEY_ADDR="$AIRIM_SESSION_TEST_VALKEY_ADDR" \
    AIRIM_SESSION_VALKEY_PASSWORD="$AIRIM_SESSION_TEST_VALKEY_PASSWORD" \
    AIRIM_MQTT_INTEGRATION=1 go -C "$root/service/message" test . -run '^TestProcessMQTTCluster$' -count=1 -timeout=210s -v
go -C "$root/service/admin" test -tags integration -run '^TestCompose' -count=1 -timeout 3m -v

# Admin integration bootstraps root and changes its test-only password. Create
# fresh, single-use invitations through the same authorized API as adminweb.
admin_session=$(curl --fail --silent --show-error --max-time 15 \
    -H 'Content-Type: application/json' \
    --data-binary @- <<< '{"account":"root","password":"ci-root-replacement-password"}' \
    "$AIRIM_TEST_ADMIN_URL/api/admin/Login" | \
    jq -er 'select((.status.code // 0) == 0) | .session_token | select(length > 0)')
# Configure the two disposable buckets through the normal admin API.
jq 'def target($scope): {scope:$scope,provider:"seaweedfs",endpoint:"http://seaweedfs:8333",region:"us-east-1",bucket:("airim-"+$scope),access_key:.accessKey,secret_key:.secretKey};
    .identities[0].credentials[0] |
    {action:"save",version:0,reason:"CI storage bootstrap",json:({routes:{im:"im-local",admin:"admin-local"},targets:{"im-local":target("im"),"admin-local":target("admin")}}|tojson)}' "$AIRIM_SEAWEED_S3_FILE" |
    curl --fail --silent --show-error --max-time 20 --header @<(printf 'ADMIN_SESSION_ID: %s\n' "$admin_session") \
        -H 'Content-Type: application/json' --data-binary @- "$AIRIM_TEST_ADMIN_URL/api/admin/ManageStorage" |
    jq -e '(.status.code // 0) == 0 and .version == 1' > /dev/null
provision_invitations() {
    jq -n --argjson count "$1" \
        '{count: $count, reason: "compose integration registration fixtures"}' | \
        curl --fail --silent --show-error --max-time 15 \
            -H 'Content-Type: application/json' --header @<(printf 'ADMIN_SESSION_ID: %s\n' "$admin_session") --data-binary @- \
            "$AIRIM_TEST_ADMIN_URL/api/admin/GenerateInvitationCodes" | \
        jq -er --argjson count "$1" \
            'select((.status.code // 0) == 0) | .invitations | select(length == $count) | map(.code) | select(all(.[]; test("^[0-9a-f]{16}$"))) | join(",")'
}
export AIRIM_TEST_INVITATION_CODES
# Private chat (2), group/media (3), device keys (2), avatar (1).
AIRIM_TEST_INVITATION_CODES=$(provision_invitations 8)
go -C "$root/service/message" test -tags integration -run '^TestCompose' -count=1 -timeout 3m -v
AIRIM_TEST_INVITATION_CODES=$(provision_invitations 3)
go -C "$root/client" test -tags integration ./core -run '^TestComposeClient' -count=1 -timeout 2m -v
AIRIM_TEST_INVITATION_CODES=$(provision_invitations 2)
go -C "$root/client" test -tags integration ./core -run '^TestComposeCall$' -count=1 -timeout 1m -v
AIRIM_TEST_INVITATION_CODES=$(provision_invitations 3)
go -C "$root/client" test -tags integration ./core -run '^TestContactJourney$' -count=1 -timeout 2m -v
AIRIM_TEST_INVITATION_CODES=$(provision_invitations 4)
go -C "$root/client" test -tags integration ./core -run '^TestTimelineJourney$' -count=1 -timeout 2m -v
go -C "$root/service/user" test -tags integration -run '^TestInvitationTransactions$' -count=1 -timeout 1m -v
