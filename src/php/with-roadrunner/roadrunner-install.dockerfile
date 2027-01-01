################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
# Install RoadRunner from the original binaries
# take rr and its default config from the RoadRunner image
COPY --link --from=ghcr.io/roadrunner-server/roadrunner:latest /usr/bin/rr /usr/local/bin/
COPY --link --from=ghcr.io/roadrunner-server/roadrunner:latest /etc/rr.yaml /etc/

COPY --link --from=mikefarah/yq:4 /usr/bin/yq /usr/bin/yq

RUN phpaddmod sockets

RUN /usr/local/bin/rr -v || exit 1
