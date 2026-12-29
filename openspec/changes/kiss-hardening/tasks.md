<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Tasks

Do them in order. Run `tests/run.sh` after each. Ship together: the images rebuild once.

## 1. No systemd on Debian

- [x] Files: `src/php/common/os-crontab.dockerfile`. When `cron` is installed on apt and
  `apt-cache depends cron-daemon-common` lists `systemd-standalone-sysusers`, install both in the same `pkg-add`
  (for example through `APT_PACKAGES`). Do nothing extra otherwise.
- Gain: about 20 MB installed on Debian trixie images.
- Verify: `tests/run.sh lint`. After an approved build (`tests/build-test.sh '' cli 8.4`, plus Alpine and one old
  Debian such as `cli 7.4`): the build log shows no `systemd` package, `getent group crontab` works,
  a job runs with `ENABLE_CRONTAB=1`, and `pkg-add` still logs no error.
- Risk: low to medium. `pkg-add` hides apt failures, so check `has-cmd crond` in the built image.

## 2. Narrower PHP fingerprint

- [x] Files: `build/helpers.sh` (`get_context_hash`), `tests/run.sh` (add checks to `test_fingerprint`, keep the others).
  Rule in `design.md` part 2. Update the comment above the function.
- Gain: a change to `os-s6-overlay` or `web-shutdown-delay` no longer rebuilds the PHP images;
  a PHP-only fragment no longer rebuilds `base-os` and `base-s6`.
- Verify: `tests/run.sh fingerprint`. New checks: `common/os-s6-overlay.dockerfile` changes nginx but not base,
  `common/web-shutdown-delay.dockerfile` the same, `common/php-ini-directives.dockerfile` changes base,
  and a `common/rootfs` file changes both.
- Risk: medium. A missed fragment means a stale image. Match nested `INCLUDE` lines if one is ever added.

## 3. Check the s6-overlay checksum

- [x] Files: `src/php/common/os-s6-overlay.dockerfile` (`untar`), `build/helpers.sh` (`cache_s6_sources`, cache the `.sha256` too).
- Gain: a corrupt or swapped archive fails the build instead of running as root in the image.
- Verify: confirm the `.sha256` assets exist on the current release. `tests/run.sh lint`, `helpers`. Approved build of one server image;
  a wrong checksum must fail it.
- Risk: low. The heredoc runs with `set -e` but without `pipefail`: download to a file, check, then extract.

## 4. Check the Apache checksum

- [x] Files: `build/helpers.sh` (`cache_apache_source`), `src/php/with-apache/apache-build` (direct download).
- Gain: same as task 3, the archive can come from a CDN mirror while the checksum comes from apache.org.
- Verify: `tests/run.sh lint`, `helpers`. Approved build `tests/build-test.sh '' with-apache 8.4`.
- Risk: low. Note that the Apache build retries and fails on purpose: a mismatch must stop it, not retry without HTTP/2.

## 5. Discovery label and welcome line

- [x] Files: `src/php/meta.dockerfile` (one `LABEL`), `src/php/common/rootfs/etc/welcome.txt` (one `Docs:` line).
  Exact values in `design.md` part 4. `llms.txt` at the repo root already exists.
- Gain: usage docs can be found from a pulled image, under 200 bytes.
- Verify: `tests/run.sh`. After an approved build, `docker inspect --format '{{index .Config.Labels "org.shinsenter.image.llms"}}'`
  prints the URL, also after the squash, and the greeting shows the line.
- Risk: low. The URL resolves only after the merge to `main`.

Tasks 1 to 5 are coded and pass the offline tests. Their "approved build" checks are still open.

## 6. Close

- [ ] `tests/run.sh` passes. With approval, build Debian and Alpine `fpm-nginx` and compare `docker images` sizes with the published tags.
- [ ] After the merge, fold `specs/` into `openspec/specs/` and move this folder to `openspec/changes/archive/`.
