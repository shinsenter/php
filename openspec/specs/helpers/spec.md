<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Helpers and web apps

## Purpose

Opt-in helpers of the web images and the framework hooks of `src/webapps/`. Usage: the image `README.md` and `docs/`.

## Requirements

### Requirement: Unset means unchanged

A helper (`WAIT_FOR`, `WORKER_COMMAND`, `*_AUTO_*`, `WORDPRESS_CRON`) SHALL do nothing while its variable is unset.

### Requirement: Start order

`WAIT_FOR` SHALL hold framework setup until each target answers or `WAIT_FOR_TIMEOUT` passes. Migrations and optimize steps SHALL finish before the web server starts. `WORKER_COMMAND` SHALL run as the app user and restart when it exits.

#### Scenario: Slow database
- **WHEN** the database port opens after the container starts
- **THEN** migrations run after that

### Requirement: Ask the project what it has

A framework hook SHALL detect the console and its commands (`artisan list`, `bin/console` or `app/console`) instead of keeping a version list, so an old project starts without errors.
WordPress below PHP 7.4 SHALL install the newest release that supports that PHP.

#### Scenario: Old Laravel
- **WHEN** a project has no `storage:link` command
- **THEN** the hook skips it

### Requirement: One-off commands

`healthcheck` SHALL check the web server or PHP-FPM with no argument and fail where there is neither. `app-info` SHALL only print. `phpaddmod` SHALL try PIE only for a `vendor/package` name the installer failed on.
