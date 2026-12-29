<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Layout of src/ (approved and applied)

"Today" below means before the move. The unused utils stay.

## What is wrong today

Image entry points and server folders are consistent. The disorder is in `src/php/common/`, which mixes what every
image needs (OS layer), what only PHP needs and what only web servers need.

## Every file in src/php today

| File(s) | Role | Used by | Proposed home |
|---|---|---|---|
| `base-php`, `base-os`, `base-s6` `.dockerfile` | image entry points | `build/config.sh` | stay |
| `with-{apache,nginx,f8p,roadrunner}.dockerfile` | image entry points | `build/config.sh` | stay |
| `<name>/README.md` (`base-os`, `base-s6`, `with-*`) | Docker Hub docs, rendered by GitHub per folder | `config.sh` (`BUILD_README`) | moved from `<name>.md` |
| `meta.dockerfile` | labels and build args; copied into app contexts | every image, `helpers.sh` | stay |
| `.dockerignore` | context filter | Docker | stay |
| `with-*/` (`*-install`, `*-config`, `*-build`, `rootfs/`) | one server each | its `with-*.dockerfile` | stay |
| `common/os-common`, `os-crontab`, `os-s6-overlay` `.dockerfile` | OS layer | base images, servers | `common/os/` |
| `common/docker-php-entrypoint` | entrypoint of every image | `os-common` | `common/os/` |
| `common/patches/{distro,middleware}-patch` | build-time OS fixes | `os-common`, `php-backports`, `helpers.sh` | `common/os/patches/` |
| `common/rootfs/etc/hooks/**`, `etc/welcome.txt`, `license`, `startup/99-greeting` | boot, cleanup and greeting | run time, squash | `common/os/rootfs/` |
| `common/rootfs/usr/local/utils/*` (37 files) | shell helpers on `PATH` | hooks, dockerfiles, users | `common/os/rootfs/` |
| `common/php-extensions`, `php-ini-directives`, `php-backports` `.dockerfile` | PHP only | `base-php` | `common/php/` |
| `common/shell-php/{php-envvars,phpaddmod,phpdelmod}` | PHP commands | `php-extensions` | `common/php/shell-php/` |
| `common/web-shutdown-delay.dockerfile` | web servers only | the four `with-*` | `common/web/` |
| `helper_cache/`, `php-backports/` (ignored by git) | written by the build | workflows, `config.sh` | stay, never committed |

A few PHP steps stay inside the shared `rootfs` (`00-php-config`, `10-php-source`, parts of `10-create-project`).
They share hooks with the OS steps, so splitting them risks changing behavior. Leave them.

## Unused or misplaced

| Item | Evidence | Advice |
|---|---|---|
| `utils/os-name`, `utils/vergte` | no caller in `src`, `build`, `tests`, `.github` or any doc | owner decides: they are on `PATH`, users may call them |
| `utils/web-wipe` | no caller either, and it is setuid root (`os-common`, `chmod 4755 .../web-*`) | remove, or drop the setuid bit. Owner decides |
| `src/webapps/{invoiceshelf,sulu}/meta.dockerfile` | ignored local copies that differ from the source | delete locally, see task 5 |
| `src/rust/_OUTPUTS/work/` | empty folders, no files | delete locally |
| `src/dummy.dockerfile`, `dummy.md` | context for jobs that only publish a README (`config.sh`, `DUMMY=1`) | keep, used |

## Current and proposed tree

```
src/php/common/                      src/php/common/
  os-common.dockerfile                 os/
  os-crontab.dockerfile                  os-common, os-crontab, os-s6-overlay (.dockerfile)
  os-s6-overlay.dockerfile               docker-php-entrypoint
  docker-php-entrypoint                  patches/  rootfs/
  patches/  rootfs/                    php/
  php-backports.dockerfile               php-backports, php-extensions, php-ini-directives (.dockerfile)
  php-extensions.dockerfile              shell-php/
  php-ini-directives.dockerfile        web/
  shell-php/                             web-shutdown-delay.dockerfile
  web-shutdown-delay.dockerfile
src/rust/        (empty)             src/rust/   <name>.dockerfile, <name>.md, versions.sh
```

Everything else in `src/` stays. Entry points do not move: the folder of a dockerfile is its build context.

## Paths to change

| Where | What |
|---|---|
| `base-php`, `base-os`, `with-*` `.dockerfile` | `INCLUDE ./common/...` lines |
| fragments under `common/` | `ADD`, `COPY` and `--mount source=./common/...` |
| `build/helpers.sh` | `get_context_hash` (the narrow rule reads `common/*.dockerfile` and `^INCLUDE ./common/name`), the module list path, comments |
| `build/config.sh` | `php-backports.dockerfile` path, comments |
| `tests/run.sh`, `tests/ownership-test.sh` | paths under `src/php/common` |
| `AGENTS.md`, specs `backports` and `build-fingerprint`, `CONTRIBUTING.md`, `docs/`, `llms.txt` | any `common/` path |
| workflows | none: they use `src/**` |

Check with `git grep -n 'common/'` after the move.

## Effect

- Image content: identical. Same files, same destinations, same layer order. Only the source paths differ.
- Fingerprints: every one changes, because paths and dockerfiles are hashed. One full rebuild.
  Ship it in the same release as `kiss-hardening` to pay that once.
- Not proven without a build. Compare one image per server before and after (`docker export`, file list and checksums).

## A second base: Rust

What exists: nothing in `7.x`. The local branch `rust` (2 commits, no history shared with `7.x`) holds
`src/rust/{builder,runtime-distroless,runtime-slim}.dockerfile`, `versions.sh` and the change `rust-base-images`.
Its images take no hooks, utils or entrypoint from the PHP side.

So the only seam needed is in the build scripts. `common/` does not move out of `src/php` for it.

| Step | File |
|---|---|
| Copy the draft files, do not merge the unrelated history | `git checkout rust -- src/rust openspec/changes/rust-base-images` |
| One `rust-*)` case: image name, dockerfile, tags, upstream digest in the fingerprint | `build/config.sh` |
| Version list as data | `src/rust/versions.sh`, sourced by `config.sh` |
| One build job | `.github/workflows/build-all.yml` |
| Docs and index | `src/rust/<name>.md`, `llms.txt`, `README.md` |
| Offline checks | `tests/run.sh` |

`config.sh` assumes a PHP version today (the third argument, tags, `is_outdated_php`). The Rust case must set its
own tags and leave `PHP_VERSION` empty, as `base-os` does. That is one branch per family, none per version.
`tests/build-test.sh` and the reusable workflows take the result from `config.sh`. Unverified until tried.

If a later base does need the OS layer, it can `INCLUDE` from `src/php/common/os/` only after that folder moves to a
shared context. Do that when it happens, not now.

## One folder per image (approved and applied, replaces "Entry points do not move" above)

Each `src/php/<name>/` holds `<name>.dockerfile` and `README.md`; the build context stays `src/php`, set in `build/config.sh`.
`tests/build-test.sh` copies the Dockerfile into the context for docker-squash, which uses the folder of the file.
`base-s6` includes the fragments of `base-os` itself: an imported Dockerfile resolves `INCLUDE` from its own folder.
