<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# About This Project

Part of the [PHP Docker Images](https://code.shin.company/php) README.

## Supported Platforms

See the [Docker Hub tags](https://hub.docker.com/r/shinsenter/php/tags) for the platforms of each image.

Most images are built for `linux/amd64`, `linux/arm64` and `linux/arm/v7`. RoadRunner and the `spiral`, `hyperf` and `mautic` images have no `arm/v7`. PHP below 7.1 is `amd64` only. Since 5.9.0, `linux/386`, `linux/ppc64le` and `linux/s390x` are not built.


## Stable Image Tags

For stable, production-ready images we maintain dated tags in a separate repository.

> [!NOTE]
> View stable tags: https://hub.docker.com/r/shinsenter/php-archives/tags


## How Images Are Updated

Images are no longer rebuilt on a daily schedule. The [Watch updates](https://code.shin.company/php/actions/workflows/watch-updates.yml) workflow runs about every hour and compares each published image with its current inputs:

- the official `php` image of that version (new PHP release or security fix)
- Composer, docker-php-extension-installer, s6-overlay, FrankenPHP, RoadRunner
- the base OS images and the files in this repository

When an input changes, only the affected PHP versions are built again, and up-to-date images are skipped. A Composer, extension installer or s6-overlay update rebuilds the maintained versions only. Outdated versions are rebuilt when their official PHP image changes.

Twice a day the published images are also scanned with Trivy. A HIGH or CRITICAL OS CVE with an installable fix rebuilds the affected images although no input changed, at most once a week for the same fix, and not for end-of-life distros. The repository variable `CVE_REBUILD=off` turns this off.

Each published image carries the fingerprint of its inputs in the `org.shinsenter.build.fingerprint` annotation of the image index:

```sh
docker buildx imagetools inspect --raw shinsenter/php:8.6-fpm | jq '.annotations'
```

These images are built from the official `php` image, so they can only be rebuilt after the official image for the new PHP release is published on Docker Hub. To check the PHP version in a container, run `php -v`.

Maintainers can start a build by hand from the [Build all](https://code.shin.company/php/actions/workflows/build-all.yml) workflow, with `php_versions` (for example `8.6 8.5`) and `force_build`. Tick `dry_run` to build without pushing anything. The Test build workflow builds a few images together with their parents on one runner for one `php_version` (the newest by default) and `platform` (`arm64` by default), starts them and pushes nothing.


## Security updates

The images are rebuilt when PHP publishes a security release. For end-of-life PHP 8.1 to 7.0, this project backports the fixes (see [`src/php-backports`](https://code.shin.company/php/tree/main/src/php-backports)). The backports cover PHP only. The operating system gets no security fixes in the images for PHP 8.0 and older (Debian 9, 10 and 11, Alpine 3.16 and older) or in the `8.1` Alpine images (Alpine 3.21). Use these to run or upgrade older projects, for example with [rector](https://hub.docker.com/r/shinsenter/rector), not as a long-term base. To report a vulnerability, read [SECURITY.md](https://code.shin.company/php/blob/main/SECURITY.md). Known bugs are in [KNOWN_ISSUES.md](https://code.shin.company/php/blob/main/KNOWN_ISSUES.md) and releases in [CHANGELOG.md](https://code.shin.company/php/blob/main/CHANGELOG.md).
