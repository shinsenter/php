# syntax = ghcr.io/shinsenter/dockerfile-x:v1
################################################################################
#     Part of shinsenter/php: https://code.shin.company/php
#     Copyright (c) Mai Nhut Tan <shin@shin.company>
#     SPDX-License-Identifier: GPL-3.0-or-later
#     If you reuse it, keep this notice and credit the project.
################################################################################

# Enable SBOM attestations
# See: https://docs.docker.com/build/attestations/sbom/
ARG BUILDKIT_SBOM_SCAN_CONTEXT=true

################################################################################
ARG BUILD_FROM_IMAGE="shinsenter/phpfpm-apache"
ARG BUILD_TAG_PREFIX=""

ARG PHP_VERSION="8.6"
ARG PHP_VARIANT=""

FROM ${BUILD_FROM_IMAGE}:${BUILD_TAG_PREFIX}php${PHP_VERSION}${PHP_VARIANT}
ARG  DEBUG

################################################################################
ADD --link ./rootfs/ /

################################################################################
# https://matomo.org/faq/on-premise/installing-matomo/
ENV DOCUMENT_ROOT=""
ENV DISABLE_AUTORUN_GENERATING_INDEX=1
RUN <<'EOF'
[ -z "$DEBUG" ] || set -x; set -e

# Fail the build instead of publishing an image with a broken INITIAL_PROJECT
tag="$(CURL_OPTIONS=-f download --tag matomo-org/matomo)" \
    || { echo 'No Matomo release tag'; exit 1; }
env-default INITIAL_PROJECT "https://codeload.github.com/matomo-org/matomo/legacy.tar.gz/refs/tags/$tag?ext=.tar.gz"
EOF

################################################################################
INCLUDE ./meta
ONBUILD RUN hook --strict onbuild

################################################################################
