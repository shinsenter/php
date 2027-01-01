## ADDED Requirements

### Requirement: Unset means unchanged

A helper SHALL do nothing when its variable is not set.

#### Scenario: Default start

- **WHEN** a web image starts without the new variables
- **THEN** it serves as before

### Requirement: Wait for services

`WAIT_FOR` SHALL delay framework setup until each `host:port` accepts a connection, or `WAIT_FOR_TIMEOUT` passes.

#### Scenario: Slow database

- **WHEN** the database opens its port after the container starts
- **THEN** migrations run after that

### Requirement: Worker command

Web images SHALL keep `WORKER_COMMAND` running as the app user, and restart it when it exits.

#### Scenario: Worker exits

- **WHEN** the worker process ends
- **THEN** it starts again

### Requirement: Symfony deploy tasks

The Symfony image SHALL run migrations and `cache:clear` at start only when the matching `SYMFONY_AUTO_*` variable is true.

#### Scenario: Migration on

- **WHEN** `SYMFONY_AUTO_MIGRATION=1` and a migration is pending
- **THEN** it is applied before the web server starts

### Requirement: Health check command

`healthcheck` SHALL check the web server or PHP-FPM of the image with no argument, and SHALL fail where there is neither.

#### Scenario: PHP-FPM down

- **WHEN** PHP-FPM does not answer in an `fpm`, `fpm-nginx` or `fpm-apache` container
- **THEN** `healthcheck` exits non-zero

#### Scenario: CLI image

- **WHEN** `healthcheck` runs in `cli`
- **THEN** it exits non-zero

### Requirement: PIE fallback

`phpaddmod` SHALL try PIE only for a `vendor/package` name that the installer failed on. Other names behave as before.

#### Scenario: Unknown extension name

- **WHEN** a name without `/` cannot be installed
- **THEN** PIE is not run

### Requirement: App info command

`app-info` SHALL print the PHP version, modules, running services, document root and health URL, and change nothing.

#### Scenario: Non-root

- **WHEN** `app-info` runs as a non-root user
- **THEN** it prints the same fields

### Requirement: WordPress real cron

With `WORDPRESS_CRON=1` in a root container, the WordPress image SHALL run due WP-Cron events every minute once WordPress is installed. Without it, or without root, behavior does not change.

#### Scenario: Non-root

- **WHEN** the container runs as a non-root user
- **THEN** it starts and logs that cron does not run
