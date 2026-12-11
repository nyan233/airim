FROM node:22-bookworm-slim AS adminweb
WORKDIR /adminweb
COPY service/adminweb/package.json service/adminweb/package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY service/adminweb/index.html service/adminweb/vite.config.js ./
COPY service/adminweb/src/ ./src/
RUN npm run build

FROM golang:1.24.6-bookworm AS build
WORKDIR /src
COPY infra/go.mod infra/go.sum ./infra/
COPY service/user/go.mod service/user/go.sum ./service/user/
COPY service/contact/go.mod service/contact/go.sum ./service/contact/
COPY service/message/go.mod service/message/go.sum ./service/message/
COPY service/group/go.mod service/group/go.sum ./service/group/
COPY service/media/go.mod service/media/go.sum ./service/media/
COPY service/key/go.mod service/key/go.sum ./service/key/
COPY service/admin/go.mod service/admin/go.sum ./service/admin/
RUN --mount=type=cache,target=/go/pkg/mod go -C infra mod download && \
    go -C service/user mod download && \
    go -C service/contact mod download && \
    go -C service/message mod download && \
    go -C service/group mod download && \
    go -C service/media mod download && \
    go -C service/key mod download && \
    go -C service/admin mod download
COPY infra/ ./infra/
COPY service/ ./service/
ARG SERVICE
RUN --mount=type=cache,target=/go/pkg/mod --mount=type=cache,target=/root/.cache/go-build set -eux; \
    if [ "${SERVICE}" = rpc-metrics ]; then \
        CGO_ENABLED=0 go -C infra build -trimpath -o /out/airim ./cmd/rpc-metrics; \
    elif [ -d "service/${SERVICE}" ]; then \
        CGO_ENABLED=0 go -C "service/${SERVICE}" build -trimpath -o /out/airim ./cmd; \
    else \
        CGO_ENABLED=0 go -C infra build -trimpath -o /out/airim ./service/${SERVICE}; \
    fi; \
    if [ "${SERVICE}" = metakv ]; then \
        CGO_ENABLED=0 go -C infra build -trimpath -o /out/metakvctl ./cmd/metakvctl; \
        CGO_ENABLED=0 go -C infra build -trimpath -o /out/configctl ./cmd/configctl; \
    fi; \
    if [ "${SERVICE}" = mq ]; then CGO_ENABLED=0 go -C infra build -trimpath -o /out/mqctl ./cmd/mqctl; fi; \
    if [ "${SERVICE}" = mqtt ]; then CGO_ENABLED=0 go -C infra build -trimpath -o /out/mqttcheck ./cmd/mqttcheck; fi; \
    if [ "${SERVICE}" = permission ]; then CGO_ENABLED=0 go -C infra build -trimpath -o /out/permissioncheck ./cmd/permissioncheck; fi

COPY --from=adminweb /adminweb/dist/ /adminweb-dist/
RUN mkdir -p /out-adminweb; \
    if [ "${SERVICE}" = gateway ]; then cp -R /adminweb-dist/. /out-adminweb/; fi

FROM alpine:3.22
RUN apk add --no-cache ca-certificates jq netcat-openbsd && \
    adduser -D -u 10001 airim && mkdir -p /var/lib/airim && chown airim /var/lib/airim
COPY --from=build /out/ /usr/local/bin/
COPY --from=build /out-adminweb/ /usr/local/share/airim/adminweb/
COPY service/adminweb/LICENSE.vue-element-admin /usr/local/share/airim/adminweb/LICENSE.vue-element-admin
COPY infra/deploy/healthcheck.sh /usr/local/bin/airim-health
USER airim
ENTRYPOINT ["/usr/local/bin/airim"]
