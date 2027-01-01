################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
ENV NGINX_PID=/run/nginx.pid

# Set by build/config.sh, the OS package is only a reference for build options
# Nginx version to build from https://nginx.org, a number like "1.30.6".
ARG NGINX_VERSION=""

RUN --mount=type=bind,source=./with-nginx/nginx-build,target=/tmp/nginx-build \
    --mount=type=bind,source=./helper_cache,target=/tmp/helper_cache <<'EOF'
echo 'Install Nginx'
[ -z "$DEBUG" ] || set -x; set -e

[ -n "$NGINX_VERSION" ] || { echo 'ERROR: NGINX_VERSION must be a version number (build with build/config.sh)' >&2; exit 1; }

export APK_PACKAGES='--virtual .nginx-deps nginx build-base linux-headers openssl-dev pcre2-dev zlib-dev'
export APT_PACKAGES='nginx build-essential libssl-dev libpcre2-dev zlib1g-dev'
pkg-add

APK_PACKAGES='--virtual .nginx-brotli brotli-dev' APT_PACKAGES='libbrotli-dev' pkg-add

if bash /tmp/nginx-build; then
    nginx_bin="$(command -v nginx)"
    stage=/usr/src/nginx-stage

    dirs="$(nginx -V 2>&1 | tr ' ' '\n' | sed -n 's/^--[a-z-]*-path=//p' | grep -v '^stderr$' || true)"

    make -C /usr/src/nginx install DESTDIR="$stage"
    strip --strip-all "$stage$nginx_bin" || true
    prefix="$(nginx -V 2>&1 | tr ' ' '\n' | sed -n 's/^--prefix=//p')"
    rm -rf "$stage"/etc/nginx/*.default "$stage"/etc/nginx/koi-utf "$stage"/etc/nginx/koi-win "$stage"/etc/nginx/win-utf "$stage$prefix/html"

    # On Alpine the build tools are one virtual package,
    # apk cannot remove a member alone
    keep-libs /usr/src/nginx/objs/nginx
    APK_PACKAGES='.nginx-deps .nginx-brotli' APT_PACKAGES='nginx nginx-common' pkg-del

    cp -a "$stage"/. /
    for path in $dirs; do mkdir -p "${path%/*}"; done
else
    echo "ERROR: cannot build Nginx $NGINX_VERSION" >&2
    exit 1
fi

rm -rf /usr/src/nginx /usr/src/nginx-stage
APK_PACKAGES='.nginx-brotli' APT_PACKAGES='libbrotli-dev' pkg-del
APK_PACKAGES='.nginx-deps' pkg-del
unset APK_PACKAGES APT_PACKAGES

\rm -rf /var/www/localhost \
    /etc/init.d/nginx* \
    /etc/ssl/nginx* \
    /etc/nginx/nginx.conf \
    /etc/nginx/http.d \
    /etc/nginx/modules-* \
    /etc/nginx/sites-* \
    /etc/nginx/conf-* \
    "$APP_PATH"/*
EOF
