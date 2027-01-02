# shinsenter/phpmyadmin

🐬 (PHP) phpMyAdmin for MySQL and MariaDB, ready in one command

_Production-ready PHP. Pull, code, ship - no Dockerfile homework._

[![phpMyAdmin logo](https://avatars.githubusercontent.com/u/1351977?s=96&v=4)](https://www.phpmyadmin.net)

- Docker Hub: https://hub.docker.com/r/shinsenter/phpmyadmin
- GitHub Packages: https://code.shin.company/php/pkgs/container/phpmyadmin
- Main documentation (all environment variables, PHP extensions, hooks, cron): [shinsenter/php](https://hub.docker.com/r/shinsenter/php)
- Other pre-built images for popular PHP apps and frameworks: https://hub.docker.com/u/shinsenter
- For AI agents: [llms.txt](https://raw.githubusercontent.com/shinsenter/php/main/llms.txt)

Built on [shinsenter/phpfpm-nginx](https://hub.docker.com/r/shinsenter/phpfpm-nginx) (Nginx, PHP-FPM, Composer). For settings shared by all images, see [shinsenter/php](https://hub.docker.com/r/shinsenter/php).


## Quick start

New project: mount an empty folder. On first start the container downloads phpMyAdmin into it (`composer create-project phpmyadmin/phpmyadmin`). Watch progress with `docker logs -f <container>`.

```shell
mkdir phpmyadmin
docker run -p 80:80 -p 443:443 -p 443:443/udp \
    -v ./phpmyadmin:/var/www/html \
    shinsenter/phpmyadmin:latest
```

Existing project: mount your code the same way. Changes on the host show up in the container at once.

Compose:

```yaml
services:
  web:
    image: shinsenter/phpmyadmin:latest
    ports: ["80:80", "443:443", "443:443/udp"]
    volumes:
      - ./phpmyadmin:/var/www/html
```

Point phpMyAdmin at your database server with `PMA_HOST`, for example `-e PMA_HOST=db`.


## What is inside

| Item | Value |
|---|---|
| Base image | [shinsenter/phpfpm-nginx](https://hub.docker.com/r/shinsenter/phpfpm-nginx) |
| Web server | Nginx |
| Document root | project root |
| New project source | `composer create-project phpmyadmin/phpmyadmin` |


## Common settings

Set PHP and container options with environment variables, for example `PHP_MEMORY_LIMIT=512M`, `TZ=Asia/Tokyo`, `APP_UID=1000` or `ENABLE_CRONTAB=1`. The [shinsenter/php](https://hub.docker.com/r/shinsenter/php) page lists them all and covers extensions, hooks and cron jobs.


## HTTPS

A self-signed certificate for local tests is built in. In production, mount your own files over `/etc/ssl/site/server.crt` and `/etc/ssl/site/server.key`.


## Extend the image

```Dockerfile
FROM shinsenter/phpmyadmin:latest

# Your own steps, for example:
ADD --chown=$APP_USER:$APP_GROUP ./phpmyadmin/ /var/www/html/
```


## Image tags and platforms

[All tags](https://hub.docker.com/r/shinsenter/phpmyadmin/tags) come in Debian and Alpine. They are rebuilt when PHP, the base OS or Composer publish an update, so for production copy a tag to your own registry.


## Related images

- [shinsenter/phpfpm-nginx](https://hub.docker.com/r/shinsenter/phpfpm-nginx)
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
