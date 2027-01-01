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
