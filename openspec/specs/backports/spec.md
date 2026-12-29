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

Official `php` images get no fixes after end of life. A version with a folder in `src/php-backports/php<X.Y>/` is recompiled with its patches (`src/php/common/php/php-backports.dockerfile`). Patch table: `src/php-backports/README.md`. Check: `tests/run.sh backports`.

## Requirements

### Requirement: Adding a backport is data only

A new patch SHALL NOT need a change to `php-backports.dockerfile`, `base-php.dockerfile` or `build/config.sh`, and differences between versions SHALL live in patch files and OS suffixes, not in code.

- A folder exists only for a version the official image no longer updates. Remove it, and its table row, if the official image fixes that version.
- A patch is the upstream php-src commit (`<url>.patch`) without `NEWS` and `*.phpt` hunks, and applies with `patch -p1` to the last release of that minor.
- Name `<YYYYMMDD>-<NN>-<name>[.alpine|.debian].patch` (`90` security, `10` build fix). File name order is apply order: never rename, reorder or skip.
- Security patches start with `Backport-Fix:` lines under 80 characters, shown in `php -v`.
- A hand port (no upstream patch for that version) lists every difference in its header, and the user is told it needs review and PHP tests.
- A failing patch stops the build. Never edit a patch or a test to get past it without asking.

#### Scenario: Verify a new patch
- **WHEN** a patch is added
- **THEN** `patch -p1 --dry-run` passes on the source of that exact version before the user is asked to build
