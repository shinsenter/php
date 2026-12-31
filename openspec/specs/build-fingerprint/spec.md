<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Build and fingerprint

## Purpose

What `build/` and `.github/workflows/` must keep true. How they do it is in the code. Checks: `tests/run.sh config|fingerprint|helpers|updates`.

## Requirements

### Requirement: Fingerprint

Each published image SHALL carry a fingerprint of everything that changes its content, and SHALL be rebuilt only when it changes. A build input that the fingerprint misses gives a stale image.

#### Scenario: Change one server
- **WHEN** a file in `with-nginx/` changes
- **THEN** only Nginx images and the apps built on them get a new fingerprint

### Requirement: Source builds and skips

Nginx and Apache SHALL be built from source; `os` or an empty version is refused.
A build SHALL be skipped, not failed, only when Docker Hub answers 404 for the image it starts from. An outage or a rate limit SHALL NOT skip a build (#469).
`LATEST_PHP` SHALL name the newest PHP whose images build complete.

#### Scenario: Missing official variant
- **WHEN** Docker Hub answers 404 for a new PHP variant
- **THEN** that build is skipped and the other servers and apps still build

### Requirement: Few resources

Workflows SHALL look up and download each input once per run, run no job without work, and set `timeout-minutes` on every job.
After a workflow change `tests/tools/workflow-check.sh` MUST exit 0.

#### Scenario: Image already up to date
- **WHEN** the published fingerprint matches
- **THEN** the image is not built

### Requirement: Partial builds

The `apps` input of Build all SHALL take the names that `tests/build-test.sh` takes (`base-os`, `base-s6`, `cli`, `fpm`, `zts`, `with-*`, `utl-*`, `app-*`) and refuse an unknown name. Only the named images SHALL be built; a parent that is not named comes from the registry.
An empty `apps` SHALL build everything, so the default run and Watch updates behave as before.

### Requirement: Dry runs

The `dry_run` input of Build all SHALL build the selected images, up to date or not, and write nothing to a registry or to Docker Hub. Only a dry run takes `tag_prefix`; parent images with that prefix must already be published.

#### Scenario: Test one app
- **WHEN** `apps` is `app-laravel`
- **THEN** only Laravel images are built, on the published `fpm-nginx`

### Requirement: Newest versions

Actions and upstream images SHALL follow a tag that moves to new releases, not a digest. Where an action has no major tag (`sigstore/cosign-installer`), use the exact latest tag; Dependabot raises it, also inside `.github/actions/*`.

#### Scenario: Scanner asks for a pinned digest
- **WHEN** a scan suggests pinning an image to a digest
- **THEN** it is declined, so that rebuilds keep picking up upstream fixes

### Requirement: Security scope

A release SHALL be judged on what the published images contain: OS, PHP, servers and bundled tools. Webapp images ship no framework source. An app is installed when the container starts, and its advisories are for the user to manage.

#### Scenario: Composer refuses the newest app dependencies
- **WHEN** `composer update` is refused by security advisories at first start
- **THEN** the upstream `composer.lock` is installed, and one log line tells the user to run `composer audit`
