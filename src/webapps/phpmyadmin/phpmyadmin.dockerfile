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
ARG BUILD_FROM_IMAGE="shinsenter/phpfpm-nginx"
ARG BUILD_TAG_PREFIX=""

ARG PHP_VERSION="8.6"
ARG PHP_VARIANT=""

FROM ${BUILD_FROM_IMAGE}:${BUILD_TAG_PREFIX}php${PHP_VERSION}${PHP_VARIANT}
ARG  DEBUG

################################################################################
ADD --link ./rootfs/ /

################################################################################
# https://docs.phpmyadmin.net/en/latest/setup.html
ENV DOCUMENT_ROOT=""
ENV DISABLE_AUTORUN_GENERATING_INDEX=1
# one of its dependencies is a git repository
ENV COMPOSER_REQUIRES_GIT=1
RUN env-default INITIAL_PROJECT "phpmyadmin/phpmyadmin"

################################################################################
INCLUDE ./meta
ONBUILD RUN hook --strict onbuild

################################################################################
# Not routed until you set traefik.enable=true
LABEL traefik.enable=false

################################################################################
