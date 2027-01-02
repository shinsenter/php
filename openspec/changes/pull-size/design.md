<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Design: app images keep the server layer

Step 1 of the proposal only. Server and base images do not change.

## Measured gain

Published images on ghcr, built on 2027-01-01, one platform, compressed (zstd) sizes from the manifests.

| Image (php8.5) | amd64 | arm64 | amd64 alpine |
|---|---|---|---|
| `phpfpm-apache` | 74.33 MB | 71.25 MB | 44.31 MB |
| `phpfpm-nginx` | 74.07 MB | 70.98 MB | 43.76 MB |
| `wordpress` (apache) | 75.37 MB | 72.30 MB | 45.33 MB |
| `symfony` (apache) | 74.34 MB | 71.26 MB | 44.29 MB |
| `drupal` (apache) | 74.33 MB | 71.25 MB | 44.31 MB |
| `laravel` (nginx) | 74.06 MB | 71.01 MB | 43.79 MB |
| `magento` (nginx) | 74.42 MB | 71.36 MB | 44.15 MB |

The real app layer, from a file-by-file diff of the published layers (path, type, mode, owner, size, link, sha256):

| App | Changed files | App layer (zstd 11) |
|---|---|---|
| `wordpress:php8.5` amd64 on `phpfpm-apache` | 11 added, 1 modified, 0 removed, 5.8 MB raw (`wp-cli` is 5.8 MB) | 1.04 MB |
| `magento:php8.5-alpine` amd64 on `phpfpm-nginx` | 17 added, 5 modified, 5 removed (`phpaddmod xsl`, nginx config) | 0.42 MB |

No file differs in metadata only, and the cleanup hooks (`05-strip`, `10-upgrade`) changed no server file in these builds.

What a host downloads, amd64 Debian:

| Host pulls | Today | With shared layer | Saved |
|---|---|---|---|
| One app only | 75 MB | 75 MB | 0 |
| An app and its server | 150 MB | 75 MB | 74 MB |
| WordPress, Drupal, Symfony (one server) | 224 MB | about 76 MB | 148 MB |
| WordPress, Laravel, Symfony (two servers) | 224 MB | about 150 MB | 74 MB |
| App rebuilt, server unchanged (update) | 75 MB | about 1 MB | 74 MB |

Each app that shares a server already on the host saves 74 MB on Debian amd64 and 44 MB on Alpine. The proposal's 175 MB for WordPress, Laravel and Symfony holds only if all three used one server. Laravel uses nginx, the other two apache, so the measured saving is 74 MB. A host with one app gains nothing on its first pull.

No gain in CI pushes. Apps are built from the Docker Hub parent and pushed to ghcr, so a new server layer is uploaded once per app repository, as today.

## Preconditions, checked against the code

| Precondition | State | Evidence |
|---|---|---|
| Cleanup hooks run only in the squash, `10-upgrade` must not copy packages into the app layer | Solved by the design below: cleanup still runs on the whole image, and only files whose content or metadata differ from the server go into the app layer | `build/docker-squash/docker-squash.sh` (cleaning stage), `src/php/common/os/rootfs/etc/hooks/cleanup/` |
| App fingerprint holds the parent digest | Already true, the proposal is wrong here | `build/config.sh:410` starts the app key with `($BUILD_FROM_IMAGE@<Docker Hub digest of the parent tag>)`. The `server-cache` job (`.github/workflows/build-all.yml:284`) reads the server digests after the servers are published and before any app job |
| The inherited layer digest survives `force-compression=true` | True for zstd layers, which all published images use | BuildKit v0.28.1 `cache/remote.go:219-245` converts a layer only when `NeedsConversion` is true, and `util/compression/zstd.go:23-35` returns false for a layer that is already zstd. The level is not checked, so the server blob is reused as is |

## How it works

Today an app job builds a temporary image `FROM` the server, prints a squash Dockerfile with `docker-squash.sh -p`, and builds it: `FROM scratch`, `COPY --link --from=<cleaned> / /`, metadata. The last stage changes for apps:

```dockerfile
FROM <server>:<tag>@<digest> AS squashed-<id>
RUN --mount=type=bind,from=<cleaned>,target=/.squash <<'EOF'
# 1. delete every path of / that /.squash does not have
# 2. copy every path of /.squash that is new, or differs from / in type,
#    mode, owner, link target, size or content (cmp), with cp --preserve=all
# 3. list both trees (type, mode, owner, size, link) and fail on a difference
EOF
<metadata lines of docker-squash, unchanged>
```

