<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Security backports

## Purpose

Official `php` images get no fixes after end of life. A version with a folder in `src/php-backports/php<X.Y>/` is recompiled with its patches. Naming, apply order, `Backport-Fix:` lines and the patch table: `src/php-backports/README.md`. Check: `tests/run.sh backports`.

## Requirements

### Requirement: Patches

- A folder exists only for a version the official image no longer updates. Remove it, and its table rows, if the official image fixes that version.
- A patch is the upstream php-src commit (`<url>.patch`) without `NEWS` and `*.phpt` hunks, and applies with `patch -p1` to the last release of that minor.
- A hand port (no upstream patch for that version) lists every difference in its header, and the user is told it needs review and PHP tests.

#### Scenario: Verify a new patch
- **WHEN** a patch is added
- **THEN** `patch -p1 --dry-run` passes on the source of that exact version before the user is asked to build
