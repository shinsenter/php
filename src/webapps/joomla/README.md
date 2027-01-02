# shinsenter/joomla

🧭 (PHP) Joomla CMS ready in one command

_Production-ready PHP. Pull, code, ship - no Dockerfile homework._

- Docker Hub: https://hub.docker.com/r/shinsenter/joomla
- GitHub Packages: https://code.shin.company/php/pkgs/container/joomla
- Main documentation (all environment variables, PHP extensions, hooks, cron): [shinsenter/php](https://hub.docker.com/r/shinsenter/php)
- Other pre-built images for popular PHP apps and frameworks: https://hub.docker.com/u/shinsenter
- For AI agents: [llms.txt](https://raw.githubusercontent.com/shinsenter/php/main/llms.txt)

Built on [shinsenter/phpfpm-apache](https://hub.docker.com/r/shinsenter/phpfpm-apache) (Apache, PHP-FPM, Composer). For settings shared by all images, see [shinsenter/php](https://hub.docker.com/r/shinsenter/php).


## Quick start

New project: mount an empty folder. On first start the container downloads Joomla into it (latest release of [joomla/joomla-cms](https://github.com/joomla/joomla-cms)). Watch progress with `docker logs -f <container>`.

```shell
mkdir joomla
docker run -p 80:80 -p 443:443 -p 443:443/udp \
    -v ./joomla:/var/www/html \
    shinsenter/joomla:latest
```

Existing project: mount your code the same way. Changes on the host show up in the container at once.

Compose:

```yaml
services:
  web:
    image: shinsenter/joomla:latest
    ports: ["80:80", "443:443", "443:443/udp"]
    volumes:
      - ./joomla:/var/www/html
```

Joomla needs a database. Add MariaDB to the Compose file, then enter these in the installer: host `db`, database and user `app`, password `secret`.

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
| Document root | project root |
| New project source | latest full package of [joomla/joomla-cms](https://github.com/joomla/joomla-cms) |


## Common settings

Set PHP and container options with environment variables, for example `PHP_MEMORY_LIMIT=512M`, `TZ=Asia/Tokyo`, `APP_UID=1000` or `ENABLE_CRONTAB=1`. The [shinsenter/php](https://hub.docker.com/r/shinsenter/php) page lists them all and covers extensions, hooks and cron jobs.


## HTTPS

A self-signed certificate for local tests is built in. In production, mount your own files over `/etc/ssl/site/server.crt` and `/etc/ssl/site/server.key`.


## Extend the image

```Dockerfile
FROM shinsenter/joomla:latest

# Your own steps, for example:
ADD --chown=$APP_USER:$APP_GROUP ./joomla/ /var/www/html/
```


## Image tags and platforms

[All tags](https://hub.docker.com/r/shinsenter/joomla/tags) come in Debian and Alpine. They are rebuilt when PHP, the base OS or Composer publish an update, so for production copy a tag to your own registry.


## Related images

- [shinsenter/phpfpm-apache](https://hub.docker.com/r/shinsenter/phpfpm-apache)
- [shinsenter/php](https://hub.docker.com/r/shinsenter/php)
- [shinsenter/rector](https://hub.docker.com/r/shinsenter/rector)


## Support the project

Keeping these images rebuilt for every PHP release takes ongoing work. If they save you time, you can help keep them going:

- [Donate via PayPal](https://www.paypal.me/shinsenter)
- [Sponsor on GitHub](https://github.com/sponsors/shinsenter)

Reporting a bug, sharing the project or giving it a star on [GitHub](https://code.shin.company/php) also helps.


## Issues and license

- Questions and bugs: [GitHub issues](https://code.shin.company/php/issues/new).
- Licensed under the [GNU General Public License v3.0](https://code.shin.company/php/blob/main/LICENSE). If you reuse ideas from this project, please give credit.

---

From Vietnam 🇻🇳 with love.
