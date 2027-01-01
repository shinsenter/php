################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
# Get IPE script
# See: https://github.com/mlocati/docker-php-extension-installer
# ADD --link --chmod=755 $IPE_SOURCE /usr/local/bin/

COPY --link --from=mlocati/php-extension-installer:latest --chmod=755 \
    /usr/bin/install-php-extensions \
    /usr/local/bin/

################################################################################
ENV COMPOSER_HOME="/.composer"
ENV COMPOSER_ALLOW_SUPERUSER="1"

################################################################################
ADD --link ./common/php/shell-php/ /usr/local/utils/

################################################################################

ARG PHP_SKIP_MODULES
RUN <<'EOF'
echo 'Install Composer and PHP extensions'
[ -z "$DEBUG" ] || set -x; set -e

if has-cmd pear; then
    pear channel-update pear.php.net
    pear list-upgrades 2>&1 | grep -qF 'No upgrades available' || pear upgrade --force || true
fi

has-cmd pecl && pecl upgrade-all || true

env-default '# Environment variables for Composer'
env-default COMPOSER_ALLOW_XDEBUG        '$(is-debug && echo 1 || echo 0)'
env-default COMPOSER_FUND                '0'
env-default COMPOSER_HTACCESS_PROTECT    '1'
env-default COMPOSER_MEMORY_LIMIT        '-1'
env-default COMPOSER_MINIMAL_CHANGES     '1'
env-default COMPOSER_NO_AUDIT            '1'
env-default COMPOSER_NO_INTERACTION      '1'
env-default COMPOSER_OPTIMIZE_AUTOLOADER '0'
env-default COMPOSER_PROCESS_TIMEOUT     '0'

env-default '# Environment variables for IPE'
env-default IPE_DEBUG                  '0'
env-default IPE_ASPELL_LANGUAGES       'en'
env-default IPE_GD_WITHOUTAVIF         '1'
env-default IPE_ICU_EN_ONLY            '1'
env-default IPE_INSTANTCLIENT_BASIC    '1'
env-default IPE_KEEP_SYSPKG_CACHE      '0'
env-default IPE_LZF_BETTERCOMPRESSION  '1'
env-default IPE_SWOOLE_WITHOUT_IOURING '1'

# Every IPE module, uncomment one to install it by default
modules=(
    @composer
    # amqp
    apcu
    # apcu_bc
    # ast
    bcmath
    # bitset
    # blackfire
    # brotli
    # bz2
    calendar
    # cassandra
    # cmark
    # csv
    # dba
    # ddtrace
    # decimal
    # ds
    # ecma_intl
    # enchant
    # ev
    # event
    # excimer
    exif
    # ffi
    # ftp
    gd
    # gearman
    # geoip
    # geos
    # geospatial
    gettext
    # gmagick
    # gmp
    # gnupg
    # grpc
    # http
    igbinary
    # imagick
    # imap
    # inotify
    # interbase
    intl
    # ion
    # ioncube_loader
    # ip2location
    # jsmin
    # json_post
    # jsonpath
    # judy
    # ldap
    # luasandbox
    # lz4
    # lzf
    # mailparse
    # maxminddb
    mbstring
    # mcrypt
    # md4c
    # memcache
    # memcached
    # memprof
    # mongo
    # mongodb
    # mosquitto
    msgpack
    # mssql
    # mysql
    mysqli
    # newrelic
    # nsq
    # oauth
    # oci8
    # odbc
    opcache
    # opencensus
    # openswoole
    # opentelemetry
    # operator
    # parallel
    # parle
    pcntl
    # pcov
    # pdo_dblib
    # pdo_firebird
    pdo_mysql
    # pdo_oci
    # pdo_odbc
    pdo_pgsql
    # Debian only, the Alpine build fails
    # pdo_snowflake
    # pdo_sqlsrv
    pgsql
    # phalcon
    # php_trie
    # phpy
    # pkcs11
    # pq
    # propro
    # protobuf
    # pspell
    # psr
    # pthreads
    # raphf
    # rdkafka
    # recode
    redis
    # relay
    # rrd
    # saxon
    # seasclick
    # seaslog
    # shmop
    # simdjson
    # smbclient
    # snappy
    # snmp
    # snuffleupagus
    # soap
    # sockets
    sodium
    # solr
    # sourceguardian
    # spx
    # sqlsrv
    # ssh2
    # statgrab
    # stomp
    # swoole
    # sybase_ct
    # sync
    # sysvmsg
    # sysvsem
    # sysvshm
    # tensor
    # tideways
    tidy
    # timezonedb
    # translit
    # uopz
    # uploadprogress
    uuid
    # uv
    # Debian only, the Alpine build fails
    # v8js
    # vips
    # vld
    # wddx
    # wikidiff2
    # xattr
    # xdebug
    # xdiff
    # xhprof
    # xlswriter
    # xmldiff
    # xmlrpc
    # xpass
    # xsl
    # yac
    # yajl_stream
    yaml
    # yar
    # zephir_parser
    zip
    # zmq
    # zookeeper
    # zstd
)

