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

Add `.env`, `vendor/` and `node_modules/` to `.dockerignore`. For another application, change the `FROM` line. Symfony differs, see below.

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

The scheduler and migrations are on by default. The queue worker is the line `LARAVEL_ENABLE_QUEUE_WORKER`. Add `LARAVEL_AUTO_OPTIMIZE: "1"` to cache config, events, routes and views at every start. See the [Laravel image](../src/webapps/laravel/README.md) for the other switches.

<!-- shot prod-1: docs/images/production-laravel.png -->

## Web, queue workers and scheduler from one folder

The [recipe above](#laravel-with-mariadb) runs the queue worker inside the web container. To give each job its own CPU and memory limit, and to scale the workers alone, run the same image on the same folder several times with a different `command`:

```yaml
x-app: &app
  image: shinsenter/laravel:latest
  restart: unless-stopped
  volumes:
    - ./project:/var/www/html

x-env: &env
  DB_CONNECTION: mariadb
  DB_HOST: db
  DB_DATABASE: app
  DB_USERNAME: app
  DB_PASSWORD: secret # change it

x-job: &job
  <<: *app
  depends_on:
    web:
      condition: service_healthy

services:
  web:
    <<: *app
    ports: ["8000-8009:80"]
    environment:
      <<: *env
      LARAVEL_ENABLE_SCHEDULER: "0"
    healthcheck:
      test: ["CMD", "curl", "-fsS", "http://127.0.0.1:2020/readyz"]
      interval: 5s
      start_period: 5m
    depends_on:
      db:
        condition: service_healthy
    deploy:
      resources:
        limits: { cpus: "1.0", memory: 512M }

  queue:
    <<: *job
    command: artisan queue:work --tries=3
    environment:
      <<: *env
      LARAVEL_AUTO_MIGRATION: "0"
    deploy:
      resources:
        limits: { cpus: "0.5", memory: 256M }

  scheduler:
    <<: *job
    command: artisan schedule:work
    environment:
      <<: *env
      LARAVEL_AUTO_MIGRATION: "0"
    deploy:
      resources:
        limits: { cpus: "0.25", memory: 128M }

  db:
    image: mariadb:11
    restart: unless-stopped
    environment:
      MARIADB_DATABASE: app
      MARIADB_USER: app
      MARIADB_PASSWORD: secret # change it
      MARIADB_RANDOM_ROOT_PASSWORD: "1"
    volumes:
      - db:/var/lib/mysql
    healthcheck:
      test: ["CMD", "healthcheck.sh", "--connect", "--innodb_initialized"]
      interval: 5s

volumes:
  db:
```

```shell
docker compose up -d --scale queue=3
docker compose logs -f queue scheduler
docker compose port web 80    # the host port picked from the range
```

An empty `./project` folder gets a new Laravel project on the first start. A worker or scheduler container runs that one command only, without Nginx or PHP-FPM.

<!-- shot multi-container-ps: docs/images/multi-container-ps.png -->

With three workers, nine queued jobs are shared between them, and the scheduler runs each task once however many web or queue replicas exist.

<!-- shot multi-container-jobs: docs/images/multi-container-jobs.png -->

### Shared folder pitfalls

- **First start:** keep `depends_on: service_healthy`, so only `web` creates the project and runs migrations.
- **Scheduler:** it is on by default in the web container. Set `LARAVEL_ENABLE_SCHEDULER: "0"` there, or tasks run twice. Keep one `scheduler` replica.
- **New code:** workers keep the old code in memory. Run `docker compose exec web artisan reload` after a deploy, or `artisan queue:restart` if your Laravel has no `reload` command.
- **Stopping:** in the `cli` and `zts` images your command is process 1, so `docker stop` waits and then kills a script that does not handle `SIGTERM`. Add `init: true` to the service (or `docker run --init`).
- **Caches:** `bootstrap/cache` is shared, so a `config:cache` made in one container is read by all of them. Give them the same environment.
- **SQLite:** the default database of a new project is a file in the shared folder. Use a database server for several containers, as above.
- **File ownership:** if you set `APP_UID` and `APP_GID` (see [User and group](../README.md#user-and-group)), set the same values on every service.
- **Ports:** a fixed `"8000:80"` cannot be scaled. Use a port range as above, or a reverse proxy such as [Traefik](traefik.md), then run `docker compose up -d --scale web=2 --scale queue=3`.

## Symfony

Use this Dockerfile. Symfony reads `.env` for default values, so keep that file in the image and put `.env.local`, `.env.*.local`, `vendor/`, `var/` and `node_modules/` in `.dockerignore`.

```Dockerfile
FROM shinsenter/symfony:latest

ENV APP_ENV=prod
ADD --chown=$APP_USER:$APP_GROUP . /var/www/html/
RUN cd /var/www/html && composer install --no-dev --optimize-autoloader --no-interaction && chown -R $APP_USER:$APP_GROUP var
```

Pass `APP_SECRET` and `DATABASE_URL` in place of the Laravel variables. The database and healthcheck parts stay the same.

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

## Moving to PHP 8.6

- **Sessions:** `session.use_strict_mode` is now on. A custom session handler that accepts IDs it did not create needs `validateId()` and `create_sid()`, or `PHP_SESSION_USE_STRICT_MODE=0`.
- **Out of memory:** when PHP cannot get memory from the system (not `memory_limit`), it now aborts with exit code 134 instead of 1, and may write a core dump.

## Behind a proxy

Set `TRUSTED_PROXIES` and follow the [Traefik guide](traefik.md).
