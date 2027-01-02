<!--
################################################################################
#     Part of shinsenter/php: https://code.shin.company/php
#     Copyright (c) Mai Nhut Tan <shin@shin.company>
#     SPDX-License-Identifier: GPL-3.0-or-later
#     If you reuse it, keep this notice and credit the project.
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
