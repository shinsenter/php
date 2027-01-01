################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
# Security backports for end-of-life PHP versions
# Rebuild end-of-life PHP with the patches of
# src/php-backports/php<X.Y>/ (spec "backports").
################################################################################
# These ARGs are only used by the FROM below
# (base-php.dockerfile has no copy of them)
ARG BUILD_FROM_IMAGE="php"
ARG PHP_VERSION="8.6"
ARG PHP_VARIANT="fpm-alpine"

FROM ${BUILD_FROM_IMAGE}:${PHP_VERSION}-${PHP_VARIANT} AS php-base
COPY ./php-backports/ /usr/src/php-backports/

RUN --mount=type=bind,source=./common/os/patches/distro-patch,target=/tmp/distro-patch <<'EOF'
set -eu

minor="$(php -r 'echo PHP_MAJOR_VERSION . "." . PHP_MINOR_VERSION;')"
dir=/usr/src/php-backports/php"$minor"

if [ ! -d "$dir" ]; then
    echo "No security backports for PHP $minor"
    rm -rf /usr/src/php-backports
    exit 0
fi

os=debian
command -v apk >/dev/null 2>&1 && os=alpine

echo "Rebuilding PHP $PHP_VERSION ($os) with the backports in ${dir##*/}"

configure_cmd="$(php -i | sed -n 's/^Configure Command => //p')"
[ -n "$configure_cmd" ]

# PHP 7.2 and older use libedit, PHP 7.1 and older have no argon2
libedit="" argon2=""
case "$configure_cmd" in *--with-libedit*) libedit=libedit-dev ;; esac
case "$configure_cmd" in *--with-password-argon2*) argon2=libargon2-dev ;; esac

if [ "$os" = alpine ]; then
    apk add --no-cache --virtual .backports-deps \
        $PHPIZE_DEPS \
        argon2-dev \
        coreutils \
        curl-dev \
        gnu-libiconv-dev \
        $libedit \
        libsodium-dev \
        libxml2-dev \
        linux-headers \
        oniguruma-dev \
        openssl-dev \
        patch \
        readline-dev \
        sqlite-dev
    # GNU libiconv only when the image was built with it
    case "$configure_cmd" in *--with-iconv*)
        rm -vf /usr/include/iconv.h
        # PHP < 8 does not look deeper for GNU libiconv (php-src b480e68)
        [ "${minor%%.*}" -ge 8 ] || ln -sfv /usr/include/gnu-libiconv/iconv.h /usr/include/iconv.h ;;
    esac
else
    sh /tmp/distro-patch
    savedAptMark="$(apt-mark showmanual)"
    apt-get update
    apt-get install -y --no-install-recommends \
        $argon2 \
        libcurl4-openssl-dev \
        $libedit \
        libonig-dev \
        libreadline-dev \
        libsodium-dev \
        libsqlite3-dev \
        libssl-dev \
        libxml2-dev \
        patch \
        zlib1g-dev
fi

export CFLAGS="$PHP_CFLAGS" CPPFLAGS="$PHP_CPPFLAGS" LDFLAGS="$PHP_LDFLAGS" \
    PHP_BUILD_PROVIDER='https://github.com/docker-library/php' \
    PHP_UNAME='Linux - Docker'

docker-php-source extract
cd /usr/src/php

for patchfile in "$dir"/*.patch; do
    [ -e "$patchfile" ] || continue
    case "$patchfile" in
        *.alpine.patch) [ "$os" = alpine ] || continue ;;
        *.debian.patch) [ "$os" = debian ] || continue ;;
    esac
    echo "==> Applying ${patchfile##*/}"
    patch -p1 < "$patchfile"
done

eval "$configure_cmd"
make -j "$(nproc)"
find -type f -name '*.a' -delete
make install
find /usr/local -type f -perm '/0111' -exec sh -euxc 'strip --strip-all "$@" || :' -- '{}' +

cd /
docker-php-source delete
rm -rf /usr/src/php-backports

if [ "$os" = alpine ]; then
    apk del --no-network .backports-deps
else
    apt-mark auto '.*' >/dev/null
    [ -z "$savedAptMark" ] || apt-mark manual $savedAptMark >/dev/null
    apt-get purge -y --auto-remove -o APT::AutoRemove::RecommendsImportant=false
    rm -rf /var/lib/apt/lists/*
fi

rm -rf /tmp/pear ~/.pearrc

php --version
EOF

