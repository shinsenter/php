<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Moving from another PHP image

## From the official `php` image

| With `php` | Here |
|---|---|
| `docker-php-ext-install`, plus the system libraries | `phpaddmod <name>` |
| Your own `php.ini` | `PHP_*` variables, for example `PHP_MEMORY_LIMIT=512M` |
| Your own Nginx or Apache | the `fpm-nginx` or `fpm-apache` tag |
| `/var/www/html` | the same |

```Dockerfile
# before
FROM php:8.6-fpm
RUN apt-get update && apt-get install -y libicu-dev && docker-php-ext-install intl

# after
FROM shinsenter/php:8.6-fpm-nginx
RUN phpaddmod intl
```

<!-- shot migrate-1: docs/images/migrate-official.png -->

## From `serversideup/php`

| There | Here |
|---|---|
| Ports 8080 and 8443 | ports 80 and 443 |
| Runs as `www-data` | starts as root by default (`APP_UID`, `APP_GID` change the ids), or as any uid with [`--user 1000:0`](../README.md#run-as-non-root) |
| `NGINX_WEBROOT`, `APACHE_DOCUMENT_ROOT` | `APP_PATH` and `DOCUMENT_ROOT` |
| `PHP_UPLOAD_MAX_FILE_SIZE` | `PHP_UPLOAD_MAX_FILESIZE` |
| `PHP_MEMORY_LIMIT`, `PHP_POST_MAX_SIZE` | the same names, with PHP's own defaults |
| `AUTORUN_ENABLED` with `AUTORUN_LARAVEL_MIGRATION` | `shinsenter/laravel`, where `LARAVEL_AUTO_MIGRATION` is on by default |
| Health check on `/healthcheck` | `/healthz` and `/readyz` on port 2020 |

Check the two differences that bite: the ports, and migrations running by default.

![Response of curl on port 80: HTTP 200 from nginx running PHP 8.6.1](images/migrate-serversideup.png)

Their settings are listed in [their reference](https://serversideup.net/open-source/docker-php/docs/reference/environment-variable-specification).

## From `webdevops/php-nginx`

| There | Here |
|---|---|
| Code in `/app` | `/var/www/html`, or set `APP_PATH=/app` |
| `WEB_DOCUMENT_ROOT=/app/public` | `APP_PATH=/app` and `DOCUMENT_ROOT=public` |
| User `application`, uid 1000 | set `APP_USER=application`, `APP_UID=1000`, `APP_GID=1000` |

Move PHP settings to `PHP_*` variables, one directive each.

![Response of curl with APP_PATH=/app and DOCUMENT_ROOT=public: HTTP 200, served from /app/public](images/migrate-webdevops.png)

## Upgrading from 6.x

Check these before you move to 7.1:

- `latest` is PHP 8.6. Use a `php8.5` tag to stay on 8.5.
- On PHP 8.6, unknown session IDs are rejected. A custom session handler needs `validateId()` and `create_sid()`.
- A wrong config stops the container with its error (exit code 1) on every start, where a server used to restart in a loop. This covers ini and pool files that PHP, PHP-FPM, Nginx, Apache, FrankenPHP or RoadRunner reject, a missing `.rr.yaml`, a pool socket in a missing folder, an `APP_UID` or `APP_GID` that is not a number, and a `PHP_MEMORY_LIMIT`, `PHP_ERROR_REPORTING` or `PHP_LISTEN_MODE` that PHP would read as 0.
- `PHP_LISTEN` takes a port, `host:port` or an absolute socket path. Anything else stops the container, so write a relative socket such as `php.sock` as `/run/php.sock`.
- `PHP_LISTEN=*:9000` now listens on all addresses. Use `127.0.0.1:9000` to stay local.
- RoadRunner stops the container when `server.command` names a program or PHP file that does not exist.
- With an ini file PHP cannot parse, the first boot no longer creates the project or runs Composer.
- Boot hooks run in this order: `first-run` or `rebooted`, `onboot`, `bootstrap`, `post-boot`, `application`, `server`, the config test when the servers start, `migration`, `onready`.
- A failing `migration` or `onready` script is logged with its name, and the container keeps running.
- Hook files run in name order in any case (`a` before `B`), the same on Debian and Alpine. Names starting with `~` run last.
- The `onexit` hook runs when the services stop, in the server images. It never ran in 6.x.
- The entrypoint looks only at the command: `php-fpm` or `php` as the command runs as before, and a command that only has them as arguments runs as it is.
- An empty `PHP_*` variable counts as not set, so PHP keeps its default.
- `/var/www/html` is mode 775, group `0`, no longer writable by every user. A root container still gives the project to `APP_USER:APP_GROUP` at start. Group `0` stays with `--user <uid>:0`, with `DISABLE_AUTORUN_FIX_OWNER_GROUP=1`, with no index file, and when the index file already belongs to `APP_USER:APP_GROUP`.
- `docker stop` takes seconds, not 25, when no request is running. Requests still get up to 25 s (`S6_SERVICES_GRACETIME`), then other processes get 3 s (`S6_KILL_GRACETIME`). Raise the latter (milliseconds) if your jobs need longer.
- FrankenPHP and RoadRunner images no longer expose ports 2019 and 6001. They listen on localhost only.
- Each container makes its own test certificate on its first start, so a client that pinned the image certificate fails. Mounted certificates are used as they are.
- `APP_ROOT` set in your `ENV` file is now kept.
- With `SYMFONY_AUTO_OPTIMIZE=1`, `cache:clear` runs before the auto migrations, not after. Before, new migrations could be missed in prod.
- `WORDPRESS_CRON=1` now also runs the due events with `--user <uid>:0`.
- Apache behind a proxy: set `TRUSTED_PROXIES`, for example `private`. Without it the app sees the proxy address and no HTTPS.
- RoadRunner serves static files from `DOCUMENT_ROOT` only.
- `su-exec` is no longer setuid. Use `docker exec -u root` when you need root.
- The Debian trixie and Ubuntu 26.04 images have no `systemd`, so `systemctl` and `journalctl` are gone.
- `shinsenter/dockerfile-x` has no shell and no `git`.
- InvoiceShelf images need PHP 8.4 or newer.
- The FPM access log line follows the default `access.format`, quotes and spaces included. Check your log parsers.
- With `ALLOW_RUNTIME_PHP_ENVVARS=1`, an `E_*` expression in `PHP_ERROR_REPORTING` is fixed at container start.
- The `onlive` hook runs only when `healthcheck` passes. Set `ONLIVE_WAIT_CODES` if your app answers with an error until it is set up.
- Cron jobs run in `/var/www/html` on Alpine too, and their output shows up in `docker logs`.
- `SSHD_SFTP_ONLY` users land in the folder above `APP_PATH` on Alpine too, as on Debian.

See the [changelog](../CHANGELOG.md) for the rest.
