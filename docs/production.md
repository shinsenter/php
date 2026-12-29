<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

# Production recipes

Three starting points. Replace the passwords and host names, and keep secrets out of the image and out of git.

## Put your code in the image

A container that installs packages at start is slow and can change under you. Build your own image instead:

```Dockerfile
FROM shinsenter/laravel:latest

ADD --chown=$APP_USER:$APP_GROUP . /var/www/html/
RUN cd /var/www/html && composer install --no-dev --optimize-autoloader --no-interaction
```

Add `.env`, `vendor/` and `node_modules/` to `.dockerignore`. For another application, change the `FROM` line.

## Laravel with MariaDB

```yaml
services:
  app:
    build: .
    ports: ["80:80", "443:443"]
    environment:
      APP_ENV: production
      APP_DEBUG: "false"
      APP_KEY: ${APP_KEY}
      DB_CONNECTION: mariadb
      DB_HOST: db
      DB_DATABASE: app
      DB_USERNAME: app
      DB_PASSWORD: ${DB_PASSWORD}
      LARAVEL_ENABLE_QUEUE_WORKER: "1"
    volumes:
      - storage:/var/www/html/storage
    healthcheck:
      test: ["CMD", "curl", "-fsS", "http://127.0.0.1:2020/readyz"]
    depends_on:
      db:
        condition: service_healthy
  db:
    image: mariadb:11
    environment:
      MARIADB_DATABASE: app
      MARIADB_USER: app
      MARIADB_PASSWORD: ${DB_PASSWORD}
      MARIADB_RANDOM_ROOT_PASSWORD: "1"
    volumes:
      - db:/var/lib/mysql
    healthcheck:
      test: ["CMD", "healthcheck.sh", "--connect", "--innodb_initialized"]

volumes:
  storage:
  db:
```

The scheduler and migrations are on by default. The queue worker is the line `LARAVEL_ENABLE_QUEUE_WORKER`. See the [Laravel image](../src/webapps/laravel/README.md) for the other switches.

<!-- shot prod-1: docs/images/production-laravel.png -->

## Symfony

Use `FROM shinsenter/symfony:latest` in the Dockerfile above, and pass `APP_ENV: prod`, `APP_SECRET` and `DATABASE_URL` in place of the Laravel variables. The database and healthcheck parts stay the same.

<!-- shot prod-2: docs/images/production-symfony.png -->

## WordPress

```yaml
services:
  wordpress:
    image: shinsenter/wordpress:latest
    ports: ["80:80", "443:443"]
    environment:
      ENABLE_CRONTAB: "1"
    volumes:
      - wordpress:/var/www/html
    healthcheck:
      test: ["CMD", "curl", "-fsS", "http://127.0.0.1:2020/readyz"]
  db:
    image: mariadb:11
    environment:
      MARIADB_DATABASE: app
      MARIADB_USER: app
      MARIADB_PASSWORD: ${DB_PASSWORD}
      MARIADB_RANDOM_ROOT_PASSWORD: "1"
    volumes:
      - db:/var/lib/mysql

volumes:
  wordpress:
  db:
```

In the installer, use host `db`, database and user `app`, and your password.

<!-- shot prod-3: docs/images/production-wordpress.png -->

## Behind a proxy

Set `TRUSTED_PROXIES` and follow the [Traefik guide](traefik.md).
