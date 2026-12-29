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
# https://github.com/espocrm/espocrm/tree/stable
ENV DOCUMENT_ROOT="public"
ENV DISABLE_AUTORUN_GENERATING_INDEX=1

# https://docs.espocrm.com/administration/server-configuration/#setting-up-crontab
ENV ENABLE_CRONTAB=1
ENV CRONTAB_SETTINGS='* * * * * php -f "$(app-path)"/cron.php 2>&1'
ENV ESPOCRM_CONFIG_USE_WEB_SOCKET=0
RUN <<'EOF'
[ -z "$DEBUG" ] || set -x; set -e

# The GitHub API rate-limits builds, so read the release pages
# Fail the build instead of publishing an image with a broken INITIAL_PROJECT
tag="$(CURL_OPTIONS='-f --no-insecure' download -I -o /dev/null -w '%{url_effective}' https://github.com/espocrm/espocrm/releases/latest | sed -n 's|.*/releases/tag/||p')"
url="$(CURL_OPTIONS='-f --no-insecure' download "https://github.com/espocrm/espocrm/releases/expanded_assets/$tag" | grep -o '/espocrm/espocrm/releases/download/[^"]*EspoCRM[^"/]*\.zip"' | head -n1 | tr -d '"')"
[ -n "$url" ] || { echo 'No EspoCRM download URL'; exit 1; }
env-default INITIAL_PROJECT "https://github.com$url"
EOF

# https://docs.espocrm.com/administration/server-configuration/#php-requirements
ENV PHP_MAX_EXECUTION_TIME="180"
ENV PHP_MAX_INPUT_TIME="180"
ENV PHP_MEMORY_LIMIT="256M"
ENV PHP_POST_MAX_SIZE="50M"
ENV PHP_UPLOAD_MAX_FILESIZE="50M"

################################################################################
RUN <<'EOF'
echo 'Configure EspoCRM'
[ -z "$DEBUG" ] || set -x; set -e

phpaddmod zmq || true

# Enable preload to bring a significant performance boost
# see: https://docs.espocrm.com/administration/performance-tweaking/#preloading
# env-default PHP_OPCACHE_PRELOAD '$(app-path)/preload.php'

if has-cmd s6-service; then
    a2enmod proxy proxy_wstunnel
fi

if has-cmd s6-service; then
    s6-service espocrm-websocket longrun '#!/usr/bin/env bash
if is-true "$ESPOCRM_CONFIG_USE_WEB_SOCKET"; then
    export ESPOCRM_CONFIG_USE_WEB_SOCKET="true"
    export ESPOCRM_CONFIG_WEB_SOCKET_DEBUG_MODE="$(is-debug && echo 1 || echo 0)"
    export ESPOCRM_CONFIG_WEB_SOCKET_SSL_ALLOW_SELF_SIGNED="true"
    export ESPOCRM_CONFIG_WEB_SOCKET_URL="ws://localhost:8080"
    export ESPOCRM_CONFIG_WEB_SOCKET_ZERO_M_Q_SUBMISSION_DSN="tcp://espocrm-websocket:5555"
    export ESPOCRM_CONFIG_WEB_SOCKET_ZERO_M_Q_SUBSCRIBER_DSN="tcp://*:5555"
    exec in-app web-do php "$APP_PATH/websocket.php"
else
    exec s6-svc -Od .
fi
'
fi

EOF

# https://docs.espocrm.com/administration/commands/
RUN web-cmd espocrm '"$APP_PATH"/bin/command'
RUN web-cmd clear_cache 'php "$APP_PATH"/clear_cache.php'
RUN web-cmd rebuild 'php "$APP_PATH"/rebuild.php'

################################################################################
INCLUDE ./meta
ONBUILD RUN hook onbuild

################################################################################
