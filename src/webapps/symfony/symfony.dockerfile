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
# https://symfony.com/doc/current/setup.html
ENV DOCUMENT_ROOT="public"
# Symfony 2 and 3 serve web/
ENV DOCUMENT_ROOT_FALLBACK="web"
ENV DISABLE_AUTORUN_GENERATING_INDEX=1
# on PHP 8.0 Composer picks an unpatched release and blocks it
RUN env-default INITIAL_PROJECT "symfony/skeleton$(php -r 'echo PHP_VERSION_ID < 80100 ? ":5.4.*" : "";')"

################################################################################
RUN env-default SYMFONY_AUTO_MIGRATION '0'
RUN env-default SYMFONY_AUTO_OPTIMIZE  '0'
# older projects have app/console instead of bin/console
RUN for name in console symfony; do web-cmd $name 'php "$APP_PATH/$([ -f "$APP_PATH/bin/console" ] && echo bin || echo app)/console"'; done

################################################################################
INCLUDE ./meta
ONBUILD RUN hook --strict onbuild

################################################################################
