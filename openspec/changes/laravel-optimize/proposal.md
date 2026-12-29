<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

# Opt-in `LARAVEL_AUTO_OPTIMIZE`

## Why

Laravel's [deployment guide](https://laravel.com/docs/master/deployment) says to run `php artisan optimize` in production. It caches config, events, routes and views. The `laravel` image has no switch for it, so users write a hook.

## What changes

| Variable | Default | Effect |
|---|---|---|
| `LARAVEL_AUTO_OPTIMIZE` | `0` | `1` runs `artisan optimize` at every start, after migrations and `storage:link`, before the web server starts |
| `LARAVEL_AUTO_OPTIMIZE_OPTIONS` | empty | Extra flags, for example `--except=routes` on Laravel versions that have it |

It applies to `laravel` and the images built on it (`bagisto`, `coolify`, `invoiceshelf`, `statamic`).

## Behaviour and limits

- Off by default, so nothing changes for current users.
- It runs at start, not at build, so the cache holds the environment of the running container. A new environment value needs a restart.
- After `config:cache`, `.env` is not loaded and `env()` outside config files returns `null`. The README says so.
- It runs as the application user, like the other `artisan` calls.
- A failure is logged and the container still starts, as with migrations.
- Turning it off does not remove cache files already written into a mounted project. Run `artisan optimize:clear`.
- Starting takes longer. It is meant for production, not for a mounted development folder.

## Not added

- Octane switch: documented with `SUPERVISOR_PHP_COMMAND` in `docs/frankenphp.md`.
- `artisan reload`: a new release is a new container.

## Checked

arm64, 2026-12-30.

| Image | Result |
|---|---|
| `laravel` (PHP 8.6, newest Laravel) | caches written by the app user, `/` 200, new environment value used after restart, `0` writes no cache, a bad option warns and the app still starts |
| `statamic` (8.6) | `/` 200 with `0` and `1` |
| `invoiceshelf` (published, 8.5, hook mounted) | config, events and routes cached, `/installation` 200 |
| `bagisto`, `coolify` | not provable: first-run setup fails with or without the switch, see `KNOWN_ISSUES.md` |
