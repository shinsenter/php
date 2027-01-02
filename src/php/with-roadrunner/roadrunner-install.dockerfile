################################################################################
#     Part of shinsenter/php: https://code.shin.company/php
#     Copyright (c) Mai Nhut Tan <shin@shin.company>
#     SPDX-License-Identifier: GPL-3.0-or-later
#     If you reuse it, keep this notice and credit the project.
################################################################################

# Install RoadRunner from the original binaries
# take rr and its default config from the RoadRunner image
COPY --link --from=ghcr.io/roadrunner-server/roadrunner:latest /usr/bin/rr /usr/local/bin/
COPY --link --from=ghcr.io/roadrunner-server/roadrunner:latest /etc/rr.yaml /etc/

COPY --link --from=mikefarah/yq:4 /usr/bin/yq /usr/bin/yq

RUN phpaddmod sockets

RUN /usr/local/bin/rr -v || exit 1
