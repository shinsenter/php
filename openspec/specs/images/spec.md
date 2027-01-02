<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Images

## Purpose

What every published image keeps true, whatever its server or app. Check: `tests/run.sh lint`; the rest needs a built image.

## Requirements

### Requirement: Non-root

An image SHALL start as any UID in group 0 (`--user <uid>:0`) and behave as before as root. Without group 0 it SHALL stop and say how to add it.
Write access for non-root SHALL be given to group 0 only, never to `APP_USER` or to everyone: PHP in a root container could then rewrite server config or service scripts.
Root-only steps (cron, SSH, changing UID/GID, package installs) SHALL be skipped or fail with a message.
A project binary SHALL NOT be setuid, `su-exec` included.

#### Scenario: Unknown UID
- **WHEN** a web image starts with `--user 123456:0`
- **THEN** it serves HTTP, HTTPS and the health port

### Requirement: Deploy labels

Images SHALL describe themselves to deploy tools with `org.shinsenter.deploy.<key>` labels, one `LABEL` per key, listed in `docs/settings.md`. Keys SHALL only be added, never renamed. The values are image defaults, and no script reads them. `tests/run.sh lint` fails on a key missing from the table.

### Requirement: Debian without systemd

Debian images SHALL NOT install `systemd` for the `sysusers` dependency of `cron` (about 20 MB).

### Requirement: Docs found from the image

PHP and app images SHALL carry the label `org.shinsenter.image.llms` with the raw URL of `llms.txt`, which links the doc of every published image.

### Requirement: Verified archives

The s6-overlay and Apache archives SHALL match their published SHA-256. A mismatch fails the build; a missing checksum only warns.

### Requirement: Test certificate per container

While `/etc/ssl/site/server.crt` is the one built into the image (SHA-256 in `/usr/local/share/site-cert.sha256`), `site-cert` SHALL replace the pair with a new key at server start. A mounted or read-only `/etc/ssl/site`, or any other certificate, SHALL stay untouched by `site-cert`. A failure SHALL keep the built-in pair and never stop the container. DH parameters SHALL be the static RFC 7919 `ffdhe2048` file, never generated at build time.
