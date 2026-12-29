<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

# Tasks

Measure first on a quiet host, then one change at a time. Keep a change only if it moves the number.

- [x] Baseline for the cases in the target, median of 10.
- [x] 1. `docker-php-entrypoint` takes `CACHED_COMPOSER_BIN_DIR` from the env script, after dropping the cached value. `env-default` also honours `COMPOSER`.
- [x] 2. `pkg-add`: one pipe into `debug-echo -m`.
- [x] 3. `php-envvars`: settings are read by the commands that use them.
- [x] 4. `env-default`, `10-create-project`: default paths without Composer.
- [x] Measure again.
- [x] `tests/run.sh`.
- [ ] Build and compose tests of all images.

## Numbers

arm64, Docker Desktop, quiet host, median seconds. Stock local images, then overlays of the changed files, added one at a time.

| Case | Baseline | 1 | 1+2 | 1+2+3 | 1-4 |
|---|---|---|---|---|---|
| `php -r`, `php:8.4-cli` | 0.62 | 0.58 | 0.58 | 0.55 | 0.46 |
| phpfpm-nginx, first 200 | 0.81 | 0.78 | 0.76 | 0.74 | 0.64 |
| laravel, `docker start` again | 1.29 | 1.21 | 1.23 | 1.19 | 1.13 |
| laravel, new container, existing app | 1.47 | 1.38 | 1.38 | 1.34 | 1.24 |
| `pkg-add` with 2000 lines of apt output | 2.79 | 2.44 | 0.22 | 0.22 | 0.22 |
| `php_conf` then `fpm_conf` | 0.10 | 0.10 | 0.09 | 0.06 | 0.07 |

Generated PHP and FPM config, `php-envvars` output and the start log of phpfpm-nginx are identical before and after.

`PATH` of the command is identical in 13 of 14 project layouts (no `composer.json`, custom `bin-dir` and `vendor-dir`, `COMPOSER_BIN_DIR`, `COMPOSER_VENDOR_DIR`, `COMPOSER`, global config, custom `APP_PATH`). The differences:

- A broken `composer.json` no longer loses the global Composer `bin` folder.
- With `COMPOSER_BIN_DIR`, `COMPOSER_VENDOR_DIR` or a global `bin-dir`, a `docker exec` shell no longer also gets the default folder cached at build time.
