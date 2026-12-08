FROM golang:1.24.6-bookworm AS build
WORKDIR /src
COPY infra/go.mod infra/go.sum ./infra/
COPY service/user/go.mod service/user/go.sum ./service/user/
COPY service/contact/go.mod service/contact/go.sum ./service/contact/
COPY service/message/go.mod service/message/go.sum ./service/message/
RUN go -C infra mod download && \
    go -C service/user mod download && \
    go -C service/contact mod download && \
    go -C service/message mod download
COPY infra/ ./infra/
COPY service/ ./service/
ARG SERVICE
RUN set -eux; \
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

FROM alpine:3.22
RUN apk add --no-cache ca-certificates jq netcat-openbsd && \
    adduser -D -u 10001 airim && mkdir -p /var/lib/airim && chown airim /var/lib/airim
COPY --from=build /out/ /usr/local/bin/
COPY infra/deploy/healthcheck.sh /usr/local/bin/airim-health
USER airim
ENTRYPOINT ["/usr/local/bin/airim"]
