################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
ADD --link ./with-apache/rootfs/ /

################################################################################
RUN <<'EOF'
echo 'Configure Apache2'
[ -z "$DEBUG" ] || set -x; set -e

env-default '# Environment variables for Apache2'
env-default APACHE_LOG_LEVEL 'error'
env-default APACHE_ERROR_LOG '$_stderr'
env-default APACHE_ACCESS_LOG '$_stdout'
env-default APACHE_ALLOW_OVERRIDE 'all'
env-default APACHE_BROTLI_QUALITY '5'
env-default APACHE_DEFLATE_LEVEL '5'
env-default APACHE_DISABLE_MODULES ''
env-default APACHE_EXPIRES 'access plus 1 month'
env-default APACHE_KEEPALIVE_TIMEOUT '120'
env-default APACHE_REFERRER_POLICY 'strict-origin-when-cross-origin'
env-default APACHE_REQUEST_READ_TIMEOUT 'header=0 body=0'
env-default APACHE_MAX_CONNECTIONS_PER_CHILD '0'
env-default APACHE_MAX_REQUEST_WORKERS '150'
env-default APACHE_MAX_SPARE_SERVERS '10'
env-default APACHE_MAX_SPARE_THREADS '75'
env-default APACHE_MIN_SPARE_SERVERS '5'
env-default APACHE_MIN_SPARE_THREADS '10'
env-default APACHE_START_SERVERS '2'
env-default APACHE_THREADS_PER_CHILD '25'

env-default HEALTH_PORT '2020'
env-default HEALTH_CHECK_URL 'http://127.0.0.1:${HEALTH_PORT}/healthz'

# Disable PHP-FPM logging to stdout
env-default PHP_LISTEN '/run/php-fpm.sock'
env-default PHP_ACCESS_LOG '/var/log/php-fpm.log'

CONF_FILE=/etc/apache2/apache2.conf
MODS_FILE=/etc/apache2/modules.conf

# Built-in modules cannot be loaded again
builtin=" $( { apache2 -l || httpd -l; } 2>/dev/null | sed -n 's/^ *mod_\(.*\)\.c$/\1/p' | tr '\n' ' ') "

if [ -f "$CONF_FILE" ]; then
    if [ -d /etc/apache2/modules ]; then
        echo -e "# Begin Modules\n# End Modules" >$MODS_FILE
        for module_path in /etc/apache2/modules/*.so ; do
            module="${module_path##*mod_}"
            [[ "$builtin" == *" ${module%.so} "* ]] && continue
            module="${module/.so/_module}"
            echo "Found ${module} at ${module_path}"
            sed -i "s|^# End Modules|#LoadModule ${module} ${module_path}\n# End Modules|" $MODS_FILE >/dev/null 2>&1
        done
    fi

    if has-cmd httpd; then
        mv -f "$CONF_FILE" /etc/apache2/httpd.conf
    fi
fi

mkdir -p /etc/apache2 \
    /etc/apache2/custom.d \
    /etc/apache2/mods-enabled \
    /etc/apache2/sites-enabled \
    /run/apache2 \
    /var/lib/apache2 \
    /var/log/apache2 \
    /usr/logs

a2dismod ado auth_digest autoindex cgi cgid dav dbd include info mime_magic mpm_prefork php userdir 2>&1 || true
enable_mods=""
for module in access_compat alias auth_basic authn_core authn_file authz_core authz_host brotli \
    cache deflate dir env expires filter headers http2 log_config mime \
    mpm_event negotiation proxy proxy_fcgi remoteip reqtimeout rewrite setenvif ssl status unixd; do
    [[ "$builtin" == *" $module "* ]] || enable_mods="$enable_mods $module"
done
a2enmod $enable_mods 2>&1 || true

if apache-has-error 'ProxyFCGIBackendType'; then
    echo 'Disable ProxyFCGIBackendType because it is not supported in this Apache version'
    sed -i 's/ProxyFCGIBackendType/#ProxyFCGIBackendType/g; s/ProxyFCGISetEnvIf/#ProxyFCGISetEnvIf/g' $CONF_FILE /etc/apache2/sites-enabled/01-health.conf
fi

if apache-has-error 'Syntax error'; then
    with-env apache2 -t || true
    exit 1
fi

if has-cmd s6-service; then
    s6-service apache requires php-fpm
    s6-service apache longrun '#!/bin/bash
if [ -f /etc/apache2/envvars ]; then source /etc/apache2/envvars; fi
\rm -f "${APACHE_PID:-/run/apache2.pid}" || true
# With -X, Apache ignores SIGWINCH and stops only on SIGTERM
debug=""
if is-debug; then echo SIGTERM >down-signal || true; debug="-X"; fi
exec wait-for "$(s6-service apache depends php-fpm && echo $PHP_LISTEN)" \
    apache2 -E "$(log-path stderr)" -DFOREGROUND $debug
'
    # SIGWINCH is the graceful stop of Apache
    s6-service apache down-signal SIGWINCH
    s6-service shutdown-delay requires apache
fi

EOF
