<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Older versions of Kirby and Flarum

## Why

Both keep their PHP minimum in `build/config.sh` (tried on PHP 8.1, 2027-01-02):

| App | Minimum | Blocked by |
|---|---|---|
| `kirby` | 8.2 | Kirby 4 pins a `phpmailer/phpmailer` with medium advisories, so the update fails and the Kirby 4.8.0 of the starter kit runs, which has critical and high ones |
| `flarum` | 8.3 | `flarum/core` 1.8 has a medium advisory, so nothing installs and the site returns HTTP 500 |

## Left

- [ ] Retry when Kirby 4 ships a newer PHPMailer or Flarum 1.8 gets a fix. Before PHP 8.1 the project needs a version constraint (`^4`, `^1.8`), and the advisories must be checked again.
