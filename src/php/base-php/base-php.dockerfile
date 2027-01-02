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
INCLUDE ./common/php/php-backports

################################################################################

FROM php-base
ARG  DEBUG

ARG PHP_VERSION="8.6"
ENV PHP_VERSION=${PHP_VERSION//-rc/}

################################################################################
INCLUDE ./common/os/os-common
INCLUDE ./common/os/os-crontab
INCLUDE ./common/php/php-extensions
INCLUDE ./common/php/php-ini-directives

################################################################################
EXPOSE 22

################################################################################
INCLUDE ./meta

################################################################################
