<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

# Images describe themselves to deploy tools

Planned after 7.0.0.

## Why

A deploy tool has to know the port, the health URL and the commands to run beside the web server. Today each tool keeps its own preset per image, and presets drift.

## Rules

- Open and documented in `docs/`. Any tool may read the labels.
- The images work without any tool, and a tool works without the labels.
- Labels only describe. No entrypoint or script reads them, and nothing behaves differently for another image.
- One `LABEL` per line (docker-squash).
- No new label where the image config or an OCI key already says it.

## Already in the image config

| Fact | Where |
|---|---|
| Stop signal | `STOPSIGNAL` |
| Container user | `USER` (root today) |
| Version, source, docs | `org.opencontainers.image.*` |

## New labels

Prefix `org.shinsenter.deploy.`, our own namespace like `org.shinsenter.image.llms`.

| Key | Example | Images |
|---|---|---|
| `http-port` | `80` | web images. `EXPOSE` lists several ports, so it cannot say which |
| `health-port` | `2020` | web images |
| `health-path` | `/readyz` | web images; RoadRunner `/health?plugin=http` |
| `app-user` | `www-data` | all. The user the application runs as |
| `app-path` | `/var/www/html` | all |
| `migrate` | `artisan migrate --force` | `laravel` and its children |
| `worker` | `artisan queue:work` | the same |
| `scheduler` | `artisan schedule:work` | the same |

Values are the image defaults. A variable such as `HEALTH_PORT` or `APP_USER` overrides them, and a tool reads the container's environment first. Commands are what to pass to the image with its entrypoint kept. Other apps get `migrate`, `worker` and `scheduler` only after the command is tried on that image. A missing key means unknown.

## Cost

Labels add no layer. A change to them rebuilds the images that carry them.
