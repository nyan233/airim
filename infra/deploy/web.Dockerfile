FROM golang:1.27.4-bookworm AS binaries
WORKDIR /src
COPY infra/ infra/
COPY service/ service/
COPY client/ client/
RUN --mount=type=cache,target=/go/pkg/mod --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 go -C infra build -trimpath -buildvcs=false -o /out/web ./cmd/webserver && \
    GOOS=js GOARCH=wasm go -C client build -trimpath -buildvcs=false -ldflags="-s -w" -o /out/airim.wasm ./cmd/airim-wasm && \
    cp "$(go -C client env GOROOT)/lib/wasm/wasm_exec.js" /out/

FROM node:24-bookworm-slim AS admin
WORKDIR /src/service/adminweb
COPY service/adminweb/package*.json ./
RUN npm ci
COPY service/adminweb/ ./
RUN npm run build

FROM node:24-bookworm-slim AS im
RUN apt-get update && apt-get install -y --no-install-recommends protobuf-compiler libprotobuf-dev && rm -rf /var/lib/apt/lists/*
WORKDIR /src/client/web
COPY client/web/package*.json ./
RUN npm ci
COPY pb/ /src/pb/
COPY client/web/ ./
ARG VITE_RUNTIME_VERSION
ENV VITE_RUNTIME_VERSION=$VITE_RUNTIME_VERSION
COPY --from=binaries /out/airim.wasm /out/wasm_exec.js ./public/runtime/${VITE_RUNTIME_VERSION}/
RUN test -n "$VITE_RUNTIME_VERSION" && node scripts/build-core.mjs --proto-only && \
    node node_modules/vue-tsc/bin/vue-tsc.js --noEmit && node node_modules/vite/bin/vite.js build --base=/static/imweb/ && \
    gzip -9 -k "dist/runtime/$VITE_RUNTIME_VERSION/airim.wasm"

FROM alpine:3.22
ARG VITE_RUNTIME_VERSION
ENV VITE_RUNTIME_VERSION=$VITE_RUNTIME_VERSION
COPY --from=binaries /out/web /usr/local/bin/airim-web
COPY --from=im /src/client/web/dist/ /srv/web/imweb/
COPY --from=admin /src/service/adminweb/dist/ /srv/web/adminweb/
COPY infra/deploy/web.toml /etc/airim/web.toml
USER 10001:10001
EXPOSE 8080
HEALTHCHECK --interval=15s --timeout=4s --retries=3 CMD wget -q -O /dev/null http://127.0.0.1:8080/healthz || exit 1
ENTRYPOINT ["/usr/local/bin/airim-web"]
