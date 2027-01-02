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
ARG OS_BASE="alpine"
ARG OS_VERSION="latest"

# Keep the same fragments as base-os
FROM ${OS_BASE}:${OS_VERSION} AS base-os
ARG  DEBUG

INCLUDE ./common/os/os-common
INCLUDE ./common/os/os-s6-overlay
INCLUDE ./common/os/os-crontab

################################################################################
FROM scratch AS s6-overlay

ARG  S6_PATH
COPY --link --from=base-os $S6_PATH/ /

################################################################################
INCLUDE ./meta

################################################################################
