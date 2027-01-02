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
ARG BUILD_FROM_IMAGE="shinsenter/php"
ARG BUILD_TAG_PREFIX=""

ARG PHP_VERSION="8.6"
ARG PHP_VARIANT="zts-alpine"
ARG BUILD_SOURCE_IMAGE="dunglas/frankenphp:1-php8.4-alpine"

FROM ${BUILD_SOURCE_IMAGE} AS frankenphp
FROM ${BUILD_FROM_IMAGE}:${BUILD_TAG_PREFIX}${PHP_VERSION//-rc/}-${PHP_VARIANT}
ARG  DEBUG

################################################################################
INCLUDE ./with-f8p/f8p-install
INCLUDE ./with-f8p/f8p-config
INCLUDE ./common/web/web-shutdown-delay
INCLUDE ./common/os/os-s6-overlay

RUN env-default DISABLE_ONLIVE_HOOK '0'
RUN env-default '# Other user-defined environment variables are from here'

################################################################################
EXPOSE 80
EXPOSE 443
EXPOSE 443/udp

CMD []

################################################################################
INCLUDE ./meta
ONBUILD RUN hook --strict onbuild

ARG   BUILD_SOURCE_IMAGE
LABEL build_from="$BUILD_SOURCE_IMAGE"

################################################################################
LABEL traefik.enable=true
LABEL org.shinsenter.deploy.http-port="80"
LABEL org.shinsenter.deploy.health-port="2020"
LABEL org.shinsenter.deploy.health-path="/readyz"
