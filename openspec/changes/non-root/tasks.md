<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

# Tasks

## 1. Developer

- [x] 1.1 Remove setuid from `su-exec` and the no-op `4755` on scripts; `web-do` runs directly when already the target user (decision 1)
- [x] 1.2 Group-0 permission step before the squash, also for derived images
- [x] 1.3 Entrypoint: replace the root check; non-root branch as in design
- [x] 1.4 `web-do`, `web-chown`, `web-mkdir`, hooks, `php-envvars`, server init hooks
- [x] 1.5 Cron and sshd services exit with a warning when not root
- [x] 1.6 Offline tests in `tests/run.sh` for the non-root branches of the utils
- [x] 1.7 README and `llms.txt`: how to run as non-root, and the limits

## 2. Checks on built images

Run for Debian and Alpine, and for PHP 8.6 and one end-of-life version.

| # | Case | Expect |
|---|---|---|
| 1 | Root, default settings, each server | same ownership, processes and logs as the current image |
| 2 | Root with `APP_UID=1000 APP_GID=1000 APP_USER=x` | as today |
| 3 | `--user 1000:0` for fpm-nginx, fpm-apache, frankenphp, roadrunner | http, https, `/readyz` 200 |
| 4 | `--user 33:0` and `--user 123456:0` | same |
| 5 | `--user 1000:1000 --group-add 0` | same |
| 6 | `--user 1000:1000` | exit with the group 0 hint |
| 7 | cli, fpm, rector as `1000:0` | `php`, `composer` run |
| 8 | wordpress, laravel, phpmyadmin as `1000:0`, empty volume | app is created and served |
| 9 | `no-new-privileges` + `cap-drop ALL` (+ `NET_BIND_SERVICE` for frankenphp) | served |
| 10 | Sysctl `ip_unprivileged_port_start=1024` | clear bind error |
| 11 | `ENABLE_CRONTAB=1`, `ENABLE_SSHD=1` non-root | warning, web still served |
| 12 | User switching as `www-data` | refused |
| 13 | `docker stop` | no slower than the root container |

## Result

All cases passed on 2026-12-30, arm64, PHP 8.6 on Debian and Alpine, and `fpm-apache` 7.0 on Debian. Case 8 used laravel, symfony, wordpress, phpmyadmin, nextcloud and kirby.

- Case 1: the only difference for root is `/var/www/html` in the Apache images, mode 775 instead of 755.
- Case 13: `docker stop` takes about 25 s with and without root, as in the current images.
- Drupal does not install with or without root (`KNOWN_ISSUES.md`).
- Not tested: amd64, arm/v7, Kubernetes.
