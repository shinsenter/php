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
