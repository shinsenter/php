################################################################################
#     Part of shinsenter/php: https://code.shin.company/php
#     Copyright (c) Mai Nhut Tan <shin@shin.company>
#     SPDX-License-Identifier: GPL-3.0-or-later
#     If you reuse it, keep this notice and credit the project.
################################################################################

# Install crontab
RUN <<'EOF'
echo 'Configure base crontab'
[ -z "$DEBUG" ] || set -x; set -e

env-default '# Environment variables for crontab'
env-default ENABLE_CRONTAB   '0'
env-default CRONTAB_SETTINGS ''
env-default CRONTAB_SHELL    '/bin/bash'
env-default CRONTAB_MAILTO   '$APP_ADMIN'
env-default CRONTAB_OPTIONS  ''

if ! has-cmd crond; then
    # Name the standalone sysusers, else apt installs the whole systemd
    sysusers=
    if apt-cache depends cron-daemon-common 2>/dev/null | grep -q systemd-standalone-sysusers; then
        sysusers=systemd-standalone-sysusers
    fi
    pkg-add cron $sysusers
    ln -nsf $(type -P cron) /usr/sbin/crond
fi

if has-cmd s6-service; then
    s6-service crontab longrun '#!/bin/bash
if is-true "$ENABLE_CRONTAB" && [ "$(id -u)" = 0 ]; then
    exec 2>&1
    exec cron-run -f $CRONTAB_OPTIONS
else
    exec s6-svc -Od .
fi
'
fi

EOF

################################################################################
#     Part of shinsenter/php: https://code.shin.company/php
#     If you reuse it, keep this notice and credit the project.
################################################################################
