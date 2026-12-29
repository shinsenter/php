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
# https://manual.joomla.org/docs/next/get-started/technical-requirements (public/ is refused)
ENV DOCUMENT_ROOT=""
ENV DISABLE_AUTORUN_GENERATING_INDEX=1
RUN <<'EOF'
[ -z "$DEBUG" ] || set -x; set -e

# The GitHub API rate-limits builds, so read the release pages
# Fail the build instead of publishing an image with a broken INITIAL_PROJECT
tag="$(CURL_OPTIONS='-f --no-insecure' download -I -o /dev/null -w '%{url_effective}' https://github.com/joomla/joomla-cms/releases/latest | sed -n 's|.*/releases/tag/||p')"
url="$(CURL_OPTIONS='-f --no-insecure' download "https://github.com/joomla/joomla-cms/releases/expanded_assets/$tag" | grep -o '/joomla/joomla-cms/releases/download/[^"]*Full_Package\.zip"' | head -n1 | tr -d '"')"
[ -n "$url" ] || { echo 'No Joomla download URL'; exit 1; }
env-default INITIAL_PROJECT "https://github.com$url"
EOF

################################################################################
RUN web-cmd joomla 'php "$APP_PATH"/cli/joomla.php'

################################################################################
INCLUDE ./meta
ONBUILD RUN hook onbuild

################################################################################
