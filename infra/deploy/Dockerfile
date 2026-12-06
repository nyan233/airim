FROM golang:1.24.6-bookworm AS build
WORKDIR /src/infra
COPY infra/go.mod infra/go.sum ./
RUN go mod download
COPY infra/ ./
ARG SERVICE
RUN CGO_ENABLED=0 go build -trimpath -o /out/airim ./service/${SERVICE} && \
    if [ "${SERVICE}" = metakv ]; then CGO_ENABLED=0 go build -trimpath -o /out/metakvctl ./cmd/metakvctl; fi

FROM alpine:3.22
RUN apk add --no-cache ca-certificates jq netcat-openbsd && \
    adduser -D -u 10001 airim && mkdir -p /var/lib/airim && chown airim /var/lib/airim
COPY --from=build /out/ /usr/local/bin/
COPY infra/deploy/healthcheck.sh /usr/local/bin/airim-health
USER airim
ENTRYPOINT ["/usr/local/bin/airim"]
