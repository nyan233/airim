FROM golang:1.27.4-bookworm AS binaries
WORKDIR /src
COPY infra/ infra/
RUN --mount=type=cache,target=/go/pkg/mod --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 go -C infra build -trimpath -buildvcs=false -o /out/web ./cmd/webserver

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
ARG VITE_AIRIM_PUBLIC_IM_ORIGIN
ARG VITE_AIRIM_PUBLIC_OBJECTS_ORIGIN
# Public Firebase Web application identifiers. No server credentials here.
ARG VITE_FIREBASE_API_KEY
ARG VITE_FIREBASE_PROJECT_ID
ARG VITE_FIREBASE_APP_ID
ARG VITE_FIREBASE_MESSAGING_SENDER_ID
ARG VITE_FIREBASE_VAPID_KEY
RUN npm run build -- --base=/static/imweb/

FROM alpine:3.22
COPY --from=binaries /out/web /usr/local/bin/airim-web
COPY --from=im /src/client/web/dist/ /srv/web/imweb/
COPY --from=admin /src/service/adminweb/dist/ /srv/web/adminweb/
COPY infra/deploy/web.toml /etc/airim/web.toml
USER 10001:10001
EXPOSE 8080
HEALTHCHECK --interval=15s --timeout=4s --retries=3 CMD wget -q -O /dev/null http://127.0.0.1:8080/healthz || exit 1
ENTRYPOINT ["/usr/local/bin/airim-web"]
