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
# https://developer.shopware.com/docs/guides/installation/template
ENV DOCUMENT_ROOT="public"
ENV DISABLE_AUTORUN_GENERATING_INDEX=1
RUN env-default INITIAL_PROJECT "shopware/production"

# Shopware needs 512 MB and 30 seconds at least
ENV PHP_MEMORY_LIMIT="512M"
ENV PHP_MAX_EXECUTION_TIME="30"

# Composer blocks mcp/sdk for an advisory and the install stops without this
RUN env-default COMPOSER_NO_BLOCKING '1'

################################################################################
RUN web-cmd console  'php "$APP_PATH"/bin/console'
RUN web-cmd shopware 'php "$APP_PATH"/bin/console'

################################################################################
INCLUDE ./meta
ONBUILD RUN hook --strict onbuild

################################################################################
