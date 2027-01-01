<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Images describe themselves to deploy tools

## Why

Deploy tools keep their own port, health URL and command presets per image, and the presets drift.

## What changes

Labels `org.shinsenter.deploy.<key>`, documented in `docs/settings.md`. Keys are added, never renamed. No script reads them, and images work without any tool. A missing key means unknown.

| Key | Example | Images |
|---|---|---|
| `http-port` | `80` | web (`EXPOSE` lists several) |
| `health-port`, `health-path` | `2020`, `/readyz` | web |
| `app-user`, `app-path` | `www-data`, `/var/www/html` | all |
| `migrate`, `worker`, `scheduler` | `artisan migrate --force` | `laravel` and children; other apps once the command is tried |

Values are image defaults: a tool reads the container environment first. Stop signal, user and version are already in the image config. One `LABEL` per key (docker-squash). A change rebuilds the images that carry the labels.