# Skip the modules that IPE does not support,
# one failure fails the whole install
if [ -n "$PHP_SKIP_MODULES" ]; then
    wanted=("${modules[@]}"); modules=()
    for m in "${wanted[@]}"; do
        # A module that PHP already has is never skipped
        if [[ " $PHP_SKIP_MODULES " == *" $m "* ]] && ! php -r 'exit(extension_loaded($argv[1]) ? 0 : 1);' "$m"; then
            echo "WARN: skip $m, not supported on PHP $PHP_VERSION"
        else
            modules+=("$m")
        fi
    done
fi

phpaddmod "${modules[@]}"   || true

php -m
composer -V

# The only check: installation errors are ignored above
php_version="$(php -r 'echo PHP_VERSION;')"
if [[ "$php_version" =~ (alpha|beta|RC|dev) ]]; then
    echo "WARN: skip required modules check for pre-release PHP $php_version"
else
    required_modules=(bcmath curl dom gd json mbstring mysqli opcache openssl pdo pdo_mysql pdo_pgsql pdo_sqlite phar session simplexml zip zlib)
    # php -m lists opcache as "Zend OPcache"
    installed_modules="$(php -m | sed 's/^Zend OPcache$/opcache/' | tr '[:upper:]' '[:lower:]')"
    missing_modules=()
    for module in "${required_modules[@]}"; do
        printf '%s\n' "$installed_modules" | grep -qx "$module" || missing_modules+=("$module")
    done
    if [ "${#missing_modules[@]}" -gt 0 ]; then
        echo "ERROR: missing PHP modules: ${missing_modules[*]}" >&2
        exit 1
    fi
fi

major_version=$(composer --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+' | cut -d. -f1)
if [ -n "$major_version" ] && [ "$major_version" -lt 2 ]; then
    composer global require hirak/prestissimo
fi

has-cmd php      && web-cmd root php      "$(type -P php)"
has-cmd php-fpm  && web-cmd root php-fpm  "$(type -P php-fpm)"
has-cmd pecl     && web-cmd root pecl     "$(type -P pecl)"
has-cmd composer && web-cmd root composer "$(type -P composer)"

if grep -qF -- 'exec "$@"' /init && has-cmd php; then
    sed -i '/exec "$@"/c\
if [[ " $@ " == *" php-fpm "* ]]; then\n\
    php_conf="$(php-envvars php_conf)"\n\
    fpm_conf="$(php-envvars fpm_conf)"\n\
    if [ -f "$php_conf" ] && [ -f "$fpm_conf" ]; then\n\
        options="php-fpm -c $php_conf -y $fpm_conf --allow-to-run-as-root -d clear_env=no"\n\
        set -- ${@/php-fpm/$options}\n\
    fi\n\
elif [[ " $@ " == *" php "* ]]; then\n\
    set -- web-do "$@"\n\
fi\n\
\n\
exec "$@"' /init
fi

if has-cmd php-fpm && has-cmd s6-service; then
    s6-service php-fpm longrun '#!/usr/bin/env bash
exec in-app php-fpm --nodaemonize \
    --allow-to-run-as-root \
    -c "$(php-envvars php_conf)" \
    -y "$(php-envvars fpm_conf)" \
    -d clear_env=no'
    # SIGQUIT lets running requests finish
    s6-service php-fpm down-signal SIGQUIT
fi

# Fails the build when this PHP cannot parse the script, writes nothing
if has-cmd php; then
    sed '1,/^exec /d;/^DockerPHP$/,$d' /usr/local/utils/php-envvars >/tmp/envvars.php
    # An empty or cut-off extract would lint as valid
    grep -qx '<?php' /tmp/envvars.php
    grep -qx DockerPHP /usr/local/utils/php-envvars
    php -l </tmp/envvars.php
    rm /tmp/envvars.php
fi

EOF

################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
################################################################################
