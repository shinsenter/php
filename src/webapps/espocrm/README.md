# shinsenter/espocrm

🤝 (PHP) EspoCRM with cron preconfigured, ready in one command.

_Production-ready PHP. Pull, code, ship - no Dockerfile homework._

[![Sponsor on GitHub](https://img.shields.io/badge/Sponsor_on_GitHub-%E2%9D%A4-ea4aaa?style=flat&logo=githubsponsors&logoColor=white)](https://github.com/sponsors/shinsenter) [![Donate with PayPal](https://img.shields.io/badge/Donate_with-PayPal-0070ba?style=flat&logo=paypal&logoColor=white)](https://www.paypal.me/shinsenter) [![Docker pulls](https://img.shields.io/docker/pulls/shinsenter/espocrm?logo=docker&logoColor=white)](https://hub.docker.com/r/shinsenter/espocrm) [![Image size](https://img.shields.io/docker/image-size/shinsenter/espocrm/latest?label=image%20size)](https://hub.docker.com/r/shinsenter/espocrm/tags) [![GitHub stars](https://img.shields.io/github/stars/shinsenter/php?style=flat&logo=github)](https://code.shin.company/php) [![License](https://img.shields.io/github/license/shinsenter/php)](https://code.shin.company/php/blob/main/LICENSE)

[![EspoCRM logo](https://avatars.githubusercontent.com/u/6860351?s=96&v=4)](https://www.espocrm.com)

- Docker Hub: https://hub.docker.com/r/shinsenter/espocrm
- GitHub Packages: https://code.shin.company/php/pkgs/container/espocrm
- Main documentation (all environment variables, PHP extensions, hooks, cron): [shinsenter/php](https://hub.docker.com/r/shinsenter/php)
- Other pre-built images for popular PHP apps and frameworks: https://hub.docker.com/u/shinsenter
- For AI agents: [llms.txt](https://raw.githubusercontent.com/shinsenter/php/main/llms.txt)

Built on [shinsenter/phpfpm-apache](https://hub.docker.com/r/shinsenter/phpfpm-apache) (Apache, PHP-FPM, Composer). For settings shared by all images, see [shinsenter/php](https://hub.docker.com/r/shinsenter/php).


## Quick start

New project: mount an empty folder. On first start the container downloads EspoCRM into it (latest release zip of [espocrm/espocrm](https://github.com/espocrm/espocrm)). Watch progress with `docker logs -f <container>`.

```shell
mkdir espocrm
docker run -p 80:80 -p 443:443 -p 443:443/udp \
    -v ./espocrm:/var/www/html \
    shinsenter/espocrm:latest
```

Existing project: mount your code the same way. Changes on the host show up in the container at once.

Compose:

```yaml
services:
  web:
    image: shinsenter/espocrm:latest
    ports: ["80:80", "443:443", "443:443/udp"]
    volumes:
      - ./espocrm:/var/www/html
```

EspoCRM needs a database. Add MariaDB to the Compose file, then enter these in the installer: host `db`, database and user `app`, password `secret`.

```yaml
  db:
    image: mariadb:11
    environment:
      MARIADB_ROOT_PASSWORD: secret
      MARIADB_DATABASE: app
      MARIADB_USER: app
      MARIADB_PASSWORD: secret
    volumes:
      - db:/var/lib/mysql

volumes:
  db:
```


## What is inside

| Item | Value |
|---|---|
| Base image | [shinsenter/phpfpm-apache](https://hub.docker.com/r/shinsenter/phpfpm-apache) |
| Web server | Apache |
| Document root | `public` |
| New project source | latest release zip of [espocrm/espocrm](https://github.com/espocrm/espocrm) |

Defaults this image sets (you can override each with `-e`):

| Variable | Default |
|---|---|
| `ENABLE_CRONTAB` | `1` |
| `CRONTAB_SETTINGS` | `* * * * * php -f "$(app-path)"/cron.php` |
| `ESPOCRM_CONFIG_USE_WEB_SOCKET` | `0` |
| `PHP_MAX_EXECUTION_TIME`, `PHP_MAX_INPUT_TIME` | `180` |
| `PHP_MEMORY_LIMIT` | `256M` |
| `PHP_POST_MAX_SIZE`, `PHP_UPLOAD_MAX_FILESIZE` | `50M` |

> With more than one replica, each one runs the cron job. Set `ENABLE_CRONTAB=0` on all but one.


## Common settings

Set PHP and container options with environment variables, for example `PHP_MEMORY_LIMIT=512M`, `TZ=Asia/Tokyo`, `APP_UID=1000` or `ENABLE_CRONTAB=1`. The [shinsenter/php](https://hub.docker.com/r/shinsenter/php) page lists them all and covers extensions, hooks and cron jobs.


## HTTPS

A self-signed certificate for local tests is built in. In production, mount your own files over `/etc/ssl/site/server.crt` and `/etc/ssl/site/server.key`.


## Extend the image

```Dockerfile
FROM shinsenter/espocrm:latest

# Your own steps, for example:
ADD --chown=$APP_USER:$APP_GROUP ./espocrm/ /var/www/html/
```


## Image tags and platforms

[All tags](https://hub.docker.com/r/shinsenter/espocrm/tags) come in Debian and Alpine. They are rebuilt when PHP, the base OS or Composer publish an update, so for production copy a tag to your own registry.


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
