<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

# Faster container start for every image

## Measured

Local images, arm64, Docker Desktop. Median seconds.

| Family | Case | s |
|---|---|---|
| `php` cli and fpm | `php -r` without and with the entrypoint | 0.20, 0.62 to 0.85 |
| `php` fpm | ready for connections | 0.8 |
| nginx, apache, frankenphp | first 200 | 0.8 to 1.0 |
| roadrunner | first 200 on a new container without a volume | 3.1, up to 5.4 |
| apps (`laravel`) | existing project | 1.4 |
| apps (`laravel`) | first start on an empty volume | 39 to 52 |

A second job ran on the host during the measurement, so differences under 0.2 s are noise until measured again on a quiet host.

## Target

Median of 10 on a quiet host: `php -r` through the entrypoint of `php:8.4-cli` from 0.62 s to 0.45 s, first 200 of `phpfpm-nginx` and second start of an app image at least 0.15 s lower, installing packages at first start about 2 s lower. `PATH`, the generated config files, the log output and the hook order do not change.

## Shared layers, by gain over risk

| # | Change | Images | Gain | Risk |
|---|---|---|---|---|
| 1 | The entrypoint takes `CACHED_COMPOSER_BIN_DIR` from the env script instead of asking Composer again (4 boots become 2) | every image with Composer | about 0.15 s per start | low |
| 2 | `pkg-add` sends its output through one pipe, not one `echo`, `grep` and `debug-echo` per line | every image, build and start | not reproduced in review | low |
| 3 | `php-envvars` reads the settings only when a command needs them, so `php_conf` and `fpm_conf` just print a path | every FPM image | two or three runs of 30 to 50 ms | low |
| 4 | Without `composer.json` and without a global Composer config, use the default paths without booting Composer | cli, fpm, servers and apps | about 0.2 s | medium: custom `bin-dir` or `vendor-dir` |

## By family

| Family | Own cost | Proposal |
|---|---|---|
| base-os, base-s6 | entrypoint and s6 only | covered by 1 and 4 |
| cli, fpm, zts | the 0.4 s the entrypoint adds | 1, 3, 4 |
| nginx, apache, frankenphp | config hooks and the server start, nothing large | leave as is |
| roadrunner | `composer update` for the sample project on each new container | owner decision |
| apps, existing project | Composer paths, then the framework's own boots | covered by 1 and 4 |
| apps, first start | downloads: npm packages from apt (about 20 s on Laravel), `npm install`, `composer update` | 2, owner decision for npm |

## Left as is

- The `artisan` boot that only checks for `--isolated` (about 80 ms): reading the framework source instead is not worth depending on its layout.
- The ownership check (22 ms on 14k files), the scheduler and FPM tuning.
- The greeting: `DISABLE_GREETING=1` already turns it off.
- `create-project` on first start: baking the apps in grows the images and freezes their versions.

## Owner decisions

- Bake `nodejs` and `npm` into the app images that need them. Saves about 20 s on first start, but the images get much bigger.
- Bake the `vendor/` of the RoadRunner sample project. Faster start, older packages until the next rebuild.
- `docker stop` takes 3.2 s on Laravel. Not traced yet. Worth a look before changing any stop timeout.
