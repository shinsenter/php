<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Faster pulls (step 1 implemented, rest proposal)

## Today

`build/docker-squash` copies the whole filesystem into `scratch` (`docker-squash.sh` lines 174-192), so each image
is one layer of its own. Published `linux/amd64` zstd sizes (plus an empty 16-byte layer):

| Image | Bytes |
|---|---|
| `php:8.4-fpm` | 82.2 MB |
| `phpfpm-nginx:php8.4` / `phpfpm-apache:php8.4` | 84.6 / 85.0 MB |
| `wordpress` / `laravel` / `symfony` / `drupal` | 87.5 / 86.0 / 86.3 / 86.3 MB |

No layer digest is shared between any of them. Pulling WordPress, Laravel and Symfony downloads about 260 MB,
although each differs from its server image by only a few MB.

## Proposal, in order

### 1. Higher zstd level (small, safe)

Add `compression-level=11` to the two `outputs:` lines in `.github/workflows/template-common.yml`.
Local test on `phpfpm-nginx:local-php8.6` with the zstd CLI: level 3 = 80.6 MB, level 11 = 73.3 MB (-9%).
BuildKit uses another encoder (levels 9-22 map to "about 11"), so measure on a published image. Not breaking:
zstd images already need Docker 23 or containerd 1.5. Costs more build time.

Implemented. BuildKit `docker-container` export of one flattened image: level 3 = 43.4 MB, level 11 = 39.5 MB
(-9%), export 0.3 s -> 3.6 s.

### 2. App images keep the server layer (largest gain)

Publish each `app-*` image as the server image's own layer plus one app layer, instead of flattening both.
Either `SKIP_SQUASH` for apps with the cleanup in the app's own `RUN`, or a "keep the base" option in docker-squash.
Same filesystem, variables and entrypoint; only the layer list changes. Not breaking.

Estimate from the sizes above (app delta = app minus its server, 1.3 to 2.5 MB):

| Pull | Today | Proposed |
|---|---|---|
| WordPress + Symfony + Drupal (one server) | 260 MB | about 90 MB |
| WordPress + Laravel + Symfony (two servers) | 260 MB | about 175 MB |
| One app, first pull | 86-88 MB | about the same |
| Update after an app-only change | 86-88 MB | 1-3 MB |
| Update after a PHP or OS release | full | full |

To solve before coding:

- The cleanup hooks run only in the squash today. `10-upgrade` in an app build would copy upgraded OS packages
  into the app layer, so apps must not upgrade (`UPGRADE_BEFORE_CLEANUP=0` for that step).
- Sharing needs the apps to be built on the server digest that is published now. App fingerprints do not include
  the parent digest (`build/config.sh`, only `IS_SERVER`), so some apps can stay on an older layer.
- Check that `force-compression=true` and the new level leave the inherited layer digest unchanged.

### 3. Server images keep the `php-base` layer (later, measure first)

A server differs from its PHP image by about 14 MB uncompressed (8.6, local builds), roughly 5 MB compressed.
Three servers of one PHP version would then cost about 97 MB instead of 250 MB. More risk than step 2:
the server build removes and replaces base files, and those bytes stay in the lower layer.

## Not worth it

| Idea | Why |
|---|---|
| Parallel download of one layer | A client setting, not something an image can turn on. Docker downloads 3 layers at a time (`max-concurrent-downloads`), and one layer is one stream. containerd 2.1+ can fetch chunks (`concurrent_layer_fetch_buffer`), off by default (from containerd source, no official doc page found) |
| zstd:chunked | Partial pulls are for Podman and CRI-O, off by default (`enable_partial_images`). BuildKit's exporter lists only gzip, zstd and estargz |
| eStargz lazy pulling | Needs gzip layers (bigger than today's zstd) and a stargz snapshotter on the client |
| Split one image into many layers for parallelism | Unpacking stays sequential, and the squash gain is lost |
| Back to gzip | About 10% bigger, only helps clients older than Docker 23 |

## Sources

- https://docs.docker.com/reference/cli/docker/image/pull/ (concurrent downloads, layer reuse)
- https://docs.docker.com/build/exporters/ (compression types and levels)
- https://docs.docker.com/engine/storage/containerd/ (default store since Docker 29, lazy pulling)
- https://github.com/containerd/stargz-snapshotter (eStargz)
- https://github.com/containers/storage/blob/main/docs/containers-storage.conf.5.md (zstd:chunked)
