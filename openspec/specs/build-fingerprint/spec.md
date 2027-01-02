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

A published image SHALL carry a fingerprint of everything that changes its content, and SHALL be rebuilt only when it changes (except a security rebuild). An input the fingerprint misses gives a stale image.
An image that is not a server SHALL leave out each `common/*.dockerfile` it does not `INCLUDE`; one that includes none hashes them all.
A version lookup answered by anything but HTTP 200 or 404 SHALL NOT be cached: it would change fingerprints and rebuild images.

#### Scenario: Change one server
- **WHEN** a file in `with-nginx/` changes
- **THEN** only Nginx images and the apps built on them get a new fingerprint

### Requirement: Security rebuild

An image SHALL be rebuilt, with the same fingerprint, when its distro has fixed a HIGH or CRITICAL CVE and its package manager can install the fix now. Only the image with the finding is forced (`cli`, `fpm`, `zts` count as one); children follow their parent digest.
A distro past end of life SHALL NOT be rebuilt for this. The same fixes start at most one build in 7 days. Watch updates passes the targets in `apps` as `<app>:<os>:<version>=<key>`, one target of each key first: the keys in the run name block a repeat, and GitHub cuts the name at 512 characters. `CVE_REBUILD=off` turns it off. A failed scan SHALL NOT block the other builds.

#### Scenario: Fix not installable yet
- **WHEN** the scanner reports a fix that the package manager does not offer
- **THEN** no build starts

### Requirement: Source builds and skips

Nginx and Apache SHALL be built from source; `os` or an empty version is refused.
A build SHALL be skipped, not failed, only when Docker Hub answers 404 for its starting image. An outage or rate limit SHALL NOT skip a build (#469).
`LATEST_PHP` SHALL name the newest PHP whose images build complete.

### Requirement: Few resources

A run SHALL look up and download each input once, run no job without work, and set `timeout-minutes` on every job. After a workflow change `tests/tools/workflow-check.sh` MUST exit 0.
A failed digest lookup SHALL fail the job: read as "not ready", the tags would never be published.
Build all SHALL plan each group of images once per PHP version (`plan_images`), and start a build job only for a platform that needs one. A group is planned after the groups it is built on, so it reads the new parent digests.

### Requirement: Partial builds and dry runs

`apps` of Build all SHALL take the names `tests/build-test.sh` takes, refuse an unknown one, and build only those (parents come from the registry). Empty builds everything.
`dry_run` SHALL build the selected images and write nothing to a registry or Docker Hub. Only a dry run takes `tag_prefix`. Each description of the manual form SHALL fit in 30 characters, or the Run button falls off a phone screen.

#### Scenario: Test one app
- **WHEN** `apps` is `app-laravel`
- **THEN** only Laravel images are built, on the published `fpm-nginx`

### Requirement: Newest versions

Actions and upstream images SHALL follow a moving tag, not a digest, so rebuilds pick up upstream fixes; decline a scanner's request to pin. Where an action has no major tag (`sigstore/cosign-installer`), use the exact latest tag and let Dependabot raise it.

### Requirement: Security scope

A release SHALL be judged on what the images contain: OS, PHP, servers, bundled tools. App source is installed at container start, and its advisories are the user's.

#### Scenario: Composer refuses the newest app dependencies
- **WHEN** security advisories refuse `composer update` at first start
- **THEN** the upstream `composer.lock` is installed and one log line says to run `composer audit`
