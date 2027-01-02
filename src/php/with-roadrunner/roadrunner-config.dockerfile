################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
ADD --link ./with-roadrunner/rootfs/ /

################################################################################
RUN <<'EOF'
echo 'Configure RoadRunner'
[ -z "$DEBUG" ] || set -x; set -e

env-default HEALTH_PORT '2020'
env-default HEALTH_CHECK_URL 'http://127.0.0.1:${HEALTH_PORT}/healthz'

# No worker runs until the first request in debug mode,
# so accept any answer then
env-default ONLIVE_WAIT_CODES "\$(is-debug && echo '^[1-5][0-9]{2}\$')"

if has-cmd s6-service; then
    s6-service roadrunner longrun '#!/bin/bash
# rr prints only a fatal error there, the finish hook shows it
exec 2>/run/roadrunner.err
static="$(roadrunner-static)"
exec in-app /usr/local/bin/rr \
    -w "$APP_PATH" \
    $([ "$(id -u)" != 0 ] || echo "-o server.user=$APP_USER -o server.group=$APP_GROUP") \
    -o http.address=0.0.0.0:$(listen-port "$SERVER_HTTP_PORT" 80) \
    -o http.ssl.address=0.0.0.0:$(listen-port "$SERVER_HTTPS_PORT" 443) \
    -o http.ssl.cert=/etc/ssl/site/server.crt \
    -o http.ssl.key=/etc/ssl/site/server.key \
    -o logs.level=$(if is-debug; then echo debug; else echo error; fi) \
    -o logs.mode=$(if is-debug; then echo development; else echo production; fi) \
    -o logs.output=$(log-path stdout) \
    -o rpc.listen=tcp://127.0.0.1:6001 \
    -o status.address=$(roadrunner-health backend) \
    ${static:+-o "$static"} \
    $ROADRUNNER_COMMAND_OPTIONS \
    $(roadrunner-health override) \
    $(if is-debug; then echo "-o http.pool.debug=1 -d"; fi) \
    serve
'
    s6-service shutdown-delay requires roadrunner

    s6-service roadrunner-health longrun '#!/bin/bash
exec in-app roadrunner-health serve
'
    s6-service shutdown-delay requires roadrunner-health
fi

EOF
