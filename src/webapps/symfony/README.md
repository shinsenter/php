# shinsenter/symfony

🎼 (PHP) Symfony project ready in one command.

_Production-ready PHP. Pull, code, ship - no Dockerfile homework._

[![Sponsor on GitHub](https://img.shields.io/badge/Sponsor_on_GitHub-%E2%9D%A4-ea4aaa?style=flat&logo=githubsponsors&logoColor=white)](https://github.com/sponsors/shinsenter) [![Donate with PayPal](https://img.shields.io/badge/Donate_with-PayPal-0070ba?style=flat&logo=paypal&logoColor=white)](https://www.paypal.me/shinsenter) [![Docker pulls](https://img.shields.io/docker/pulls/shinsenter/symfony?logo=docker&logoColor=white)](https://hub.docker.com/r/shinsenter/symfony) [![Image size](https://img.shields.io/docker/image-size/shinsenter/symfony/latest?label=image%20size)](https://hub.docker.com/r/shinsenter/symfony/tags) [![GitHub stars](https://img.shields.io/github/stars/shinsenter/php?style=flat&logo=github)](https://code.shin.company/php) [![License](https://img.shields.io/github/license/shinsenter/php)](https://code.shin.company/php/blob/main/LICENSE)

- Docker Hub: https://hub.docker.com/r/shinsenter/symfony
- GitHub Packages: https://code.shin.company/php/pkgs/container/symfony
- Main documentation (all environment variables, PHP extensions, hooks, cron): [shinsenter/php](https://hub.docker.com/r/shinsenter/php)
- Other pre-built images for popular PHP apps and frameworks: https://hub.docker.com/u/shinsenter
- For AI agents: [llms.txt](https://raw.githubusercontent.com/shinsenter/php/main/llms.txt)

Built on [shinsenter/phpfpm-apache](https://hub.docker.com/r/shinsenter/phpfpm-apache) (Apache, PHP-FPM, Composer). For settings shared by all images, see [shinsenter/php](https://hub.docker.com/r/shinsenter/php).


## Quick start

New project: mount an empty folder. On first start the container downloads Symfony into it (`composer create-project symfony/skeleton`). Watch progress with `docker logs -f <container>`.

```shell
mkdir symfony
docker run -p 80:80 -p 443:443 -p 443:443/udp \
    -v ./symfony:/var/www/html \
    shinsenter/symfony:latest
```

Existing project: mount your code the same way. Changes on the host show up in the container at once.

Compose:

```yaml
services:
  web:
    image: shinsenter/symfony:latest
    ports: ["80:80", "443:443", "443:443/udp"]
    volumes:
      - ./symfony:/var/www/html
```

The image has no database. Run one as a separate service and pass its address to the app through the app's own settings.


## What is inside

| Item | Value |
|---|---|
| Base image | [shinsenter/phpfpm-apache](https://hub.docker.com/r/shinsenter/phpfpm-apache) |
| Web server | Apache |
| Document root | `public` |
| New project source | `composer create-project symfony/skeleton` |


## Common settings

Set PHP and container options with environment variables, for example `PHP_MEMORY_LIMIT=512M`, `TZ=Asia/Tokyo`, `APP_UID=1000` or `ENABLE_CRONTAB=1`. The [shinsenter/php](https://hub.docker.com/r/shinsenter/php) page lists them all and covers extensions, hooks and cron jobs.


## Deploy tasks

Both are off by default, so an existing setup does not change. Turned on, they run at every start, the cache first, so that the migrations read the current config.

| Variable | What it runs |
|---|---|
| `SYMFONY_AUTO_OPTIMIZE=1` | `cache:clear` for the current `APP_ENV`, which also warms the cache, with `SYMFONY_AUTO_OPTIMIZE_OPTIONS` |
| `SYMFONY_AUTO_MIGRATION=1` | `doctrine:migrations:migrate`, with `SYMFONY_AUTO_MIGRATION_OPTIONS` |

Run a Messenger consumer with `WORKER_COMMAND="php bin/console messenger:consume async"`, and wait for the database with `WAIT_FOR=db:3306`.


## HTTPS

A self-signed certificate for local tests is built in. In production, mount your own files over `/etc/ssl/site/server.crt` and `/etc/ssl/site/server.key`.


## Extend the image

```Dockerfile
FROM shinsenter/symfony:latest

# Your own steps, for example:
ADD --chown=$APP_USER:$APP_GROUP ./symfony/ /var/www/html/
```


## Image tags and platforms

[All tags](https://hub.docker.com/r/shinsenter/symfony/tags) come in Debian and Alpine. They are rebuilt when PHP, the base OS or Composer publish an update, so for production copy a tag to your own registry.

Tags start at PHP 7.2. Existing projects were tested with Symfony 2.8 (`php7.2`), 3.4 (`php7.4`) and 5.4 (`php7.2` and `php8.0`). For 2.8 and 3.4, the image serves `web/` when there is no `public/`. Projects with `app/console` work too. A new project gets Symfony 5.4 up to `php8.0`.


## Related images

- [shinsenter/phpfpm-apache](https://hub.docker.com/r/shinsenter/phpfpm-apache)
- [shinsenter/php](https://hub.docker.com/r/shinsenter/php)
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
