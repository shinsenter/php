<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# FrankenPHP worker mode, Octane and image signatures

## Worker mode

A worker boots your application once and serves many requests with it. Point `FRANKENPHP_CONFIG` at a [worker script](https://frankenphp.dev/docs/worker/):

```shell
docker run -p 80:80 -p 443:443 \
    -v "$PWD":/var/www/html \
    -e DOCUMENT_ROOT=public \
    -e SERVER_NAME=app.example.com \
    -e FRANKENPHP_CONFIG="worker /var/www/html/public/index.php 4" \
    shinsenter/frankenphp:latest
```

The number at the end is the number of workers. The server answers only for the host in `SERVER_NAME`, which is `localhost` by default.

![Three curl requests answered by the same FrankenPHP worker: the boot time stays the same while the request count goes from 4 to 6](images/frankenphp-worker.png)

## Laravel Octane

Install [Octane](https://laravel.com/docs/master/octane) in your project once:

```shell
composer require laravel/octane
php artisan octane:install --server=frankenphp
```

Then let the container start Octane in place of its own web server:

```yaml
services:
  app:
    image: shinsenter/frankenphp:latest
    ports: ["80:80"]
    volumes:
      - ./project:/var/www/html
    environment:
      DOCUMENT_ROOT: public
      SUPERVISOR_PHP_COMMAND: php artisan octane:start --server=frankenphp --host=0.0.0.0 --port=80 --admin-port=2019
```

`--admin-port` is needed here. With your own command, the health endpoints on port 2020 are not served, so check `http://app/up` instead.

<!-- shot f8p-2: docs/images/frankenphp-octane.png -->

## Check an image signature

Published images are signed with [cosign](https://docs.sigstore.dev/cosign/system_config/installation/), without a long-lived key. This proves an image was built by the workflows of this repository:

```shell
cosign verify \
    --certificate-identity-regexp '^https://github.com/shinsenter/php/' \
    --certificate-oidc-issuer https://token.actions.githubusercontent.com \
    shinsenter/php:8.5-cli
```

<!-- shot sign-1: docs/images/cosign-verify.png -->
