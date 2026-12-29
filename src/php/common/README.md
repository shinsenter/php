<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Shared fragments

This folder is not an image. It holds Dockerfile fragments and files that the images in [`src/php`](../README.md) pull in with `INCLUDE ./common/<group>/<name>`.

## Fragments

| Fragment | What it does | Included by |
|---|---|---|
| `os/os-common.dockerfile` | Base system: utils, hooks, patches, user and group, entrypoint | `base-os`, `base-php`, `base-s6` |
| `os/os-crontab.dockerfile` | Cron | `base-os`, `base-php`, `base-s6` |
| `os/os-s6-overlay.dockerfile` | s6-overlay, the process supervisor | `base-os`, `base-s6`, `with-apache`, `with-f8p`, `with-nginx`, `with-roadrunner` |
| `php/php-backports.dockerfile` | Security fixes for end-of-life PHP | `base-php` |
| `php/php-extensions.dockerfile` | PHP extensions and Composer | `base-php` |
| `php/php-ini-directives.dockerfile` | PHP and FPM settings | `base-php` |
| `web/web-shutdown-delay.dockerfile` | Waits before the web server stops | `with-apache`, `with-f8p`, `with-nginx`, `with-roadrunner` |

The `with-*` images build `FROM` the `base-php` image, so they also have what `base-php` includes.

## Files

| Path | What is in it |
|---|---|
| `os/rootfs/` | Copied to `/` of the image |
| `os/rootfs/usr/local/utils/` | Commands of the images (`env-default`, `web-do`, `ownership`, ...) |
| `os/rootfs/etc/hooks/` | Scripts that run at build and at container start, one folder per hook name |
| `os/patches/` | Distribution fixes, mounted during the build |
| `os/docker-php-entrypoint` | The entrypoint |
| `php/shell-php/` | PHP commands (`phpaddmod`, `phpdelmod`, `php-envvars`) |

A web server keeps its own `rootfs/` in its `with-*` folder.

## Add or change a fragment

1. Name it `<group>/<prefix>-<name>.dockerfile` and keep the author header.
2. Paths in `COPY`, `ADD` and `--mount` start at `src/php`, for example `./common/os/rootfs/`.
3. `INCLUDE` it in every image that needs it. `base-os` and `base-s6` must include the same fragments: `base-s6` builds the OS stage of `base-os` again, and `tests/run.sh` checks the two lists.
4. Run `tests/run.sh`.

A change here rebuilds published images. Which ones depends on the file: see the [build fingerprint spec](../../../openspec/specs/build-fingerprint/spec.md). Markdown files, this one included, do not count.

Code style and repository rules are in [AGENTS.md](../../../AGENTS.md).
