#!/usr/bin/env bash
# Local single-node Swarm on the dedicated Colima profile. Never removes volumes.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root"
export DOCKER_CONTEXT=colima-airim
settings="$root/infra/deploy/.swarm-local.env"
if [[ ! -f "$settings" ]]; then
  echo "Missing $settings; see infra/deploy/README.md for local setup." >&2
  exit 1
fi
set -a
source "$settings"
set +a
export AIRIM_DATA_NODE
AIRIM_DATA_NODE=$(docker info --format '{{.Swarm.NodeID}}')
if [[ -z "$AIRIM_DATA_NODE" ]]; then
  echo "The dedicated Docker engine must be initialized with docker swarm init." >&2
  exit 1
fi
case "${1:-status}" in
  build)
    proxy_args=()
    if [[ -n "${AIRIM_BUILD_PROXY:-}" ]]; then
      proxy_args=(--build-arg "HTTP_PROXY=$AIRIM_BUILD_PROXY" --build-arg "HTTPS_PROXY=$AIRIM_BUILD_PROXY")
    fi
    for service in metakv mq mqtt permission cronjob storage user contact timeline group media key message call bot admin gateway; do
      docker build "${proxy_args[@]}" --build-arg SERVICE="$service" -f infra/deploy/Dockerfile \
        -t "${AIRIM_IMAGE_PREFIX}${service}:${AIRIM_VERSION}" .
    done
    docker build "${proxy_args[@]}" --build-arg VITE_RUNTIME_VERSION="${AIRIM_VERSION}" -f infra/deploy/web.Dockerfile -t "${AIRIM_IMAGE_PREFIX}web:${AIRIM_VERSION}" .
    docker build "${proxy_args[@]}" -t "${AIRIM_IMAGE_PREFIX}grafana:${AIRIM_VERSION}" infra/deploy/grafana
    docker build "${proxy_args[@]}" --build-arg SERVICE=rpc-metrics -f infra/deploy/Dockerfile \
      -t "${AIRIM_IMAGE_PREFIX}rpc-metrics:${AIRIM_VERSION}" .
    ;;
  up)
    manifests=(-c infra/deploy/stack.yaml -c infra/deploy/stack.local.yaml)
    if [[ -n "${AIRIM_LAN_IP:-}" ]]; then
      manifests+=(-c infra/deploy/stack.lan.yaml)
    fi
    docker stack deploy --resolve-image never "${manifests[@]}" "$AIRIM_STACK_NAME"
    ;;
  status)
    docker stack services "$AIRIM_STACK_NAME"
    ;;
  logs)
    docker service logs --tail 80 "${AIRIM_STACK_NAME}_${2:-admin}"
    ;;
  *) echo "Usage: $0 {build|up|status|logs [service]}" >&2; exit 2 ;;
esac
