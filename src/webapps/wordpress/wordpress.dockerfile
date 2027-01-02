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
# https://wordpress.org/documentation/category/installation/
ENV DOCUMENT_ROOT=""
ENV DISABLE_AUTORUN_GENERATING_INDEX=1

# Recommended PHP configuration limits
ENV PHP_MAX_EXECUTION_TIME="600"
ENV PHP_MAX_INPUT_TIME="400"
ENV PHP_MAX_INPUT_VARS="1000"
ENV PHP_MEMORY_LIMIT="256M"
ENV PHP_POST_MAX_SIZE="48M"
ENV PHP_UPLOAD_MAX_FILESIZE="32M"

################################################################################
ARG WPCLI_URL=https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar
ARG WPCLI_PATH=/usr/local/bin/wp-cli

RUN --mount=type=bind,source=./helper_cache,target=/tmp/helper_cache <<'EOF'
echo 'Install WP-CLI'
[ -z "$DEBUG" ] || set -x; set -e

env-default "alias wp-cli='$WPCLI_PATH --allow-root'"
WPCLI_LEGACY_URL="${WPCLI_LEGACY_URL:-https://github.com/wp-cli/wp-cli/releases/download/v2.9.0/wp-cli-2.9.0.phar}"
env-default WPCLI_LEGACY_URL    "$WPCLI_LEGACY_URL"
env-default INITIAL_PROJECT     'manual'
env-default WORDPRESS_CRON      '0'
env-default ENABLE_CRONTAB      '$(is-true "$WORDPRESS_CRON" && [ "$(id -u)" = 0 ] && echo 1 || echo 0)'
env-default WP_CLI_DIR          '/.wp-cli'
env-default WP_CLI_CACHE_DIR    '$WP_CLI_DIR/cache/'
env-default WP_CLI_PACKAGES_DIR '$WP_CLI_DIR/packages/'
env-default WP_CLI_CONFIG_PATH  '$WP_CLI_DIR/config.yml'
env-default WP_DEBUG            '$_debug'
env-default WP_DEBUG_LOG        '$_stdout'
env-default WORDPRESS_DEBUG     '$_debug'

# WP-CLI 2.10+ needs PHP 7.2.24+
if php -r 'exit(version_compare(PHP_VERSION, "7.2.24", "<") ? 0 : 1);'; then
    php -r "copy('$WPCLI_LEGACY_URL', '$WPCLI_PATH');"
elif [ -f /tmp/helper_cache/wp-cli.phar ]; then
    cp /tmp/helper_cache/wp-cli.phar "$WPCLI_PATH"
else
    php -r "copy('$WPCLI_URL', '$WPCLI_PATH');"
fi
chmod +xr "$WPCLI_PATH"
$WPCLI_PATH --allow-root --version

web-cmd wp "$WPCLI_PATH --allow-root"

# cron needs root, so a non-root container runs the due events from here
if has-cmd s6-service; then
    s6-service wordpress-cron longrun '#!/bin/bash
if ! is-true "$WORDPRESS_CRON" || [ "$(id -u)" = 0 ]; then exec s6-svc -Od .; fi
exec 2>&1
while sleep 60; do
    wp core is-installed 2>/dev/null && wp cron event run --due-now
done
'
fi
EOF

################################################################################
INCLUDE ./meta
ONBUILD RUN hook --strict onbuild

################################################################################
