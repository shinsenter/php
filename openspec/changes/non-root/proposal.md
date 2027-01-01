<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

# Run every image as a non-root user

## Why

- Every image with the entrypoint exits 1 under `docker run --user` ("Please run this container as the root user!"), so `runAsNonRoot` is impossible.
- **Security**: `su-exec` is installed setuid root (`src/php/common/os/os-common.dockerfile`), so the application user has more rights than it needs.

## What Changes

1. `su-exec` loses the setuid bit (owner decision, see design). The `chmod 4755` on scripts goes too: Linux ignores it.
2. Images accept any UID that is in group 0 (`--user 1000:0`, `runAsGroup: 0`, or `group_add: ["0"]`).
3. Root-only steps are skipped when not root, with one clear line in the log.
4. Running as root stays as it is today.

## Impact

- Specs: `images` (new delta).
- Code: entrypoint, `web-do`, `web-chown`, `web-mkdir`, a few hooks, `php-envvars`, one build step for permissions.
- All images rebuild once.
- Breaking: none for root containers. Item 1 means non-root users can no longer switch users with `su-exec`.
