# shinsenter/wordpress

📰 (PHP) WordPress with WP-CLI, ready in one command.

_Production-ready PHP. Pull, code, ship - no Dockerfile homework._

[![Sponsor on GitHub](https://img.shields.io/badge/Sponsor_on_GitHub-%E2%9D%A4-ea4aaa?style=flat&logo=githubsponsors&logoColor=white)](https://github.com/sponsors/shinsenter) [![Donate with PayPal](https://img.shields.io/badge/Donate_with-PayPal-0070ba?style=flat&logo=paypal&logoColor=white)](https://www.paypal.me/shinsenter) [![Docker pulls](https://img.shields.io/docker/pulls/shinsenter/wordpress?logo=docker&logoColor=white)](https://hub.docker.com/r/shinsenter/wordpress) [![Image size](https://img.shields.io/docker/image-size/shinsenter/wordpress/latest?label=image%20size)](https://hub.docker.com/r/shinsenter/wordpress/tags) [![GitHub stars](https://img.shields.io/github/stars/shinsenter/php?style=flat&logo=github)](https://code.shin.company/php) [![License](https://img.shields.io/github/license/shinsenter/php)](https://code.shin.company/php/blob/main/LICENSE)

[![WordPress logo](https://avatars.githubusercontent.com/u/276006?s=96&v=4)](https://wordpress.org)

- Docker Hub: https://hub.docker.com/r/shinsenter/wordpress
- GitHub Packages: https://code.shin.company/php/pkgs/container/wordpress
- Main documentation (all environment variables, PHP extensions, hooks, cron): [shinsenter/php](https://hub.docker.com/r/shinsenter/php)
- Other pre-built images for popular PHP apps and frameworks: https://hub.docker.com/u/shinsenter
- For AI agents: [llms.txt](https://raw.githubusercontent.com/shinsenter/php/main/llms.txt)

Built on [shinsenter/phpfpm-apache](https://hub.docker.com/r/shinsenter/phpfpm-apache) (Apache, PHP-FPM, Composer). For settings shared by all images, see [shinsenter/php](https://hub.docker.com/r/shinsenter/php).


## Quick start

New project: mount an empty folder. On first start the container downloads WordPress core into it. Watch progress with `docker logs -f <container>`.

```shell
mkdir wordpress
docker run -p 80:80 -p 443:443 -p 443:443/udp \
    -v ./wordpress:/var/www/html \
    shinsenter/wordpress:latest
```

Existing project: mount your code the same way. Changes on the host show up in the container at once.

Compose:

```yaml
services:
  web:
    image: shinsenter/wordpress:latest
    ports: ["80:80", "443:443", "443:443/udp"]
    volumes:
      - ./wordpress:/var/www/html
```

WordPress needs a database. Add MariaDB to the Compose file, then enter these in the installer: host `db`, database and user `app`, password `secret`.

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


## Real cron

`WORDPRESS_CRON=1` runs due WP-Cron events every minute, with no visitor needed. As root it runs through cron, and with `--user <uid>:0` from a service of the container. To stop page visits from starting WP-Cron too, set this before you install WordPress, or add the `define` to your `wp-config.php`:

```yaml
    environment:
      WORDPRESS_CRON: 1
      WORDPRESS_CONFIG_EXTRA: "define('DISABLE_WP_CRON', true);"
```

## What is inside

| Item | Value |
|---|---|
| Base image | [shinsenter/phpfpm-apache](https://hub.docker.com/r/shinsenter/phpfpm-apache) |
| Web server | Apache |
| Document root | project root |
| New project source | WordPress core, downloaded by the image. Below PHP 7.4, the newest release that supports your PHP |

Defaults this image sets (you can override each with `-e`):

| Variable | Default |
|---|---|
| `PHP_MAX_EXECUTION_TIME` | `600` |
| `PHP_MAX_INPUT_TIME` | `400` |
| `PHP_MAX_INPUT_VARS` | `1000` |
| `PHP_MEMORY_LIMIT` | `256M` |
| `PHP_POST_MAX_SIZE` | `48M` |
| `PHP_UPLOAD_MAX_FILESIZE` | `32M` |
| `WP_DEBUG` | `1` when `DEBUG` is on, otherwise `0` |


## WP-CLI

[WP-CLI](https://wp-cli.org) is installed as `wp`. Use it to update plugins, set up multisite and more, without a browser:

```shell
docker exec -it <container> wp plugin list
```


## Common settings

Set PHP and container options with environment variables, for example `PHP_MEMORY_LIMIT=512M`, `TZ=Asia/Tokyo`, `APP_UID=1000` or `ENABLE_CRONTAB=1`. The [shinsenter/php](https://hub.docker.com/r/shinsenter/php) page lists them all and covers extensions, hooks and cron jobs.


## HTTPS

A self-signed certificate for local tests is built in. In production, mount your own files over `/etc/ssl/site/server.crt` and `/etc/ssl/site/server.key`.


## Extend the image

```Dockerfile
FROM shinsenter/wordpress:latest

# Your own steps, for example:
ADD --chown=$APP_USER:$APP_GROUP ./wordpress/ /var/www/html/
```


## Image tags and platforms

[All tags](https://hub.docker.com/r/shinsenter/wordpress/tags) come in Debian and, from PHP 7.1, Alpine. They are rebuilt when PHP, the base OS or Composer publish an update, so for production copy a tag to your own registry.


## Related images

- [shinsenter/phpfpm-apache](https://hub.docker.com/r/shinsenter/phpfpm-apache)
- [shinsenter/php](https://hub.docker.com/r/shinsenter/php)
- [shinsenter/rector](https://hub.docker.com/r/shinsenter/rector)
- [shinsenter/bedrock](https://hub.docker.com/r/shinsenter/bedrock)


## Support the project

Keeping these images rebuilt for every PHP release takes ongoing work. If they save you time, please consider a donation to keep them going. Thank you! ❤️

[![Sponsor on GitHub](https://img.shields.io/badge/Sponsor_on_GitHub-%E2%9D%A4-ea4aaa?style=flat&logo=githubsponsors&logoColor=white)](https://github.com/sponsors/shinsenter) [![Donate with PayPal](https://img.shields.io/badge/Donate_with-PayPal-0070ba?style=flat&logo=paypal&logoColor=white)](https://www.paypal.me/shinsenter)

Reporting a bug, sharing the project or giving it a star on [GitHub](https://code.shin.company/php) also helps.


## Issues and license

- Questions and bugs: [GitHub issues](https://code.shin.company/php/issues/new).
- Licensed under the [GNU General Public License v3.0 or later](https://code.shin.company/php/blob/main/LICENSE). If you reuse ideas from this project, please give credit.

---

From Vietnam 🇻🇳 with love.
