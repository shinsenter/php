<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Design

The architecture stays: official `php` image, shared fragments, hooks, `env-default`, squash, fingerprint.
Nothing is restructured. Four local fixes, each testable on its own.

## 1. No systemd on Debian

`common/os-crontab.dockerfile` runs `pkg-add cron`. On Debian trixie, `cron-daemon-common` depends on
`systemd | systemd-standalone-sysusers | systemd-sysusers`, and apt picks the first one.
Install the standalone package together with `cron`, only when `cron-daemon-common` offers that alternative,
so the rule comes from package data and not from a version number.

Evidence: `apt-get -s install --no-install-recommends cron` in `php:8.4-cli` adds `libsystemd-shared`,
`libapparmor1` and `systemd`. With `systemd-standalone-sysusers` it adds only that package (345 KB).
Installed sizes in `shinsenter/phpfpm-nginx:local-php8.6`: `systemd` 13.3 MB, `libsystemd-shared` 6.9 MB.
Alpine is not affected.

The cleanup already deletes `/etc/systemd/*` and `/lib/systemd/*` (`hooks/cleanup/~unneeded-files`),
so systemd cannot run in these images today. `systemctl` and `journalctl` disappear. A later `pkg-add` of a package
that needs systemd still installs it.

## 2. Hash only the fragments a PHP image includes

`get_context_hash` (`build/helpers.sh`) hashes every file below `src/php/` except other servers and top-level
dockerfiles. So `common/os-s6-overlay.dockerfile` and `common/web-shutdown-delay.dockerfile`, which `base-php.dockerfile`
never includes, are part of its fingerprint. Rebuilding it changes the parent digest of every server and app.

Rule: for a Dockerfile that is not `with-*`, leave out each `common/*.dockerfile` that it does not `INCLUDE`.
A Dockerfile that includes none keeps all: `base-s6` gets them through `COPY --from=./base-os`.
Servers keep hashing all of `common/`: they are built on `shinsenter/php`, so the parent digest rebuilds them anyway.
The existing checks in `tests/run.sh fingerprint` stay as they are.

## 3. Verify downloads

- s6-overlay: `<asset>.sha256` on the release (checked on the current one). Old releases such as v3.0.0.0 may have none.
- Apache: `https://downloads.apache.org/httpd/httpd-<version>.tar.gz.sha256`, which redirects to the archive for older releases.

A mismatch fails the build. A checksum that cannot be fetched only logs a warning, so no build that works today breaks.
Cached and direct downloads are both checked.

## 4. Discovery for people and agents who only have the image

Two text lines, no extra file in the image:

- `meta.dockerfile`: `LABEL org.shinsenter.image.llms="https://raw.githubusercontent.com/shinsenter/php/main/llms.txt"`.
  `docker inspect` reads it without running the container. `llms.txt` lists the raw Markdown doc of every image.
- `common/rootfs/etc/welcome.txt`: one `Docs:` line with the same URL, shown in the startup log.

The existing `org.opencontainers.image.*` labels keep their values.

## Rejected / needs owner decision

| Idea | Why not in tasks |
|---|---|
| Generate the self-signed TLS key at first start. Today one private key in `/etc/ssl/site/server.key` is shared by every pull (`os-common.dockerfile`, `mkcert`) | Changes the certificate per container, and needs a writable `/etc/ssl/site`. Docs already say it is for tests only |
| Drop setuid from OS tools (`su`, `mount`, `passwd`, `chsh`, ...) | A non-root user can use them today |
| Drop the `4755` mode of `web-*`, `autorun`, `ownership`, the entrypoint | They are scripts, so Linux ignores the bit: cosmetic. `su-exec` lost it (security fix) |
| Remove `--allow-unauthenticated` from `pkg-add` | Old Debian releases need it, and user repositories without keys would stop working |
| Pin `ghcr.io/shinsenter/su-exec:latest` to a digest | Supply chain gain, but someone must bump it by hand |
| Stop rebuilding all maintained images on each Composer or IPE release | Images would ship older tools |
| Skip comments in the context hash | A heredoc line that starts with `#` is file content, so an image could stay stale |
| Remove PHP headers (9 MB), `gconv`, ICU data, `magic.mgc` | Needed by `phpaddmod`, `iconv`, `intl`, `fileinfo` |
| Default non-root user, fewer extensions, no `curl`/`htop` | Breaking |
