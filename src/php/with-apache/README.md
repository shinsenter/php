# shinsenter/phpfpm-apache

🪶 (PHP) PHP-FPM + Apache, production-ready with HTTPS out of the box.

_Production-ready PHP. Pull, code, ship - no Dockerfile homework._

[![Sponsor on GitHub](https://img.shields.io/badge/Sponsor_on_GitHub-%E2%9D%A4-ea4aaa?style=flat&logo=githubsponsors&logoColor=white)](https://github.com/sponsors/shinsenter) [![Donate with PayPal](https://img.shields.io/badge/Donate_with-PayPal-0070ba?style=flat&logo=paypal&logoColor=white)](https://www.paypal.me/shinsenter) [![Docker pulls](https://img.shields.io/docker/pulls/shinsenter/phpfpm-apache?logo=docker&logoColor=white)](https://hub.docker.com/r/shinsenter/phpfpm-apache) [![Image size](https://img.shields.io/docker/image-size/shinsenter/phpfpm-apache/latest?label=image%20size)](https://hub.docker.com/r/shinsenter/phpfpm-apache/tags) [![GitHub stars](https://img.shields.io/github/stars/shinsenter/php?style=flat&logo=github)](https://code.shin.company/php) [![License](https://img.shields.io/github/license/shinsenter/php)](https://code.shin.company/php/blob/main/LICENSE)

- Docker Hub: https://hub.docker.com/r/shinsenter/phpfpm-apache
- GitHub Packages: https://code.shin.company/php/pkgs/container/phpfpm-apache
- Main documentation (all environment variables, PHP extensions, hooks, cron): [shinsenter/php](https://hub.docker.com/r/shinsenter/php)
- Other pre-built images for popular PHP apps and frameworks: https://hub.docker.com/u/shinsenter
- For AI agents: [llms.txt](https://raw.githubusercontent.com/shinsenter/php/main/llms.txt)


## Quick start

```shell
docker run -p 80:80 -p 443:443 -p 443:443/udp \
    -v ./myproject:/var/www/html \
    shinsenter/phpfpm-apache:latest
```

Open http://localhost (or https://localhost with the test certificate). Your code lives in `/var/www/html`. If you mount an empty folder, the container can create a project for you: set `INITIAL_PROJECT`, for example `-e INITIAL_PROJECT=laravel/laravel`.

The images include the latest [Composer](https://getcomposer.org). PHP settings change through `PHP_*` environment variables, so you do not need to rebuild the image.

Need a specific PHP version? See the tags on [Docker Hub](https://hub.docker.com/r/shinsenter/phpfpm-apache/tags). For a plain PHP image without Apache, see [shinsenter/php](https://hub.docker.com/r/shinsenter/php).


## Common settings

Pass them with `-e NAME=value` or in `environment:` of your compose file.

| Variable | What it does | Default |
|---|---|---|
| `APP_PATH` | Application directory inside the container | `/var/www/html` |
| `DOCUMENT_ROOT` | Folder inside `APP_PATH` that the web server serves | project root |
| `APP_USER`, `APP_GROUP`, `APP_UID`, `APP_GID` | Run as another user and group | `www-data` |
| `TZ` | Container timezone, for example `Asia/Tokyo` | `UTC` |
| `DEBUG` | `1` prints verbose logs, including which hooks run | not set |
| `ENABLE_CRONTAB`, `CRONTAB_SETTINGS` | Turn on cron and define jobs, for example `* * * * * php -f /var/www/html/cron.php` | not set |
| `PHP_*` | Any php.ini setting, for example `PHP_MEMORY_LIMIT=512M`, `PHP_UPLOAD_MAX_FILESIZE=100M`. Run `php-envvars` in the container to list them. | image defaults |
| `ENABLE_TUNING_FPM` | `1` sets PHP-FPM `pm.*` values from the CPU limit of the container | not set |
| `ENABLE_TUNING_MPM` | `1` sets Apache MPM values from the CPU and memory limits | not set |

The full list (cron, SSH, autorun switches) is in the [shinsenter/php](https://hub.docker.com/r/shinsenter/php) documentation.


## HTTPS

Each container makes its own self-signed certificate for local tests:

- `/etc/ssl/site/server.crt`
- `/etc/ssl/site/server.key`

For production, replace both files with your own, by mounting them:

```yaml
services:
  web:
    image: shinsenter/phpfpm-apache:latest
    volumes:
      - ./myproject:/var/www/html
      - ./my_domain.crt:/etc/ssl/site/server.crt
      - ./my_domain.key:/etc/ssl/site/server.key
```

or by copying them in your own Dockerfile:

```Dockerfile
FROM shinsenter/phpfpm-apache:latest
COPY my_domain.crt /etc/ssl/site/server.crt
COPY my_domain.key /etc/ssl/site/server.key
```


## Customize Apache

Mount or copy your `*.conf` files into `/etc/apache2/custom.d/`. They are loaded into Apache's default virtual host.

```shell
docker run -p 80:80 -p 443:443 -p 443:443/udp \
    -v ./myproject:/var/www/html \
    -v ./my-site.conf:/etc/apache2/custom.d/my-site.conf:ro \
    shinsenter/phpfpm-apache:latest
```

> ⚠️ This folder already holds common config files. Mount single files into it. Do not replace the whole folder.


## Extend the image

```Dockerfile
FROM shinsenter/phpfpm-apache:latest

# Your own steps, for example:
ADD --chown=$APP_USER:$APP_GROUP ./myproject/ /var/www/html/
```

Adding PHP extensions, hooks, autorun scripts and cron jobs are covered in [shinsenter/php](https://hub.docker.com/r/shinsenter/php).


## Image tags and platforms

- All tags and platforms: [Docker Hub](https://hub.docker.com/r/shinsenter/phpfpm-apache/tags). Debian and Alpine variants are available.
- Images are rebuilt when PHP, the base OS or Composer publish an update, so a tag can change over time. For production, pin your own copy:

```shell
docker pull shinsenter/phpfpm-apache:latest
docker tag  shinsenter/phpfpm-apache:latest your-repo/phpfpm-apache:stable
docker push your-repo/phpfpm-apache:stable
```


## Related images

- [shinsenter/php](https://hub.docker.com/r/shinsenter/php)
- [shinsenter/phpfpm-nginx](https://hub.docker.com/r/shinsenter/phpfpm-nginx)
- [shinsenter/frankenphp](https://hub.docker.com/r/shinsenter/frankenphp)
- [shinsenter/roadrunner](https://hub.docker.com/r/shinsenter/roadrunner)
- [shinsenter/rector](https://hub.docker.com/r/shinsenter/rector)


## Support the project

Keeping these images rebuilt for every PHP release takes ongoing work. If they save you time, please consider a donation to keep them going. Thank you! ❤️

[![Sponsor on GitHub](https://img.shields.io/badge/Sponsor_on_GitHub-%E2%9D%A4-ea4aaa?style=flat&logo=githubsponsors&logoColor=white)](https://github.com/sponsors/shinsenter) [![Donate with PayPal](https://img.shields.io/badge/Donate_with-PayPal-0070ba?style=flat&logo=paypal&logoColor=white)](https://www.paypal.me/shinsenter)

Reporting a bug, sharing the project or giving it a star on [GitHub](https://code.shin.company/php) also helps.


## Issues and license

- Questions and bugs: [GitHub issues](https://code.shin.company/php/issues/new).
- Licensed under the [GNU General Public License v3.0 or later](https://code.shin.company/php/blob/main/LICENSE). If you reuse ideas from this project, please give credit.

---

From Vietnam 🇻🇳 with love.
