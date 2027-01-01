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
# https://laravel.com/docs/master/installation
ENV DOCUMENT_ROOT="public"
ENV DISABLE_AUTORUN_GENERATING_INDEX=1
# below PHP 8.0 a new install would be a release with known security holes
RUN if php -r 'exit(PHP_VERSION_ID < 80000 ? 1 : 0);'; then env-default INITIAL_PROJECT "laravel/laravel"; fi

################################################################################
RUN <<'EOF'
echo 'Configure Laravel'
[ -z "$DEBUG" ] || set -x; set -e

env-default LARAVEL_AUTO_MIGRATION      '1'
env-default LARAVEL_AUTO_OPTIMIZE       '0'
env-default LARAVEL_ENABLE_QUEUE_WORKER '0'
env-default LARAVEL_ENABLE_SCHEDULER    '1'
env-default LARAVEL_ENABLE_HORIZON      '0'
env-default LARAVEL_ENABLE_PULSE        '0'
env-default LARAVEL_ENABLE_REVERB       '0'

web-cmd artisan 'php "$APP_PATH"/artisan'

# Laravel 4 needs mcrypt
if php -r 'exit(PHP_VERSION_ID < 70200 ? 0 : 1);'; then phpaddmod mcrypt; fi

if has-cmd s6-service; then
    s6-service queue_worker longrun '#!/usr/bin/env bash
if is-true "$LARAVEL_ENABLE_QUEUE_WORKER" && help="$(artisan queue:work --help 2>/dev/null)"; then
    # before Laravel 5.3 a worker without --daemon exits after one job
    daemon=; [[ "$help" != *--daemon* ]] || daemon=--daemon
    exec artisan ${LARAVEL_QUEUE_WORKER_COMMAND:-queue:work $daemon} $LARAVEL_QUEUE_WORKER_OPTIONS
else
    debug-echo "Service for queue worker is not activated or artisan queue:work is not supported."
    exec s6-svc -Od .
fi
'

    s6-service scheduler longrun '#!/usr/bin/env bash
if is-true "$LARAVEL_ENABLE_SCHEDULER" && artisan list --raw 2>/dev/null | grep -q "^schedule:work "; then
    exec artisan ${LARAVEL_SCHEDULER_COMMAND:-"schedule:work"} $LARAVEL_SCHEDULER_OPTIONS
else
    debug-echo "Service for task scheduler is not activated or artisan schedule:work is not supported."
    exec s6-svc -Od .
fi
'

    s6-service horizon longrun '#!/usr/bin/env bash
if is-true "$LARAVEL_ENABLE_HORIZON" && artisan horizon --help &>/dev/null; then
    exec artisan ${LARAVEL_HORIZON_COMMAND:-"horizon"} $LARAVEL_HORIZON_OPTIONS
else
    debug-echo "Service for Laravel Horizon is not activated or artisan horizon is not supported."
    exec s6-svc -Od .
fi
'

    s6-service pulse longrun '#!/usr/bin/env bash
if is-true "$LARAVEL_ENABLE_PULSE" && artisan pulse:check --help &>/dev/null; then
    exec artisan ${LARAVEL_PULSE_COMMAND:-"pulse:check"} $LARAVEL_PULSE_OPTIONS
else
    debug-echo "Service for Laravel Pulse is not activated or artisan pulse:check is not supported."
    exec s6-svc -Od .
fi
'

    s6-service reverb longrun '#!/usr/bin/env bash
if is-true "$LARAVEL_ENABLE_REVERB" && artisan reverb:start --help &>/dev/null; then
    exec artisan ${LARAVEL_REVERB_COMMAND:-"reverb:start"} $(is-debug && echo --debug) $LARAVEL_REVERB_OPTIONS
else
    debug-echo "Service for Laravel Reverb is not activated or artisan reverb:start is not supported."
    exec s6-svc -Od .
fi
'
fi

EOF

################################################################################
EXPOSE 8080

################################################################################
INCLUDE ./meta
ONBUILD RUN hook onbuild

LABEL org.shinsenter.deploy.migrate="artisan migrate --force"
LABEL org.shinsenter.deploy.worker="artisan queue:work"
LABEL org.shinsenter.deploy.scheduler="artisan schedule:work"

################################################################################
