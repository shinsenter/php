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
