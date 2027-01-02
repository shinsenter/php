# shinsenter/invoiceshelf

🧾 (PHP) InvoiceShelf invoicing app ready in one command.

_Production-ready PHP. Pull, code, ship - no Dockerfile homework._

[![Sponsor on GitHub](https://img.shields.io/badge/Sponsor_on_GitHub-%E2%9D%A4-ea4aaa?style=flat&logo=githubsponsors&logoColor=white)](https://github.com/sponsors/shinsenter) [![Donate with PayPal](https://img.shields.io/badge/Donate_with-PayPal-0070ba?style=flat&logo=paypal&logoColor=white)](https://www.paypal.me/shinsenter) [![Docker pulls](https://img.shields.io/docker/pulls/shinsenter/invoiceshelf?logo=docker&logoColor=white)](https://hub.docker.com/r/shinsenter/invoiceshelf) [![Image size](https://img.shields.io/docker/image-size/shinsenter/invoiceshelf/latest?label=image%20size)](https://hub.docker.com/r/shinsenter/invoiceshelf/tags) [![GitHub stars](https://img.shields.io/github/stars/shinsenter/php?style=flat&logo=github)](https://code.shin.company/php) [![License](https://img.shields.io/github/license/shinsenter/php)](https://code.shin.company/php/blob/main/LICENSE)

[![InvoiceShelf logo](https://avatars.githubusercontent.com/u/157853350?s=96&v=4)](https://github.com/InvoiceShelf/InvoiceShelf)

- Docker Hub: https://hub.docker.com/r/shinsenter/invoiceshelf
- GitHub Packages: https://code.shin.company/php/pkgs/container/invoiceshelf
- Main documentation (all environment variables, PHP extensions, hooks, cron): [shinsenter/php](https://hub.docker.com/r/shinsenter/php)
- Other pre-built images for popular PHP apps and frameworks: https://hub.docker.com/u/shinsenter
- For AI agents: [llms.txt](https://raw.githubusercontent.com/shinsenter/php/main/llms.txt)

Built on [shinsenter/laravel](https://hub.docker.com/r/shinsenter/laravel) (Nginx, PHP-FPM, Composer). For settings shared by all images, see [shinsenter/php](https://hub.docker.com/r/shinsenter/php).


## Quick start

New project: mount an empty folder. On first start the container downloads InvoiceShelf into it (latest release zip of [InvoiceShelf/InvoiceShelf](https://github.com/InvoiceShelf/InvoiceShelf)). Watch progress with `docker logs -f <container>`.

```shell
mkdir invoiceshelf
docker run -p 80:80 -p 443:443 -p 443:443/udp \
    -v ./invoiceshelf:/var/www/html \
    shinsenter/invoiceshelf:latest
```

Existing project: mount your code the same way. Changes on the host show up in the container at once.

Compose:

```yaml
services:
  web:
    image: shinsenter/invoiceshelf:latest
    ports: ["80:80", "443:443", "443:443/udp"]
    volumes:
      - ./invoiceshelf:/var/www/html
```

InvoiceShelf needs a database. Add MariaDB to the Compose file, then enter these in the installer: host `db`, database and user `app`, password `secret`.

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
| Base image | [shinsenter/laravel](https://hub.docker.com/r/shinsenter/laravel) |
| Web server | Nginx |
| Document root | `public` |
| New project source | latest release zip of [InvoiceShelf/InvoiceShelf](https://github.com/InvoiceShelf/InvoiceShelf) |


## Laravel settings

Set these as environment variables to run extra services next to the web server.

| Variable | What it does | Default |
|---|---|---|
| `LARAVEL_AUTO_MIGRATION` | Run `artisan migrate` when the app boots. `0` turns it off. | `1` |
| `LARAVEL_AUTO_MIGRATION_OPTIONS` | Extra flags for `artisan migrate`, for example `--seed` | not set |
| `LARAVEL_AUTO_OPTIMIZE` | `1` runs `artisan optimize` (config, events, routes, views) at every start. For production. | `0` |
| `LARAVEL_AUTO_OPTIMIZE_OPTIONS` | Extra flags for `artisan optimize`, for example `--except=routes` | not set |
| `LARAVEL_ENABLE_QUEUE_WORKER` | `1` starts a queue worker under supervisor | `0` |
| `LARAVEL_QUEUE_WORKER_OPTIONS` | Options for the worker, for example connection or delay | not set |
| `LARAVEL_ENABLE_SCHEDULER` | Run the Laravel scheduler. `0` turns it off. | `1` |
| `LARAVEL_SCHEDULER_OPTIONS` | Extra options for the scheduler | not set |
| `LARAVEL_ENABLE_HORIZON` | `1` starts Laravel Horizon (queue dashboard) | `0` |
| `LARAVEL_HORIZON_OPTIONS` | Options for Horizon, for example environment or queue names | not set |
| `LARAVEL_ENABLE_PULSE` | `1` starts Laravel Pulse (performance monitoring) | `0` |
| `LARAVEL_PULSE_OPTIONS` | Options for Pulse | not set |
| `LARAVEL_ENABLE_REVERB` | `1` starts Laravel Reverb (WebSocket server) | `0` |
| `LARAVEL_REVERB_OPTIONS` | Options for Reverb | not set |

> With more than one replica, each one runs the scheduler. Set `LARAVEL_ENABLE_SCHEDULER=0` on all but one.

> With `LARAVEL_AUTO_OPTIMIZE`, `env()` returns `null` outside config files, a new environment value needs a restart, and turning it off leaves the cache files in a mounted project until you run `artisan optimize:clear`.

> Horizon, Pulse and Reverb need their Composer packages and config in your project. The image only starts the process.


## Common settings

Set PHP and container options with environment variables, for example `PHP_MEMORY_LIMIT=512M`, `TZ=Asia/Tokyo`, `APP_UID=1000` or `ENABLE_CRONTAB=1`. The [shinsenter/php](https://hub.docker.com/r/shinsenter/php) page lists them all and covers extensions, hooks and cron jobs.


## HTTPS

A self-signed certificate for local tests is built in. In production, mount your own files over `/etc/ssl/site/server.crt` and `/etc/ssl/site/server.key`.


## Extend the image

```Dockerfile
FROM shinsenter/invoiceshelf:latest

# Your own steps, for example:
ADD --chown=$APP_USER:$APP_GROUP ./invoiceshelf/ /var/www/html/
```


## Image tags and platforms

[All tags](https://hub.docker.com/r/shinsenter/invoiceshelf/tags) come in Debian and Alpine. They are rebuilt when PHP, the base OS or Composer publish an update, so for production copy a tag to your own registry.


## Related images

- [shinsenter/phpfpm-nginx](https://hub.docker.com/r/shinsenter/phpfpm-nginx)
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
