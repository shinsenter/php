################################################################################
#     Part of shinsenter/php: https://code.shin.company/php
#     Copyright (c) Mai Nhut Tan <shin@shin.company>
#     SPDX-License-Identifier: GPL-3.0-or-later
#     If you reuse it, keep this notice and credit the project.
################################################################################

# Copy files from the official image
# take the binary, its config and its data folders from the FrankenPHP image
COPY --link --from=frankenphp /usr/local/lib/libwatcher* /usr/local/lib/
COPY --link --from=frankenphp /usr/local/bin/frankenphp /usr/local/bin/
COPY --link --from=frankenphp /config/caddy /config/caddy
COPY --link --from=frankenphp /data/caddy /data/caddy
COPY --link --from=frankenphp /etc/caddy /etc/caddy
COPY --link --from=frankenphp /etc/frankenphp /etc/frankenphp

################################################################################
RUN <<'EOF'
echo 'Install FrankenPHP'
[ -z "$DEBUG" ] || set -x; set -e

APK_PACKAGES='libstdc++ mailcap libcap' \
APT_PACKAGES='libstdc++6 mailcap libcap2-bin' \
pkg-add && ldconfig /usr/local/lib

mkdir -p /config/caddy /data/caddy /etc/caddy /etc/frankenphp

! has-cmd frankenphp && exit 1

ln -nsf /etc/caddy/Caddyfile /etc/frankenphp/Caddyfile

FRANKENPHP_PATH="/usr/local/bin/frankenphp"
setcap cap_net_bind_service=+ep "$FRANKENPHP_PATH"
"$FRANKENPHP_PATH" version || exit 1

ln -nsf "$FRANKENPHP_PATH" /usr/local/sbin/caddy

web-cmd frankenphp "$FRANKENPHP_PATH"

EOF
