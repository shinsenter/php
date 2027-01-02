# Changelog

All notable changes to this project are documented in this file.


## [7.1.0] - Unreleased
- **Changed:** a wrong config stops the container with its error (exit code 1) on every start, instead of a server restarting in a loop. This covers ini and pool files that PHP, PHP-FPM, Nginx, Apache, FrankenPHP or RoadRunner reject, a pool socket in a missing folder, an `APP_UID` or `APP_GID` that is not a number, and a `PHP_MEMORY_LIMIT`, `PHP_ERROR_REPORTING` or `PHP_LISTEN_MODE` that PHP would read as 0. The error is printed once. Add checks of your own in `$APP_PATH/hooks/config-test/`.
- **Changed:** a failing `migration` or `onready` script is logged with its name, and the container keeps running.
- **Changed:** each container makes its own test certificate on its first start, as the one in the image is public. Mounted certificates are used as they are, and the DH parameters are the RFC 7919 `ffdhe2048` group.
- **Changed:** `/var/www/html` is no longer writable by every user: mode 775, for its owner and group `0`.
- **Changed:** `S6_KILL_GRACETIME` defaults to 3000 ms, so `docker stop` ends in 3 to 4 s with exit code 0, not after 10 s with 137.
- **Changed:** hook files run in name order in any case, and names starting with `~` run last. Hooks no longer use `run-parts`.
- **Changed:** the entrypoint looks only at the command, so a command that only has `php` or `php-fpm` as arguments runs as it is.
- **Changed:** an empty `PHP_*` variable counts as not set, as Compose passes `${X}` of an unset `X` as empty.
- **Changed:** the FrankenPHP and RoadRunner images no longer expose their admin ports 2019 and 6001, which listen on localhost only.
- The `onexit` hook runs when the services stop. Changing the app user's UID or GID changes only files that still have the old one, and nothing when the IDs stay.
- App images are built on the layers of their server image. Every app image is downloaded in full once.
- Add `org.shinsenter.deploy.*` image labels with the HTTP port, the health path and the app commands, for deploy tools.
- `PHP_LISTEN=*:9000` listens on all addresses, also on Alpine, and Nginx and Apache reach PHP-FPM at any `PHP_LISTEN`. Fix RoadRunner never turning healthy with `DEBUG=1`, and its sample `.rr.yaml` status address.
- Fix PHP and PHP-FPM settings lost on restart with `PHP_DISABLE_FUNCTIONS` or `PHP_OPEN_BASEDIR`, and the main pool lost with a pool file that names no `user`.
- Fix Apache: `REQUEST_SCHEME` is `https` behind a trusted TLS proxy, and `docker stop` works with `DEBUG=1`.
- Fix `SSHD_SFTP_ONLY` on Alpine, where the user could not reach the app.
- Fix the first boot copy from `/source/`: copied symlinks belong to the app user, a failed copy says so, and zip projects extract quietly.
- Fix the app user's `.profile` and `.bashrc`, which it could not read, and `APP_ROOT` from the `ENV` file, which `with-env` ignored.
- A `TZ` the system has no zone for now gives a warning, and a read-only filesystem a clear error.
- The upgrade notes list every change from 6.x in [Upgrading from 6.x](docs/migrating.md#upgrading-from-6x), and each Docker Hub page links its related images. Containers start faster, with fewer processes.

## [7.0.0] - 2027-01-01
- **Breaking:** `latest` is PHP 8.6, which rejects unknown session IDs. Some apps stay on 8.5 or 8.4.
- **Breaking:** Apache trusts `X-Forwarded-*` only from `TRUSTED_PROXIES` (#456), and RoadRunner serves static files from `DOCUMENT_ROOT` only.
- **Breaking:** `su-exec` is no longer setuid, the trixie and Ubuntu 26.04 images have no `systemd`, and InvoiceShelf needs PHP 8.4. The full list is in [Upgrading from 6.x](docs/migrating.md#upgrading-from-6x).
- Run any image as non-root with `--user <uid>:0` (#497) and on any port with `SERVER_HTTP_PORT` and `SERVER_HTTPS_PORT`.
- Web images answer `/healthz` and `/readyz` on port 2020, behind a load balancer or an orchestrator.
- Add `WAIT_FOR`, `WORKER_COMMAND`, the `healthcheck` and `app-info` commands, and the `shinsenter/rector` image.
- Security: images are rebuilt when the distribution fixes a HIGH or CRITICAL CVE, and PHP 7.0 to 7.2 get the fixes for CVE-2026-109618 and CVE-2026-109619.
- Security: RoadRunner no longer serves `.env` files, and on Alpine a line break in a setting can no longer run as a command after `reset_envvars`.
- Fix PHP settings that were lost or changed, and `error_reporting` at 0 with `ALLOW_RUNTIME_PHP_ENVVARS=1` (#495).
- Fix Nginx requests that waited for seconds, `fpm-apache` stopping on `rotatelogs` (#481), and WP-CLI on PHP older than 7.2.24.
- Cron behaves the same on Debian and Alpine, and `CRONTAB_MAILTO` mails job output.
- Images are about 9% smaller to pull, and containers start faster.


## [6.3.0] - 2026-11-21
- Add `linux/arm/v7` images. Fix the aarch64 s6-overlay binaries that were shipped in them (#478).
- Fix `fpm-apache` failing to start with `log_config_module` (#475, #479). Apache and Nginx are now always built from source, and `APACHE_VERSION=os` and `NGINX_VERSION=os` are refused.
- Skip PHP extensions that docker-php-extension-installer does not support, and builds whose official PHP image does not exist (#469). Add `mbstring`.
- `latest` stays on PHP 8.5. The 8.6 images lack `apcu`, `igbinary`, `msgpack`, `redis`, `sodium` and `yaml` for now, and `8.6-zts` is a tag of `cli`.
- The Nginx and Apache package records show the built version, so scanners stop reporting CVEs of the OS version.
- Use less runner time and bandwidth in the workflows.


## [6.2.0] - 2026-11-19
- Add PHP 8.6 and make it `latest`. Some apps stay on 8.5 or 8.4.
- Build Apache and Nginx from source, with HTTP/2 and brotli.
- Raise the keep-alive to 120 s (`NGINX_KEEPALIVE_TIMEOUT`, `APACHE_KEEPALIVE_TIMEOUT`).
- Add `TRUSTED_PROXIES=private` and a Traefik guide.
- Compress layers with zstd, sign images with cosign, report CVEs and size per publish.
- Add Craft CMS, Shopware, Tempest, Joomla, PrestaShop and Nextcloud images.
- Remove `vim-tiny` from Debian and fix a few build bugs.


## [6.1.0] - 2026-11-08
- Add `TRUSTED_PROXIES` for Nginx, Apache, FrankenPHP and RoadRunner. No proxy is trusted by default (#456).
- Fix sshd in Alpine accepting any long password for an account without one (#454). Password login stays off unless `SSHD_PASSWORD` is set.
- Add more Apache variables and Nginx fallbacks for old versions.
- Change the security headers: `Referrer-Policy` is `strict-origin-when-cross-origin`, Apache adds `X-Content-Type-Options`, Nginx drops `X-XSS-Protection` and `Permissions-Policy`. Hide arguments in exception traces (`PHP_ZEND_EXCEPTION_IGNORE_ARGS=1`).
- Faster responses: larger Opcache and realpath cache, and Nginx keeps PHP-FPM connections open.
- Debian images are 81 to 149 MB smaller, Alpine 10 to 13 MB. No `perl` unless needed, and BusyBox `vi` replaces `vim-tiny`.
- Raise the Go modules of `shinsenter/dockerfile-x` to clear HIGH CVEs.
- Fix config file cleanup and the Docker Hub README refresh.


## [6.0.0] - 2026-10-27
- Breaking: remove `APACHE_DOCUMENT_ROOT` and `NGINX_DOCUMENT_ROOT` (use `DOCUMENT_ROOT`) and `ENABLE_SSH` (use `ENABLE_SSHD`).
- Remove the sources of the unmaintained `zz-*` images. Published tags stay on Docker Hub but get no updates.
- Fix the startup ownership migration changing mounted files such as `/var/run/docker.sock` (#442).
- Fix variables that did not match the docs (`ENABLE_TUNING_FPM`, `ENABLE_SSHD`, `DEFAULT_USER`, `SMTP_FROM`). `custom-*.conf` in `/usr/local/etc/php-fpm.d/` loads last, and `PHP_PM*` wins over `ENABLE_TUNING_FPM`.
- Add `KNOWN_ISSUES.md`.


## [5.9.0] - 2026-10-25
- Add security backports for end-of-life PHP 7.3, 7.4, 8.0 and 8.1.
- Build the latest stable brotli and curl on Alpine when the package is outdated.
- Stop building `linux/386`, `linux/arm/v7`, `linux/ppc64le` and `linux/s390x`.
- Use the exec form for `ENTRYPOINT`.
- Fix Nginx and FrankenPHP builds.
- Skip building base images when `php_versions` is set.
- Stop maintaining Docker images for Slim, Laminas, Hypervel, and CakePHP 4 due to their inactive development.


## [5.8.0] - 2026-10-22
- Replace the daily build with a watcher that builds only the images that changed.
- Skip images that are already up to date.
- Remove the Actions build cache.
- Rebuild maintained versions when Composer is updated.
- Add PHP 8.2 to the maintained versions.


## [5.7.0] - 2026-07-17
- Remove cleanup of /usr/share/zoneinfo directory.
- Remove beta job from template-php.yml.
- Temporary workaround for installing igbinary.
- Fix composer's vendor directory path.
- Fix support s6-overlay 3.2.3.2 user-bundles.


## [5.6.0] - 2025-11-20

- Use [PHP 8.5](https://www.php.net/ChangeLog-8.php#PHP_8_5) for the latest tags.
- Introducing [Hooks](https://github.com/shinsenter/php?tab=readme-ov-file#hooks).
- Added Docker images for PHP versions [8.5](https://hub.docker.com/r/shinsenter/php/tags?name=8.5).
- Added Docker images for [Bagisto](http://hub.docker.com/r/shinsenter/bagisto).
- Added Docker images for [Flight framework](http://hub.docker.com/r/shinsenter/flightphp).
- Added Docker images for [Hypervel](http://hub.docker.com/r/shinsenter/hypervel).
- Added Docker images for [Matomo](http://hub.docker.com/r/shinsenter/matomo).
- [Beta] Enable the SSH server (sshd) via the `ENABLE_SSHD` environment variable.


## [5.5.0] - 2025-07-03

- Various minor improvements.


## [5.4.0] - 2024-11-21

- Use [PHP 8.4](https://www.php.net/ChangeLog-8.php#PHP_8_4) for the latest tags.
- Various minor improvements.


## [5.3.0] - 2024-08-20

- Only updating Docker images for maintained PHP versions to save resources on scheduled builds.
- Allow downloading the source code if the value of `$INITIAL_PROJECT` is a URL to a `*.zip` or `*.tar.gz` file.
- Added Docker images for [EspoCRM](http://hub.docker.com/r/shinsenter/espocrm), [Magento Open Source](http://hub.docker.com/r/shinsenter/magento).
- Added the `$SUPERVISOR_PHP_COMMAND` variable to allow a custom command that the container will use to serve your application.
- Added hooks, shell scripts that run on events such as a container start or a new project from Composer.
- Various minor improvements.


## [5.2.0] - 2024-08-10

- The Docker images with `-tidy` tags are no longer supported. Please switch to `-alpine` images.
- The workflow builds stable images and development images (`dev-` tags).
- Stopped maintaining the Crater, FuelPHP and PHPixie images, because their projects are inactive.


## [5.1.0] - 2024-08-01

The `$PHP_*` variables now take effect only when set before the container starts. To change PHP settings from a shell inside a running container, start it with `ALLOW_RUNTIME_PHP_ENVVARS=1`.

Other updates:
- Added Docker images for PHP versions [5.6](https://hub.docker.com/r/shinsenter/php/tags?name=5.6), [7.0](https://hub.docker.com/r/shinsenter/php/tags?name=7.0), and [8.4-rc](https://hub.docker.com/r/shinsenter/php/tags?name=8.4).
- Added Docker images for [RoadRunner](http://hub.docker.com/r/shinsenter/roadrunner).
- Added Docker images for [Bedrock](http://hub.docker.com/r/shinsenter/bedrock), [CakePHP 5](http://hub.docker.com/r/shinsenter/cakephp5) and [Spiral](http://hub.docker.com/r/shinsenter/spiral).
- Improved SSL configuration for FrankenPHP containers.
- Removed warning messages from Nginx related to the HTTP2 directive.
- Fixed read/write permission issues in container directories.
- Resolved bugs in WordPress containers.
- Updated descriptions for Docker images on Docker Hub.
- Updated greeting message content upon container startup.
- Enhanced GitHub actions for building Docker images.
- Various minor improvements.


## [5.0.3] - 2024-03-12

Added Sulu containers, updated descriptions for Docker Hub repositories.


## [5.0.2] - 2024-02-23

Tightened Apache directory permissions to deny access to dotfiles and system directories. This also fixes #59.


## [5.0.1] - 2024-02-16

Improved debug messages and variable names.


## [5.0.0] - 2024-02-15

Version 5 images are built directly from the [official PHP Docker images](https://hub.docker.com/_/php). Tags and docs: https://hub.docker.com/r/shinsenter/php
> The `-alpine` and `-tidy` tags are small Alpine-based images.

The images are rebuilt daily with the latest PHP, OS and tooling. Stable version tags for production live in a separate repo: https://hub.docker.com/r/shinsenter/php-archives/tags

Images before v5.x have `-deprecated` tags and get no updates: https://hub.docker.com/r/shinsenter/php/tags?name=-deprecated

<!--
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
-->


## Contributing

If these images help you, you can donate via [PayPal](https://www.paypal.me/shinsenter) or open an issue on [GitHub](https://code.shin.company/php/issues/new).


## License

This project is licensed under the terms of the [GNU General Public License v3.0](https://code.shin.company/php/blob/main/LICENSE).

If you use or build on any of its ideas, please credit the author.

---

From Vietnam 🇻🇳 with love.
