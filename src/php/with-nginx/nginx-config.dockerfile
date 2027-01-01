################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
ADD --link ./with-nginx/rootfs/ /

################################################################################
RUN <<'EOF'
echo 'Configure Nginx'
[ -z "$DEBUG" ] || set -x; set -e

SUPP_GROUPS=$(id -Gn "$APP_USER" | tr ' ' ',')
usermod -G $APP_GROUP,nginx nginx &>/dev/null || true
usermod -G $SUPP_GROUPS,nginx $APP_USER &>/dev/null || true

env-default HEALTH_PORT '2020'
env-default HEALTH_CHECK_URL 'http://127.0.0.1:${HEALTH_PORT}/healthz'

# Longer than the 90 s Traefik keeps idle connections
env-default NGINX_KEEPALIVE_TIMEOUT '120'

# Disable PHP-FPM logging to stdout
env-default PHP_LISTEN '/run/php-fpm.sock'
env-default PHP_ACCESS_LOG '/var/log/php-fpm.log'

mkdir -p /etc/nginx \
    /etc/nginx/custom.d \
    /etc/nginx/modules-enabled \
    /etc/nginx/proxies.d \
    /etc/nginx/sites-enabled \
    /var/tmp/nginx \
    /var/tmp/nginx/client_body \
    /var/tmp/nginx/proxy \
    /var/tmp/nginx/fastcgi \
    /var/tmp/nginx/uwsgi \
    /var/tmp/nginx/scgi \
    /var/lib/nginx /var/log/nginx /run/nginx

nginx -V 2>&1 | grep -q brotli || rm -f /etc/nginx/custom.d/*brotli.conf

if has-cmd s6-service; then
    s6-service nginx requires php-fpm
    s6-service nginx longrun '#!/usr/bin/env bash
NGINX_PID="${NGINX_PID:-/run/nginx.pid}"
\rm -rf "$NGINX_PID" || true
exec wait-for "$(s6-service nginx depends php-fpm && echo $PHP_LISTEN)" \
    nginx -g "daemon off;$([ "$(id -u)" != 0 ] || echo "user $APP_USER $APP_GROUP;")pid $NGINX_PID;"
'
    # SIGQUIT lets running requests finish
    s6-service nginx down-signal SIGQUIT
    s6-service shutdown-delay requires nginx
fi

EOF
