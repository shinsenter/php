################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
# Set defaults from build arguments
ARG APP_PATH="/var/www/html"
ARG APP_GID="33"
ARG APP_UID="33"
ARG APP_GROUP="www-data"
ARG APP_USER="www-data"

ARG APT_LISTCHANGES_FRONTEND=none
ARG DEBCONF_NOWARNINGS=yes
ARG DEBIAN_FRONTEND=noninteractive
ARG DOCKER_ENTRYPOINT=/usr/local/bin/docker-php-entrypoint

################################################################################
ADD  --link ./common/os/rootfs/ /

################################################################################
COPY --link --from=ghcr.io/shinsenter/su-exec:latest \
    --chown=root:root --chmod=0755 \
    /su-exec /sbin/su-exec

################################################################################
ENV APP_PATH="$APP_PATH"
ENV APP_USER="$APP_USER"
ENV APP_GROUP="$APP_GROUP"

ENV ENV="/usr/local/etc/.env"
ENV PATH="/usr/local/aliases:/usr/local/utils:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
ENV PS1="\\u@\\h:\\w\\$ "
ENV PRESQUASH_SCRIPTS="cleanup"

################################################################################
RUN --mount=type=bind,source=./common/os/patches/distro-patch,target=/tmp/distro-patch \
    sh /tmp/distro-patch

################################################################################
RUN <<'EOF'
echo 'Configure OS middlewares'
[ -z "$DEBUG" ] || set -x; set -e

APK_PACKAGES='findutils ncurses shadow tar tzdata unzip xz' \
APT_PACKAGES='busybox ncurses-base ncurses-bin xz-utils' \
pkg-add bash ca-certificates coreutils curl htop less openssl procps msmtp upgrade

# vi comes from busybox, vim-tiny carries open CVEs
pkg-del vim-tiny vim-common
has-cmd vi || { [ ! -x /bin/busybox ] || ln -s /bin/busybox /usr/local/bin/vi; }

BASH_PATH="$(command -v bash)"
SH_PATH="$(command -v sh 2>/dev/null || echo '/bin/sh')"
if [ -x "$BASH_PATH" ]; then
    sed -i '1s|^#!.*|#!/bin/bash|' /usr/local/utils/*
    ln -nsf "$BASH_PATH" "$SH_PATH"
fi

if [ ! -e /sbin/nologin ] && has-cmd nologin; then
    ln -nsf "$(command -v nologin)" /sbin/nologin
fi
EOF

################################################################################
# After the package upgrade, which would overwrite the libraries
RUN --mount=type=bind,source=./common/os/patches/middleware-patch,target=/tmp/middleware-patch \
    --mount=type=bind,source=./helper_cache,target=/tmp/helper_cache \
    bash /tmp/middleware-patch

################################################################################
RUN <<'EOF'
env-default '# Default debug mode'
env-default DEBUG '0'

env-default '# Default user and group'
env-default DEFAULT_GROUP "$APP_GROUP"
env-default DEFAULT_USER  "$APP_USER"

ownership "$APP_GROUP" "$APP_GID" "$APP_USER" "$APP_UID"

if [ "$(web-do whoami)" != "$APP_USER" ]; then
    echo 'Failed to install su-exec'
    exit 1
fi

web-mkdir "$APP_PATH"

EOF

################################################################################
ONBUILD RUN hook --strict onbuild
RUN DOCKER_NAME="shinsenter/***" hook --strict onbuild

################################################################################
RUN <<'EOF'
echo 'Configure base OS'
[ -z "$DEBUG" ] || set -x; set -e

env-default '# Aliases for common commands'
env-default 'alias ls="ls --color=auto"'
env-default 'alias l1="ls -1"'
env-default 'alias ll="ls -alh"'
env-default 'alias less="less -N"'

env-default '# Environment variables for OS'
env-default APT_LISTCHANGES_FRONTEND $APT_LISTCHANGES_FRONTEND
env-default DEBCONF_NOWARNINGS $DEBCONF_NOWARNINGS
env-default DEBIAN_FRONTEND $DEBIAN_FRONTEND
env-default HISTCONTROL 'ignoreboth'
env-default HISTFILESIZE '2000'
env-default HISTSIZE '1000'
env-default HISTTIMEFORMAT '%F %T '
env-default LANG 'C.UTF-8'
env-default LANGUAGE 'C.UTF-8'
env-default LC_ALL 'C'
env-default PROMPT_COMMAND 'history -a'
env-default TERM 'xterm'
env-default TZ 'UTC'

env-default '# Environment variables for cleanup'
env-default UPGRADE_BEFORE_CLEANUP '1'
env-default CLEANUP_DEV_PACKAGES '1'
env-default CLEANUP_PHPDBG '$(has-cmd php-fpm && echo 1 || echo 0)'

env-default '# Environment variables for sendmail'
env-default SMTP_HOST 'mailpit'
env-default SMTP_PORT '1025'
env-default SMTP_LOG '$_stdout'
env-default SMTP_FROM ''
env-default SMTP_USER ''
env-default SMTP_PASSWORD ''
env-default SMTP_AUTH ''
env-default SMTP_TLS ''

if ! getent group mail >/dev/null 2>&1; then
    groupadd mail
fi

if has-cmd msmtp-wrapper; then
    if has-cmd sendmail; then
        old="$(type -P sendmail)"
        pkg-del sendmail && \rm -f "$old" || true
    fi

    new="$(type -P msmtp-wrapper)"
    mv -f $new "$(dirname $new)/sendmail"
    # Callers of the usual path get the same SMTP settings as PHP
    ln -nsf "$(dirname $new)/sendmail" /usr/sbin/sendmail
fi

mkcert --days 3652 \
    --cert-file /etc/ssl/site/server.crt \
    --key-file  /etc/ssl/site/server.key \
    localhost 127.0.0.1 ::1
# site-cert replaces this pair in each container
mkdir -p /usr/local/share
sha256sum /etc/ssl/site/server.crt >/usr/local/share/site-cert.sha256

if [ -f "$DOCKER_ENTRYPOINT" ]; then mv -f "$DOCKER_ENTRYPOINT" /init; fi

EOF

################################################################################
COPY --chmod=0755 --link ./common/os/docker-php-entrypoint "$DOCKER_ENTRYPOINT"

################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
################################################################################