- The cleaned stage is the same as today, so every cleanup hook and `10-upgrade` still run on the full image. The image has the same files as today: step 3 fails the build otherwise, and the build log shows it.
- Files are compared by content, not by copy-up, so a hook that rewrites a file with the same bytes (strip, chmod, truncate) adds nothing to the layer.
- A file whose size and mtime match is not compared with `cmp`, because `COPY` keeps mtimes. This keeps the step short under QEMU.
- The paths of the `RUN` itself are skipped: `/proc`, `/sys`, `/dev`, `/.squash`, `/etc/hosts`, `/etc/hostname`, `/etc/resolv.conf`.
- The server's `ONBUILD RUN hook onbuild` runs once in the new stage. It adds one layer of a few hundred bytes (`/tmp/hooks`). Step 1 deletes `/tmp/hooks` again, because the cleaned image has none.
- An app on another app (`bagisto` on `laravel`) works the same, one level up.
- App images get 4 layers: the 2 server layers, the `ONBUILD` layer and the app layer. Today they have 2.

### Parent pin

The squash `FROM` must be the exact server the temporary image was built on, or the app layer lands on another server. Both steps read the tag, so a server published in between would break the image.

- `build/config.sh` exports `BUILD_PARENT=<BUILD_FROM_IMAGE>:<PARENT_TAG>@<digest>` for `app-*` and `utl-*`, from the digest already in the fingerprint, after `MIRROR_REPO` is applied.
- The squash step pulls `BUILD_PARENT` for the platform and checks that its `RootFS.Layers` are the first layers of the temporary image. On a mismatch the job fails, and the next run builds again.
- When the digest is not a `sha256:` (Docker Hub down, or the old-tag fallback to `tag_last_pushed`), `BUILD_PARENT` is empty and the app is squashed into one layer as today.

### Fingerprint

The squash mode is not in the fingerprint today, so a change of mode would not rebuild any app. Apps add `add_cache_key "layers:parent"`. Shipping the change and rolling it back each rebuild every app once.

## Files

| File | Change |
|---|---|
| `build/config.sh` | `BUILD_PARENT` for apps, cache key `layers:parent`, `github_env BUILD_PARENT` |
| `build/helpers.sh` | `squash_onto_parent`: reads the `docker-squash.sh -p` output, replaces the last stage, keeps the metadata lines. `check_parent_layers <parent> <image>` |
| `.github/workflows/template-common.yml` | Step "Make squashed Dockerfile" (line 297): with `BUILD_PARENT`, pull it, run `check_parent_layers`, pipe through `squash_onto_parent` |
| `tests/build-test.sh` | Same path for apps, with the local parent tag (no digest: local builds do not race) |
| `tests/run.sh` | Offline test of `squash_onto_parent` on a fixed `-p` output, and of `BUILD_PARENT` in `config` |
| `.github/workflows/test-build.yml` | After the build, print the layer list and check the parent layers of every `app-*` image |
| `openspec/specs/build-fingerprint/spec.md`, `AGENTS.md` | When it ships: rules folded in, this folder deleted |

`build/docker-squash` (submodule, own repository) does not change. Dockerfiles and hooks do not change.

## Failure cases

| Case | Result |
|---|---|
| Server tag moved between the temporary build and the squash | `check_parent_layers` fails the job, the next run rebuilds |
| Parent digest unknown | One squashed layer, as today |
| The sync misses a path or a mode | Step 3 fails the build, nothing is pushed |
| Server is stale and `10-upgrade` upgrades packages in the app | The upgraded files go into the app layer: correct, only larger. The measured same-run builds had none |
| Ghcr and Docker Hub parents differ | Both come from one index digest, copied by `imagetools create`, so the layer digests are the same |
| Old Docker client without zstd | No change, every image is zstd already |
| Users with the old squashed app cached | One full download at the first pull after the switch |
| Rollout | Every app rebuilds once (about 312 images, 2,008 platform images), like a full rebuild |

## Verify

1. Offline: `tests/run.sh` passes, with the new `squash_onto_parent` and `config` cases.
2. Needs a build, user's approval: `gh workflow run test-build.yml --ref feature/7.1.0-pull -f apps="app-wordpress app-magento" -f php_version=8.5 -f platform=amd64`. It builds the parents from the branch. Check in the log: step 3 passes, the app starts, the app's first layers equal the server's.
3. Needs a registry write, user's approval: Build all on the branch (tag prefix `dev-`, not `dry_run`, which pushes nothing) with `apps="with-apache with-nginx app-wordpress app-magento"`, `php_versions=8.5`. Then read the manifests: the app's first 2 layer digests equal the server's on every platform, and the app layer is at most 2 MB (measured 1.04 MB and 0.42 MB).
4. `Compose test` on the `dev-` images, as root and non-root.

Go if step 3 shows the same layer digests and an app layer of 2 MB or less. Otherwise drop step 1: the gain is only on hosts with more than one image.

## Rollback

Revert the commit. The `layers:parent` key disappears, so every app rebuilds once into one squashed layer. Nothing to clean in the registries.
