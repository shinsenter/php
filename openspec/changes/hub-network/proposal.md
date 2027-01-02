<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Link the image pages to each other

## Why

A reader of an app page cannot reach its server image, the base image or `rector`.

## What changes

A "Related images" block near the end of each image README, at most five links:

| Page | Links |
|---|---|
| App | its server image, `shinsenter/php`, `rector`, one close app (`wordpress`/`bedrock`, `laravel`/`statamic`) |
| Server image | `shinsenter/php`, the other servers, `rector` |
| `shinsenter/php` | the four servers, the app list, `rector` |
| `base-os`, `base-s6` | `shinsenter/php` |
| `rector` | `shinsenter/php`, `laravel`, `symfony` |

Source of truth: `build/related.txt` (`name: related names`). `tests/run.sh lint` rebuilds each block from it and fails on a difference or a name with no image folder. Line 3 stays. Markdown is outside the fingerprint.

Outside the files: drop the GitHub topic `docker-php-nginx-unit`.

## Tasks

- [x] `build/related.txt` and the lint check
- [x] Blocks in the READMEs
- [ ] After publishing, read three pages on Docker Hub
