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
ARG BUILD_FROM_IMAGE="shinsenter/laravel"
ARG BUILD_TAG_PREFIX=""

ARG PHP_VERSION="8.6"
ARG PHP_VARIANT=""

FROM ${BUILD_FROM_IMAGE}:${BUILD_TAG_PREFIX}php${PHP_VERSION}${PHP_VARIANT}
ARG  DEBUG

################################################################################
ADD --link ./rootfs/ /

################################################################################
# https://docs.invoiceshelf.com/install/manual.html
ENV LARAVEL_ENABLE_SCHEDULER=1
RUN <<'EOF'
[ -z "$DEBUG" ] || set -x; set -e

# Fail the build instead of publishing an image with a broken INITIAL_PROJECT
url="$(CURL_OPTIONS=-f download --asset InvoiceShelf/InvoiceShelf 'InvoiceShelf[^/]*\.zip$')" \
    || { echo 'No InvoiceShelf download URL'; exit 1; }
env-default INITIAL_PROJECT "$url"
EOF

################################################################################
INCLUDE ./meta
ONBUILD RUN hook --strict onbuild

################################################################################
