<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

# Design

## Verified on local images (Docker Desktop, arm64)

| Check | Result |
|---|---|
| `--user 1000:1000`, entrypoint as it is | exit 1 |
| Raw `/init` (s6-overlay 3.2.3.2) as uid 1000, also with `no-new-privileges` | the command runs |
| Entrypoint guard removed, dirs made writable, uid 1000: nginx + PHP 8.6 | http 200, https 200, `/readyz` 200 |
| Same, Apache + PHP 7.0 (`listen.owner` set to a named user) | http 200, https 200 |
| PHP 7.0 with a numeric `listen.owner` | FPM fails: "cannot get uid for user" |
| cli, fpm, rector as uid 1000 | `php` and `composer` run |
| Port 80 as uid 1000 | binds by default; denied with `net.ipv4.ip_unprivileged_port_start=1024` |
| `chmod 4755` shell script as uid 1000 | still uid 1000 |
| BusyBox `crond` as non-root | starts, no job ran in 75 s |
| Debian `cron` as non-root | cannot create its pid file |
| `--read-only` with tmpfs `/run`, `/tmp`, as root | exit 1 today |

The "dirs made writable" runs were simulated: a root shell changed ownership, then `su-exec` to uid 1000 started the entrypoint. Retest on a real build with `--user`.
Not verified: FrankenPHP and RoadRunner (no local image), Kubernetes.

## s6-overlay

Upstream README, "USER directive": limited support; `fix-attrs`, `logutil-service` and the syslogd emulation do not work. We use neither of the first two. Skip `syslogd` when not root.
`/run` is taken over by the setuid helper `s6-overlay-suexec`. If a platform mounts `/run` as root `0777`, the user sets `S6_YES_I_WANT_A_WORLD_WRITABLE_RUN_BECAUSE_KUBERNETES=1`. Do not set it in the image.

## Permissions

At build, before the squash, `chgrp -R 0` and `chmod -R g+rwX` on:

`/usr/local/etc` `/etc/nginx` `/etc/apache2` `/etc/caddy` `/config/caddy` `/data/caddy` `/var/lib/nginx` `/var/lib/apache2` `/var/log` `/var/lock/apache2` `/run` `/var/local` `/etc/ssl/site` `/.composer` `/.wp-cli`

`/var/www` and `APP_PATH` get group `0` and `g+rwx` without recursion, so an empty named volume is writable.

- Group only. Do not give these to `www-data` or to everyone: a PHP process in a root container could then rewrite server config or service scripts.
- `/etc/s6-overlay` stays read-only; non-root does not enable or disable services.
- One squashed layer, so no size cost. Derived images apply the same step.
- Price: the user needs group 0. `--user 33` or `--user 1000:1000` alone gets the error message, not a half-started server.

## Behaviour when `id -u` is not 0

| Step | Non-root |
|---|---|
| Entrypoint | No root check. Stop with a hint about group 0 if `/usr/local/etc` is not writable |
| `APP_USER`, `APP_GROUP`, `APP_UID`, `APP_GID` | Not applied (warn if set to another identity). Export `APP_USER`/`APP_GROUP` as the current name, or the number for a UID not in `/etc/passwd` |
| Timezone links | Skipped; `TZ` still applies |
| `HOME` | `/tmp/home` when missing or not writable |
| `web-do` | `exec "$@"` (also when already `APP_USER`) |
| `web-chown`, `ownership`, fix-ownership hook | Skipped |
| `web-mkdir` | `mkdir -p`, no `-o`/`-g` |
| `php-envvars` config | Remove `listen.owner` and `listen.group` |
| nginx `user`, RoadRunner `server.user`/`group` | Not set |
| Apache `User`/`Group` | Commented out: Apache rejects a UID with no passwd entry even where it ignores them |
| Shell profiles, `with-env @` | Skipped |
| Crontab, SSHD | Skipped with a warning |
| Runtime `pkg-add`, `phpaddmod` | Fail with a message: build a derived image |

A mounted app volume must be writable by the chosen UID or by group 0. The image does not chown it at start.

## Ports, per server

Keep 80, 443, 2020. Docker allows low ports by default. Where the platform does not (`--network host`, some Kubernetes setups), set the safe sysctl `net.ipv4.ip_unprivileged_port_start=0`.
No new `setcap`.

## Where root is still needed

| Feature | Why |
|---|---|
| cron | the daemons switch user per job |
| sshd | creates users, sets passwords and host keys |
| runtime package or extension install | writes system directories |
| changing UID/GID at start | `usermod`, `chown` |

**FrankenPHP does not need root.** Its docs have a "Running as a non-root user" section, and `with-f8p/f8p-install.dockerfile:37` already sets `cap_net_bind_service`.
Trap from Linux file capabilities: with `--cap-drop ALL` and no `NET_BIND_SERVICE`, executing that binary is refused. Users add the capability back. Verify on a build.

## Owner decisions

1. Remove the setuid bit from `su-exec`. Recommended, and worth shipping first as a `fix:`. Non-root users can no longer switch users with it (`docker exec -u root` replaces that). Done.
2. Group 0 rule above, or separate non-root tags (more images and builds; not recommended).
3. Read-only root filesystem is out of scope: it fails as root today too.

## Opt-in

A container is non-root only when the user asks with `--user <uid>:0` (or `user:` in Compose, `runAsUser` and `runAsGroup: 0` in Kubernetes). No new tag, variable or image `USER`. Root containers take the same code paths as today.

## Services an app switches on at start

App hooks call `s6-service <name> enable|disable` (Laravel queue, scheduler, Horizon, Pulse, Reverb; EspoCRM websocket; crontab). Non-root cannot write `/etc/s6-overlay`.

- `s6-service` does nothing and returns 0 for `enable` and `disable` when not root.
- Services stay enabled as built. Each longrun already checks its own switch and takes itself down. Check every service for that check, and add it where it is missing (cron, sshd, EspoCRM websocket).
- WordPress, Nextcloud, Bedrock and EspoCRM jobs need cron, which needs root. Their READMEs say so and show a second container, or running as root.

## Order of work

1. `su-exec` setuid removal (done).
2. Permission step and entrypoint branch, `web-*` utils, `s6-service`.
3. Server hooks: nginx, apache, frankenphp, roadrunner.
4. App hooks.
5. The gate below. Docs only after it passes.

## Gate

On built images, Debian and Alpine, `--user 1000:0`, empty named volume, then a restart:

| App | Must work |
|---|---|
| `laravel` | project created, migration, `/` 200, queue worker and scheduler running |
| `symfony` | project created, `/` 200 |
| `wordpress` | download, installer page 200, upload folder writable |
| `drupal` | project created, installer 200 |
| `phpmyadmin` | login page 200, config written |
| `nextcloud` | installer 200, data folder writable |

No "permission denied" in any log. The same apps still pass as root. Then the showcase doc and its screenshots.
