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

| App | Now | Tried | Result on PHP 8.1 (2027-01-02) |
|---|---|---|---|
| `kirby` | `min=8.2` | `getkirby/starterkit:^4` | Kirby 4.9.8 has no critical or high advisory, but pins `phpmailer/phpmailer` 6.10.0, which Composer blocks for medium advisories. The update fails and the site runs the Kirby 4.8.0 bundled in the starter kit, which has critical and high advisories. |
| `flarum` | `min=8.3` | `flarum/flarum:^1.8` | Composer blocks `flarum/core` 1.8.24 for a medium advisory, so no package installs and the site returns HTTP 500. |

Both keep their `min`. Without a version constraint, `composer create-project` on PHP 8.1 picks the newest skeleton (starter kit 5.2.0, Flarum 2.1.2) and then fails on its PHP requirement.

Retry when Kirby 4 ships a newer PHPMailer or Flarum 1.8 gets a fix, and check the advisories again before documenting an old version as supported.
