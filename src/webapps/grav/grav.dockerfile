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
# https://learn.getgrav.org/2/basics/installation
ENV DOCUMENT_ROOT=""
ENV DISABLE_AUTORUN_GENERATING_INDEX=1
ENV COMPOSER_REQUIRES_GIT=1
RUN env-default INITIAL_PROJECT "getgrav/grav"

################################################################################
RUN web-cmd grav   'php "$APP_PATH"/bin/grav'
RUN web-cmd gpm    'php "$APP_PATH"/bin/gpm'
RUN web-cmd plugin 'php "$APP_PATH"/bin/plugin'

################################################################################
INCLUDE ./meta
ONBUILD RUN hook --strict onbuild

################################################################################
