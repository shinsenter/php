<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Older framework versions: what is left

## Done

Framework hooks ask the project what it has, WordPress picks its release by PHP, Laravel starts at PHP 5.6, Symfony at 7.2, Sulu and Kirby at 8.2. Rules: spec `helpers`.

## Left

| App | Now | Proposed | Default install |
|---|---|---|---|
| `kirby` | `min=8.2` | 8.1 | 4.x |
| `flarum` | `min=8.3` | 8.1 | 1.8 |

Not verified: that these tags build and `composer create-project` picks those versions.

Before documenting any old version as supported, check its advisories again. On 2026-12-30 only Laravel 12 and 13 had no critical or high advisory against their newest release.
