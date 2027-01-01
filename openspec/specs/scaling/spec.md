<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Scaling

## Purpose

Run-time contract of the web images (`fpm-nginx`, `fpm-apache`, `roadrunner`, `frankenphp`) behind a load balancer. Usage and platform examples are in `README.md` and `docs/traefik.md`. Checks: `tests/run.sh defaults` (trusted proxies and health URLs).

## Requirements

### Requirement: Health endpoints

Web images SHALL answer health checks on `HEALTH_PORT` (default `2020`), on all addresses, not in `EXPOSE`.
`HEALTH_CHECK_URL` SHALL hold the full liveness address. Images SHALL NOT set a Docker `HEALTHCHECK`, because a first start can take minutes.

| Image | Liveness | Readiness |
|---|---|---|
| nginx, apache | `/healthz`, no PHP | `/readyz`, PHP-FPM ping |
| frankenphp | `/healthz` | `/readyz` |
| roadrunner | `/healthz`, HTTP plugin | `/readyz`, HTTP plugin ready |

RoadRunner has no `/healthz`, so a small `s6-tcpserver` service answers on `HEALTH_PORT` and forwards to the RoadRunner status server on `127.0.0.1:2114`. The older `/health?plugin=http` and `/ready?plugin=http` URLs SHALL keep answering with the same status codes.

Why a separate port: it does not depend on `Host`, HTTPS redirects or app routes, and a public load balancer cannot reach it.

The `onlive` hook SHALL run once, only after `healthcheck` passes, so it never acts on a server that answers with errors. After 60 s without a pass it is skipped. `ONLIVE_WAIT_CODES` keeps the wait on HTTP codes for a server that cannot be healthy yet.

#### Scenario: Container starts
- **WHEN** the bootstrap is still creating a project
- **THEN** `/healthz` does not answer yet

#### Scenario: App answers 500 at start
- **WHEN** `/healthz` never passes within 60 s
- **THEN** the `onlive` hook does not run, and one line says so

### Requirement: Proxy trust

No proxy SHALL be trusted while `TRUSTED_PROXIES` is empty. Forwarded headers SHALL be honored only from a listed proxy, on Nginx, Apache and FrankenPHP (`private` = `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`, `fd00::/8`). The client address SHALL be the last `X-Forwarded-For` entry that is not a listed proxy.

RoadRunner SHALL NOT enable `proxy_ip_parser`: it takes the first `X-Forwarded-For` entry and also believes `Forwarded`, so a client can forge its address.

#### Scenario: Forged header
- **WHEN** a direct client sends `X-Forwarded-Proto: https`
- **THEN** `$_SERVER['HTTPS']` is not set

### Requirement: Keep-alive and stop

The idle keep-alive of Nginx and Apache SHALL stay longer than that of the proxy in front (default 120 s), or the proxy answers 502.
Nginx SHALL NOT keep FastCGI connections to PHP-FPM open (`fastcgi_keep_conn off`): an idle one holds an FPM child, and other requests wait for it.
`PHP_LISTEN` SHALL never keep a web server from starting. Nginx reaches PHP-FPM on the socket or on `127.0.0.1:9000`; Apache on the socket or the TCP address in `PHP_LISTEN`.
On `SIGTERM` the container SHALL wait `SHUTDOWN_DELAY` (default `0`), then let running requests finish, and stop the web server before PHP-FPM.

#### Scenario: Stop with a delay
- **WHEN** `SHUTDOWN_DELAY=5` and the container gets `SIGTERM`
- **THEN** the servers stop after 5 s without cutting requests

### Requirement: Load balancer labels

Web images SHALL carry `traefik.enable=true`; `phpmyadmin` and `coolify` SHALL carry `traefik.enable=false`, so admin tools are routed only on opt-in.
RoadRunner load balancer checks SHALL use `/health`, never `/ready`, which answers 503 while all workers are busy.

#### Scenario: Admin tool behind Traefik
- **WHEN** `phpmyadmin` starts with no extra label
- **THEN** Traefik does not route it
