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
ARG BUILD_FROM_IMAGE="shinsenter/phpfpm-nginx"
ARG BUILD_TAG_PREFIX=""

ARG PHP_VERSION="8.6"
ARG PHP_VARIANT=""

FROM ${BUILD_FROM_IMAGE}:${BUILD_TAG_PREFIX}php${PHP_VERSION}${PHP_VARIANT}
ARG  DEBUG

################################################################################
ADD --link ./rootfs/ /

################################################################################
# https://hyperf.wiki/3.1/#/en/quick-start/install
ENV DOCUMENT_ROOT=""
ENV DISABLE_AUTORUN_GENERATING_INDEX=1
RUN env-default INITIAL_PROJECT "hyperf/hyperf-skeleton"
RUN env-default APP_INDEX "bin/hyperf.php"

# PHP-FPM is off here, so /readyz has nothing to ask
LABEL org.shinsenter.deploy.health-path="/healthz"

################################################################################
RUN <<'EOF'
echo 'Install PHP extensions'
[ -z "$DEBUG" ] || set -x; set -e

phpaddmod protobuf swoole

web-cmd hyperf 'php "$(app-index)"'
env-default PHP_SWOOLE_USE_SHORTNAME 'off'
env-default HTTP_SERVER_PORT "9501"

if has-cmd s6-service; then
    s6-service hyperf longrun '#!/bin/bash
exec in-app web-do php $(app-index) start
'
    s6-service php-fpm disable
    s6-service nginx unset php-fpm
    s6-service nginx requires hyperf
fi

EOF

################################################################################
INCLUDE ./meta
ONBUILD RUN hook --strict onbuild

################################################################################
