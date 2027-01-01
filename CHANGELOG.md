# Changelog

All notable changes to this project are documented in this file.


## [7.0.0] - 2027-01-01
- Security: on Alpine images, after `reset_envvars`, the text after a line break in a setting such as `PHP_USER_DIR` ran as a shell command. It is now kept as part of the value.
- Containers with `ALLOW_RUNTIME_PHP_ENVVARS=1` start about a second faster.
- Fix Nginx images leaving requests to wait for seconds: idle FastCGI connections held every PHP-FPM child.
- Fix Nginx images not starting when `PHP_LISTEN` is a TCP address such as `127.0.0.1:9000`.
- Fix Composer failing at first boot with `Failed to set memory limit to 0 bytes` when `ALLOW_RUNTIME_PHP_ENVVARS=1`, which left a new project without `vendor/`.
- Fix `ALLOW_RUNTIME_PHP_ENVVARS=1` setting `error_reporting` to 0, which hid every PHP error, when `PHP_ERROR_REPORTING` uses `E_*` constants as the default does. Such an expression is now fixed at container start; a number can still be changed at runtime. (#495)
- Fix values with a quote or a backslash being lost or altered when the PHP settings are rewritten.
- Fix settings with `ALLOW_RUNTIME_PHP_ENVVARS=0`: a value with a character such as `(`, `&`, `;` or `^` is now quoted, so PHP no longer drops the whole generated file or cuts the value. `session.save_path` keeps its `;` part, and the default FPM `access.format` keeps its quotes and spaces, which changes the access log line. Fix `session.cookie_samesite=None` being lost. (#495)
- A rate limit or server error from a version lookup is no longer cached, so it cannot cause needless image rebuilds.
- `mail()` without a `From` header and without `SMTP_FROM` sends as `user@hostname` instead of failing.
- `APP_GROUP` also applies to cron when it names an existing group, such as `daemon`.
- The default RoadRunner `.rr.yaml` sets `APP_RUNNING_IN_CONSOLE=false` for web workers, so Laravel does not treat a request as a console run.
- **Breaking:** Security: Apache images no longer trust `X-Forwarded-For` and `X-Forwarded-Proto` from any client while `TRUSTED_PROXIES` is empty (#456). Behind a proxy, set `TRUSTED_PROXIES`.
- Fix `TRUSTED_PROXIES` on Apache with a proxy or clients on private addresses, and on FrankenPHP, where PHP saw neither the client address nor HTTPS. RoadRunner does not apply it: set trusted proxies in your framework. FrankenPHP now reads `X-Forwarded-For` from the right, so a client cannot forge its address.
- Fix RoadRunner not starting when `TRUSTED_PROXIES` has an address without a prefix length, such as `10.1.2.3`.
- A container built `FROM` a web image and run as non-root no longer prints `/tmp/hooks: Permission denied`.
- Security: RoadRunner images no longer serve `.env` files. A project with its own `.rr.yaml` keeps its `http.static.forbid` list: add `.env` and its variants there.
- **Breaking:** Security: RoadRunner serves static files from `DOCUMENT_ROOT`, not the whole application folder, and no longer serves `.htpasswd`, `.npmrc` or `.git-credentials`. A `http.static.dir` of your own is kept.
- Security: `shinsenter/dockerfile-x` is built with patched Go and Node modules to clear known CVEs, and its CLI is packed with Node 26 instead of end-of-life Node 18.
- Fix a new `mautic` project failing to install: Composer security blocking is off in that image, so check with `composer audit`.
- Debian images no longer pass `--allow-unauthenticated` to `apt-get`.
- Rebuild and publish an image when only its tag list or the mode of a file changes.
- Security: `download` and the build helpers check TLS certificates. `INITIAL_PROJECT` URLs behave as before. If your own scripts call `download` on a self-signed host, set `CURL_OPTIONS=--insecure`.
- Add `download --tag <owner/repo>` and `download --asset <owner/repo> <regex>` to find the latest GitHub release without the API.
- Clearer messages for non-root users: a read-only filesystem is no longer reported as a missing group, and a uid with no passwd entry no longer prints "no such user".
- PHP 8.2 moves to the outdated versions, as its security support ends on 2026-12-31. Its tags are rebuilt only when the official `php:8.2` image changes.
- **Breaking:** PHP 8.6 turns `session.use_strict_mode` on: unknown session IDs are rejected. A custom session handler needs `validateId()` and `create_sid()`, or set the option back to `0`.
- Add `WAIT_FOR=db:3306`: wait for other services before migrations and autorun scripts. URLs and socket paths work too.
- Add `SERVER_HTTP_PORT` and `SERVER_HTTPS_PORT` to change the listening ports of web images, so non-root containers can use ports above 1024. The defaults stay 80 and 443.
- Rebuild images, base OS images included, when Debian, Ubuntu or Alpine releases a fix for a HIGH or CRITICAL CVE. Set the repository variable `CVE_REBUILD=off` to turn it off.
- Fix: a base OS image that was the only stale one was never rebuilt, and the same build started every hour.
- Add `WORKER_COMMAND`: keep one extra process, such as a queue consumer, running next to the web server.
- Symfony: `SYMFONY_AUTO_MIGRATION=1` and `SYMFONY_AUTO_OPTIMIZE=1` run migrations and `cache:clear` at start.
- Add a `healthcheck` command: `test: ["CMD", "healthcheck"]` works on every web and `fpm` image.
- The `onlive` hook runs only when `healthcheck` passes within 60 seconds, not on any answer such as a 404.
- Cron jobs run in `$CRONTAB_HOME` and log to `docker logs` on both Debian and Alpine, and `CRONTAB_TZ` now takes effect.
- `/usr/sbin/sendmail` sends through the `SMTP_*` settings on Debian and Alpine, like PHP `mail()`.
- Debian images have `ip`, `nc`, `netstat`, `nslookup`, `ping` and `wget` from BusyBox, like Alpine.
- `phpaddmod vendor/package` falls back to PIE for extensions the installer does not know.
- Add `app-info`: print the PHP version, modules, services, document root and health URL.
- Run WP-Cron from system cron in the WordPress image with `WORDPRESS_CRON=1` (root only).
- Symfony images start at PHP 7.2, where a new project up to PHP 8.0 is Symfony 5.4, and `console` also finds `app/console` in older projects.
- Symfony images serve `web/` when a project has no `public/` folder. `DOCUMENT_ROOT_FALLBACK=` turns it off.
- A new WordPress install below PHP 7.4 gets the newest release that supports that PHP.
- Laravel images start at PHP 5.6 to run existing older projects. Tags below PHP 8.0 no longer install a new app.
- Laravel start tasks and the queue worker skip or adapt what an old release does not have.
- Fix `phpaddmod` failing to add bundled modules on PHP 7.1.
- Kirby and Sulu images start at PHP 8.2.
- When Composer refuses to update a new project because of security advisories, its `composer.lock` is installed instead, so `bagisto`, `coolify`, `drupal`, `matomo` and `phpmyadmin` start again; check them with `composer audit`.
- Add the `sockets` extension to the Coolify image.
- Run any image as non-root with `--user <uid>:0`. Root stays the default. Cron, SSH and package installs still need root.
- **Breaking:** Security: `su-exec` is no longer setuid. Non-root users cannot switch users with it, and `web-do` and the app commands run as the current user. Use `docker exec -u root` when you need root.
- Add `shinsenter/rector`: upgrade a mounted PHP project to a newer PHP with Rector, in one step. Run it with `-it` to pick the versions and preview the changes.
- Fix images built but not published when a run had over 1000 artifacts.
- Compress image layers with zstd level 11: about 9% smaller to pull in a local test.
- Fix `rotatelogs` missing from the Apache images (#481).
- Fix `phpaddmod` failing to add bundled modules on PHP 5.6 and 7.0: the PHP source now comes from `www.php.net`.
- **Breaking:** Remove `git` from `shinsenter/dockerfile-x`. Includes from a `git+` URL no longer work.
- Backport the CVE-2026-109618 and CVE-2026-109619 fixes to PHP 7.2, 7.1 and 7.0. PHP 5.6 is still unpatched.
- Fix the backport rebuild for PHP 7.2 and older.
- Drop the Nginx brotli config when Nginx is built without brotli.
- **Breaking:** Remove `systemd` from the Debian trixie and Ubuntu 26.04 images. A Dockerfile that runs `systemctl` or `journalctl` there fails.
- **Breaking:** `shinsenter/dockerfile-x` is now a `scratch` image with no shell. `# syntax=` works as before.
- **Breaking:** `latest` moves to PHP 8.6. The 8.6 images get `zip`, `redis`, `apcu`, `igbinary`, `msgpack`, `uuid` and `yaml`. Bedrock, CodeIgniter, Coolify, Craft CMS, Drupal, EspoCRM, Hyperf, InvoiceShelf, Joomla, Magento, Mautic, Nextcloud, PrestaShop, Shopware, Tempest, WordPress and Yii stay on 8.5, and Bagisto on 8.4, until they or their dependencies accept 8.6.
- **Breaking:** InvoiceShelf images need PHP 8.4 or newer. The 8.2 and 8.3 tags are no longer built: InvoiceShelf does not run on them.
- `phpaddmod` reports the modules it cannot install and still installs the others. A failed IPE list download now fails the image build.
- RoadRunner images answer `/healthz` and `/readyz` like the other web images, and `HEALTH_CHECK_URL` points to `/healthz`. The `?plugin=http` URLs still work.
- Laravel containers no longer log an error when `public/storage` is already linked.
- Fix Laravel auto migration doing nothing on a new database when the cache store is the database.
- Fix `/readyz` answering 403 in the Apache images.
- Add `LARAVEL_AUTO_OPTIMIZE` (default `0`): run `artisan optimize` at every start of the Laravel images.
- Containers start faster: Composer and PHP boot fewer times, and package installs no longer run three processes per log line.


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
