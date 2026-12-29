<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# PHP images

Each folder holds one image. The build context of all of them is this folder.

| Folder | What it builds |
|---|---|
| [base-php](base-php/) | `shinsenter/php` (`cli`, `zts`, `fpm`), documented in the [main README](../../README.md) |
| [base-os](base-os/) | Debian, Ubuntu and Alpine with s6-overlay |
| [base-s6](base-s6/) | `shinsenter/s6-overlay` binaries |
| [with-apache](with-apache/) | PHP-FPM + Apache |
| [with-nginx](with-nginx/) | PHP-FPM + Nginx |
| [with-f8p](with-f8p/) | FrankenPHP |
| [with-roadrunner](with-roadrunner/) | RoadRunner |
| [common](common/) | Shared fragments, not an image: `os/`, `php/`, `web/` |
