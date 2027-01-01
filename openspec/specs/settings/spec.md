<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# PHP settings

## Purpose

Run-time contract of the `PHP_*` variables, written to ini and FPM files by `src/php/common/php/shell-php/php-envvars`. Variable list: `docs/settings.md`. Check: `tests/run.sh defaults|properties`. A change here is tested on every PHP version from 5.6, `fpm`, `zts` and `cli`, Debian and Alpine, `ALLOW_RUNTIME_PHP_ENVVARS` on and off: one version passing proves nothing for the others.

## Requirements

### Requirement: Runtime variables are opt-in

`PHP_*` values SHALL be read at container start. With `ALLOW_RUNTIME_PHP_ENVVARS=1` the files SHALL keep `${VAR}` references, so a later value applies.
An `E_*` expression in `error_reporting` or `intl.error_level` SHALL be evaluated at start, also with runtime variables: PHP cannot expand it from a variable and reads 0.

#### Scenario: Default error level
- **WHEN** runtime variables are on and `PHP_ERROR_REPORTING` is the default expression
- **THEN** `error_reporting()` is not 0

### Requirement: Values arrive unchanged

A value SHALL reach PHP byte for byte, or PHP SHALL keep every other setting. Values the ini parser reads as syntax (also `on`, `off`, `none` among other words) SHALL be quoted; plain text, a lone keyword and user-quoted values SHALL NOT be.
A value SHALL never run as a shell command.

#### Scenario: Parenthesis in a value
- **WHEN** `PHP_USER_AGENT` holds `(`
- **THEN** `ini_get` returns it and later settings still apply

### Requirement: Pool settings stay in their pool

`PHP_*` FPM variables SHALL apply only to the pool `PHP_POOL_NAME` (default `www`). Other pools SHALL keep what FPM read from their files, container defaults not forced. Writing the files again SHALL give a config FPM accepts.

### Requirement: A wrong config stops the container

When the servers start (no command of your own, `php-fpm`, or `KEEP_S6_SERVICES`), `hook --strict config-test` SHALL run once, after the server hooks and before the services start. It runs the executable files in `/etc/hooks/config-test/`, then in `$APP_PATH/hooks/config-test/`, in name order, and stops at the first failure: PHP (an ini file it cannot parse), PHP-FPM (`php-fpm -t`), then the test each web server image ships, then your own checks. A failure SHALL stop the container with the error and exit code 1. Without `--strict`, a hook still runs all its scripts. It SHALL NOT skip, replace or repair the config. A valid config never stops the container, and a command of your own runs without the test.

### Requirement: Boot hooks load the environment

A hook that runs `composer` SHALL run it through `with-env`. Hooks do not have the wrappers of `/usr/local/aliases` on `PATH`, and with runtime variables on, PHP without the environment reads `memory_limit` 0: Composer crashes.
A `php -r` call that only needs stdout needs no `with-env`.

### Requirement: The generator parses on every PHP

The script inside `php-envvars` SHALL parse on PHP 5.6 (no `??`). The image build SHALL fail when it does not.
