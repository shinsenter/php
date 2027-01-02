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

What `build/` and `.github/workflows/` must keep true. Checks: `tests/run.sh config|fingerprint|helpers|updates`, and `tests/tools/workflow-check.sh` after a workflow change.

## Requirements

### Requirement: Fingerprint

A published image SHALL carry a fingerprint of everything that changes its content, and SHALL be rebuilt only when it changes (except a security rebuild). An input the fingerprint misses gives a stale image.
An image that is not a server SHALL leave out each `common/*.dockerfile` it does not `INCLUDE`; one that includes none hashes them all.

### Requirement: Shared layers

`cli`, `fpm`, `zts` and the OS bases SHALL be squashed into one layer. A server, app or utility SHALL be squashed onto the exact parent it was built on (pinned by digest when Docker Hub knows it), so a host that has the parent pulls only one more layer.
The cleanup hooks SHALL still run on the whole image, and the new layer SHALL hold the same files as a one-layer squash. When the image cannot share the parent's layers (parent moved, parent without a shell, pushed blobs differ), the build SHALL fail, not fall back to one layer.

### Requirement: Security rebuild

An image SHALL be rebuilt, with the same fingerprint, when its distro has fixed a HIGH or CRITICAL CVE and its package manager can install the fix now. Only the image with the finding is forced (`cli`, `fpm`, `zts` count as one); children follow their parent digest.
A distro past end of life SHALL NOT be rebuilt for this. The same fixes start at most one build in 7 days. `CVE_REBUILD=off` turns it off. A failed scan SHALL NOT block the other builds.

### Requirement: Latest PHP

`LATEST_PHP` SHALL name the newest PHP whose images build complete.

### Requirement: Dry runs

A `dry_run` of Build all SHALL write nothing to a registry or Docker Hub. Each input description of the manual form SHALL fit in 30 characters, or the Run button falls off a phone screen.

### Requirement: Newest versions

Actions and upstream images SHALL follow a moving tag, so rebuilds pick up upstream fixes; decline a scanner's request to pin a digest. Where an action has no major tag (`sigstore/cosign-installer`), use the exact latest tag and let Dependabot raise it.

### Requirement: Security scope

A release SHALL be judged on what the images contain: OS, PHP, servers, bundled tools. App source is installed at container start, and its advisories are the user's.
