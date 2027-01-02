################################################################################
#     Part of shinsenter/php: https://code.shin.company/php
#     Copyright (c) Mai Nhut Tan <shin@shin.company>
#     SPDX-License-Identifier: GPL-3.0-or-later
#     If you reuse it, keep this notice and credit the project.
################################################################################

RUN <<'EOF'
echo 'Configure shutdown delay'
[ -z "$DEBUG" ] || set -x; set -e

env-default '# Seconds to wait before stopping the servers, so a load balancer can drain this container'
env-default SHUTDOWN_DELAY '0'

# A service stops before the ones it depends on, so each web server adds itself
if has-cmd s6-service; then
    s6-service shutdown-delay oneshot '#!/bin/bash
exit 0
'
fi

EOF
