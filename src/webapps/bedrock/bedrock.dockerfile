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
ARG BUILD_FROM_IMAGE="shinsenter/wordpress"
ARG BUILD_TAG_PREFIX=""

ARG PHP_VERSION="8.6"
ARG PHP_VARIANT=""

FROM ${BUILD_FROM_IMAGE}:${BUILD_TAG_PREFIX}php${PHP_VERSION}${PHP_VARIANT}
ARG  DEBUG

################################################################################
ADD --link ./rootfs/ /

################################################################################
# https://roots.io/bedrock/docs/installation/
ENV DOCUMENT_ROOT="web"
ENV DISABLE_AUTORUN_GENERATING_INDEX=1
RUN env-default INITIAL_PROJECT  'roots/bedrock'
RUN env-default ENABLE_CRONTAB   '$(is-true "$DISABLE_WP_CRON" && echo 0 || echo 1)'
RUN env-default CRONTAB_SETTINGS '*/5 * * * * curl http://localhost/wp/wp-cron.php 2>&1'

################################################################################
RUN wp-cli --allow-root package install aaemnnosttv/wp-cli-dotenv-command:^2.0 || true

################################################################################
INCLUDE ./meta
ONBUILD RUN hook --strict onbuild

################################################################################
