# syntax = ghcr.io/shinsenter/dockerfile-x:v1
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
# Enable SBOM attestations
# See: https://docs.docker.com/build/attestations/sbom/
ARG BUILDKIT_SBOM_SCAN_CONTEXT=true

################################################################################
ARG BUILD_FROM_IMAGE="shinsenter/laravel"
ARG BUILD_TAG_PREFIX=""

ARG PHP_VERSION="8.6"
ARG PHP_VARIANT=""

FROM ${BUILD_FROM_IMAGE}:${BUILD_TAG_PREFIX}php${PHP_VERSION}${PHP_VARIANT}
ARG  DEBUG

################################################################################
ADD  --link ./rootfs/ /

################################################################################
RUN <<'EOF'
[ -z "$DEBUG" ] || set -x; set -e

# https://github.com/coollabsio/coolify
# The GitHub API rate-limits builds, so read the release pages
# Fail the build instead of publishing an image with a broken INITIAL_PROJECT
tag="$(CURL_OPTIONS='-f --no-insecure' download -I -o /dev/null -w '%{url_effective}' https://github.com/coollabsio/coolify/releases/latest | sed -n 's|.*/releases/tag/||p')"
[ -n "$tag" ] || { echo 'No Coolify release tag'; exit 1; }
env-default INITIAL_PROJECT "https://codeload.github.com/coollabsio/coolify/legacy.tar.gz/refs/tags/$tag?ext=.tar.gz"
EOF

# https://coolify.io/docs/installation
ENV PHP_POST_MAX_SIZE="256M"
ENV PHP_UPLOAD_MAX_FILESIZE="256M"
ENV QUEUE_CONNECTION="sync"
ENV LARAVEL_ENABLE_HORIZON=1
ENV LARAVEL_ENABLE_SCHEDULER=1

################################################################################
INCLUDE ./meta
ONBUILD RUN hook onbuild

################################################################################
# Not routed until you set traefik.enable=true
LABEL traefik.enable=false

################################################################################
