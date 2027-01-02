# Tests

Run every command from the repository root. The rules for tests and builds are in [AGENTS.md](../AGENTS.md#build-and-test).

| Script | What it does | Needs |
|---|---|---|
| `run.sh` | Offline tests | bash, no Docker |
| `tools/overlay-run.sh` | Tries your changes on an existing image | Docker |
| `build-test.sh` | Builds one image | Docker, network |
| `compose-test.sh` | Starts the server and web app images and checks port 80 | Docker Compose |
| `tools/workflow-check.sh` | actionlint and zizmor on the workflows | Docker |

## Offline tests

```sh
tests/run.sh
tests/run.sh lint ssh
PROP_SEED=1 PROP_RUNS=10 tests/run.sh properties
```

Names: `lint`, `backports`, `config`, `ssh`, `defaults`, `fingerprint`, `helpers`, `updates`, `rector`, `download`, `properties` and `php`. A `properties` run prints its seed, so `PROP_SEED` can repeat it.

The `php` and `rector` checks are skipped without PHP on your machine. Run them in an image:

```sh
docker run --rm --network none -v "$PWD":/repo:ro -w /repo --entrypoint /bin/bash shinsenter/php:8.1-fpm tests/run.sh php
```

## Try a change without a build

`tools/overlay-run.sh <image> [docker create options]` copies the changed files into a new container and starts it. `BASE=HEAD` copies only what you have not committed:

```sh
BASE=HEAD tests/tools/overlay-run.sh shinsenter/php:dev-8.6-fpm-nginx --name try -p 8080:80
```

Without `BASE`, it copies everything changed since the image was built. It stops if one of those changes needs a build (a dockerfile, for example).

### Your tests

The script waits until the container is ready, then runs `hook tests` in it. Put your scripts in a folder and mount it at `hooks/tests` of the app folder, at `/etc/hooks/tests`, or both:

```sh
mkdir -p _OUTPUTS/hooks/tests
cat > _OUTPUTS/hooks/tests/10-php.sh <<'EOF'
#!/bin/sh
php -r 'exit(extension_loaded("pdo_mysql") ? 0 : 1);' || { echo "pdo_mysql is missing" >&2; exit 1; }
echo "pdo_mysql is loaded"
EOF
chmod +x _OUTPUTS/hooks/tests/10-php.sh
BASE=HEAD tests/tools/overlay-run.sh shinsenter/php:dev-8.6-fpm-nginx --name try-tests \
    -v "$PWD/_OUTPUTS/hooks/tests:/var/www/html/hooks/tests"
```

- Executable files and `*.sh` run in name order, all of them, even after one fails.
- The exit code is not 0 when a script fails. With several failures, it is the last one's.
- The container stays up. Run the tests again with `docker exec try-tests hook tests`. Its exit code misses a failure in `/etc/hooks/tests`, so read the output.
- A `cli` image stops without a terminal, so add `-it` after the image name.

### Start-up checks

`config-test` scripts run while the container starts its servers, before it is ready. A failing one stops the container:

```sh
mkdir -p _OUTPUTS/hooks/config-test
cat > _OUTPUTS/hooks/config-test/10-timezone.sh <<'EOF'
#!/bin/sh
php -r 'exit(date_default_timezone_get() === "Asia/Tokyo" ? 0 : 1);' || { echo "Wrong timezone" >&2; exit 1; }
EOF
chmod +x _OUTPUTS/hooks/config-test/10-timezone.sh
BASE=HEAD tests/tools/overlay-run.sh shinsenter/php:dev-8.6-fpm-nginx --name try-config \
    -e TZ=Asia/Tokyo -v "$PWD/_OUTPUTS/hooks/config-test:/var/www/html/hooks/config-test"
```

Remove `-e TZ=Asia/Tokyo` and use another `--name` to see it fail. All hooks are listed in [docs/extending.md](../docs/extending.md#hooks).

### Readiness and cleanup

The script gives up after 60 seconds, or `READY_TIMEOUT`, and prints the container log. To check by hand:

```sh
docker exec try healthcheck && echo ready
docker logs try
```

Remove the containers of the samples above:

```sh
docker rm -f try try-tests try-config
```

The scripts stay in `_OUTPUTS/`, which git ignores. 
If you delete a mounted folder and create it again, Docker Desktop may fail with `must be a directory`. Mounting it once in another container fixes that:

```sh
docker run --rm -v "$PWD/_OUTPUTS/hooks:/h" --entrypoint ls shinsenter/php:dev-8.6-fpm-nginx /h
```

## Build one image

The arguments are `<os> <app> <php-version> [server]`, and an empty `<os>` is Debian. The images it depends on are built first.

```sh
tests/build-test.sh '' with-nginx 8.4
tests/build-test.sh alpine app-laravel 8.4
tests/build-test.sh '' cli 8.4
```

The first one gives `shinsenter/phpfpm-nginx:local-php8.4`. Logs go to `tests/logs/`, and `tests/build-test.sh clean` with the same arguments empties that folder first. Read the squash rule in [AGENTS.md](../AGENTS.md#build-and-test) before you use `SKIP_SQUASH=1`.

## Start all images

`compose-test.sh` uses the services in `docker-compose.yml`, by default the `dev-` images on ghcr.io. The containers are privileged and take ports 81xx and 82xx, so run it on a test machine.

```sh
tests/compose-test.sh phpfpm-nginx laravel
tests/compose-test.sh -v 8.4 -o debian -s -t 180 wordpress
TAG_PREFIX= tests/compose-test.sh -n 2 symfony
```

The first line tests two services on the latest Alpine images. `-s` passes only on a 2xx answer, and an empty `TAG_PREFIX` tests the release images. With no name, it runs every service.

To test an image you built, give it a tag that ghcr.io does not have:

```sh
docker tag shinsenter/phpfpm-nginx:local-php8.4 ghcr.io/shinsenter/phpfpm-nginx:local-php8.4
IMAGE_TAG=local-php8.4 tests/compose-test.sh phpfpm-nginx
```

It removes its containers when it ends. Results are in `tests/logs/<date>-compose-<tag>.csv`. The scripts in `compose-hooks/` install Craft and Sulu for this test only.

## Check the workflows

```sh
tests/tools/workflow-check.sh
```
