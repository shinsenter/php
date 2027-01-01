# syntax=docker/dockerfile:1
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
# dockerfile-x from the ./upstream submodule, with patched Go modules.
# The result is one layer on scratch: static binaries, CA certificates,
# no shell. Context: this folder.
ARG ORAS_VERSION=1.4.0
# Commit of that tag, so a moved tag fails the build
ARG ORAS_COMMIT=fdeb304ddeeb29f6cc9200457b8775908471c3ad
ARG BUILDKIT_SBOM_SCAN_STAGE=true

################################################################################
################################################################################
FROM --platform=$BUILDPLATFORM golang:alpine AS go
ARG TARGETARCH
ARG ORAS_VERSION
ARG ORAS_COMMIT
# "|" also falls back to the source repo when the proxy drops a download
ENV GOPROXY="https://proxy.golang.org|direct" \
    CGO_ENABLED=0 \
    GOOS=linux \
    GOARCH=$TARGETARCH

RUN apk add --no-cache git upx \
    && git clone -q --depth 1 --branch "v$ORAS_VERSION" \
        https://github.com/oras-project/oras.git /oras \
    && test "$(git -C /oras rev-parse HEAD)" = "$ORAS_COMMIT"

WORKDIR /oras
RUN --mount=type=bind,source=patches/bump-go-deps.sh,target=/patches/bump-go-deps.sh \
    --mount=type=bind,source=patches/go-deps,target=/patches/go-deps \
    /patches/bump-go-deps.sh \
    && go build -trimpath -ldflags='-s -w' -o /out/oras ./cmd/oras

WORKDIR /app
COPY upstream/go.mod upstream/go.sum upstream/main.go ./
COPY upstream/vendor ./vendor
COPY upstream/pkg ./pkg
COPY patches/proxy_containers.go ./pkg/dtp/
RUN --mount=type=bind,source=patches/bump-go-deps.sh,target=/patches/bump-go-deps.sh \
    --mount=type=bind,source=patches/go-deps,target=/patches/go-deps \
    /patches/bump-go-deps.sh \
    && go build -mod=vendor -trimpath -ldflags='-s -w' \
        -o /out/dockerfile-x-frontend .

RUN upx --best --lzma -q /out/oras /out/dockerfile-x-frontend

################################################################################
################################################################################
FROM node:26 AS cli
ARG TARGETARCH
# upstream's pkg stops at Node 18, this is its maintained fork
ARG PKG_VERSION=6.27.0

WORKDIR /app
# Node 26 has no corepack, so call the yarn that upstream ships
RUN printf '#!/bin/sh\nexec node /app/.yarn/releases/yarn-3.6.3.cjs "$@"\n' >/usr/local/bin/yarn \
    && chmod +x /usr/local/bin/yarn
COPY upstream/.yarnrc.yml upstream/yarn.lock upstream/package.json ./
COPY upstream/.yarn .yarn
RUN --mount=type=bind,source=patches/bump-yarn-deps.sh,target=/patches/bump-yarn-deps.sh \
    --mount=type=bind,source=patches/yarn-deps,target=/patches/yarn-deps \
    /patches/bump-yarn-deps.sh \
    && yarn fetch

COPY upstream/src ./src
COPY upstream/index.js upstream/package.json ./
RUN case "$TARGETARCH" in \
        amd64) arch=x64 ;; \
        arm)   arch=armv7 ;; \
        *)     arch="$TARGETARCH" ;; \
    esac \
    && yarn build:ncc \
    && npx -y "@yao-pkg/pkg@$PKG_VERSION" -t "node26-linuxstatic-$arch" \
        -o /out/dockerfile-x --compress=GZip ./dist/index.js

################################################################################
################################################################################
FROM --platform=$BUILDPLATFORM alpine:3 AS rootfs
RUN apk add --no-cache ca-certificates \
    && mkdir -p /out/etc/ssl/certs /out/tmp /out/workspace /out/home/dockerfile-x \
    && cp /etc/ssl/certs/ca-certificates.crt /out/etc/ssl/certs/ \
    && printf '%s\n' 'root:x:0:0:root:/root:/sbin/nologin' \
        'dockerfile-x:x:1000:1000::/home/dockerfile-x:/sbin/nologin' >/out/etc/passwd \
    && printf '%s\n' 'root:x:0:' 'dockerfile-x:x:1000:' >/out/etc/group \
    && chmod 1777 /out/tmp \
    && chown 1000:1000 /out/workspace /out/home/dockerfile-x

COPY --from=go /out/ /out/usr/local/bin/
COPY --from=cli /out/ /out/usr/local/bin/

################################################################################
################################################################################
FROM scratch
LABEL moby.buildkit.frontend.caps="moby.buildkit.frontend.inputs,moby.buildkit.frontend.subrequests,moby.buildkit.frontend.contexts" \
      org.opencontainers.image.source="https://codeberg.org/devthefuture/dockerfile-x" \
      org.opencontainers.image.documentation="https://raw.githubusercontent.com/shinsenter/php/main/.dockerfile-x/README.md" \
      org.opencontainers.image.version="1.6.0"

COPY --link --from=rootfs /out/ /

ENV PATH=/usr/local/bin \
    HOME=/home/dockerfile-x \
    DOCKERFILEX_TMPDIR=/workspace
USER 1000
WORKDIR /workspace
ENTRYPOINT ["/usr/local/bin/dockerfile-x-frontend"]
