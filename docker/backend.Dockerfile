# syntax=docker/dockerfile:1

FROM golang:1.27-alpine AS build
WORKDIR /src

COPY backend/src/go.mod backend/src/go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod go mod download

COPY backend/src/ ./
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/eebus-gateway ./cmd


FROM alpine:3.22

# Runs as nobody (65534): the host's dbus-daemon, reached through the mounted
# socket, only answers uids it can resolve on the host, and nobody exists on
# practically every Linux system. The cert directory is created here, owned by
# that user, so a fresh named volume mounted on it inherits the ownership and
# stays writable.
RUN mkdir -p /data/cert \
 && chown 65534:65534 /data/cert

COPY --from=build /out/eebus-gateway /usr/local/bin/eebus-gateway

ENV EEBUS_CERT_DIR=/data/cert \
    GIN_MODE=release

USER 65534:65534
VOLUME /data/cert

# 8080: HTTP/WebSocket API, 1024: EEBUS SHIP (TLS)
EXPOSE 8080 1024

ENTRYPOINT ["eebus-gateway"]
