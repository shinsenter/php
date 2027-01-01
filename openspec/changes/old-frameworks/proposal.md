<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Old framework versions in the webapp images

## Goal

An app image also runs an existing project on an older framework version, down to
Laravel 4, with no errors at startup. Tag names and newest versions behave as before.

Two levels:

- **Supported**: the version has no known serious advisory. We may document it.
- **Runs**: the container starts it cleanly. We do not advertise it.

## Security status (checked 2026-12-30)

Sources: [Packagist advisories API](https://packagist.org/api/security-advisories/?packages[]=laravel/framework)
(same URL per package), [endoflife.date](https://endoflife.date),
[WordPress stable-check](https://api.wordpress.org/core/stable-check/1.0/).
"Serious" means critical or high against the newest release of that major.

**Laravel 4 is not safe.** The newest 4.2 release matches 45 advisories, including
critical ones such as [CVE-2026-114509](https://github.com/laravel/framework/security/advisories/GHSA-f9x3-7vq9-cph6),
and it gets no fixes. Laravel 5 to 9 are also open to critical or high advisories,
10 and 11 to high ones. Only 12 and 13 are clean. Old Laravel is "runs" only.

| App (by popularity) | Oldest supported | PHP tag | Older versions |
|---|---|---|---|
| WordPress | 4.7, latest patch of its branch | 5.6+ | 4.6 is flagged insecure |
| Laravel | 12 | 8.2+ | 4 to 11: runs only |
| Symfony | 5.4 | 7.2+ | 2.8, 3.4, 4.4 have high CVEs: runs only |
| Drupal | 10.6 (end of life 2026-12) | 8.1+ | 9 and below: critical |
| Joomla | 5 (from memory of end-of-life dates, 4 ended 2025-10) | 8.1+ | not advertised |
| PrestaShop | 8.2 | 7.2+ | 1.7: critical |
| phpMyAdmin | 5.2 | 7.2+ | 4.9: CVE-2022-0813 |
| Shopware | 6.6 | 8.2+ | not checked |
| CakePHP | 4.6 | 7.4+ | 3 and below: critical |
| CodeIgniter | 4.7 | 8.2+ | not checked |
| Craft CMS | 4.18 (end of life 2026-04) | 8.0+ | 3 and below: high |
| Statamic | 5 | 8.2+ (unverified) | 4 and below: critical |
| Kirby | 4.9 | 8.1+ | 3: critical |
| Grav | 2 | 8.3+ | 1.7: critical |
| Flarum | 1.8 | 8.1+ (unverified) | not checked |
| Sulu | 2.6 | 8.2+ | 1.x: high |
| Matomo | 5 (4 is end of life) | 7.2+ | not advertised |
| Mautic | 6 (5.2 ended 2026-06) | 8.1+ | 4: critical |
| Yii | 2.0.56 | 7.4+ | older 2.0.x: not checked |
| Flight | 3 | 7.4+ | 1, 2: critical |
| Bagisto | 2 | 8.4+ | 1: critical |

Magento, Nextcloud, EspoCRM, Coolify, InvoiceShelf, Hyperf, Spiral, Tempest: no
change. Old-version security was not checked for them, except Spiral 2 (critical).

## `min` in `build/config.sh`

A lower `min` must keep a safe default install. Where no safe version exists for
that PHP, the new tag installs nothing by default and says so in the log.

| App | Now | Proposed | Why | Default install | When |
|---|---|---|---|---|---|
| laravel | 8.0 | 5.6 | run Laravel 4 to 7 code | none below PHP 8.0 | before freeze |
| symfony | 8.4 | 7.2 | 5.4 and 6.4 are clean | skeleton 5.4 (7.2 to 8.0), 6.4 (8.1), 7.4 (8.2, 8.3) | before freeze |
| sulu | from symfony (8.4) | own `min=8.4` | must not follow symfony down | unchanged | before freeze |
| sulu | 8.4 | 8.2 | 2.6 is clean | 2.6 | 7.0.1 |
| kirby | 8.3 | 8.1 | 4.9 is clean | 4.x (8.1), 5.x (8.2) | 7.0.1 |
| flarum | 8.3 | 8.1 | 1.8 is clean | 1.8 | 7.0.1 |
| all others | | unchanged | no safe older version, or the default is a "latest" download | | |

Not proven until built: that each new tag builds, that its modules and tools
install on that PHP, and that `composer create-project` picks the versions above.
The old `laravel` and `symfony` tags on Docker Hub (last pushed 2026-08-12) suggest
they can build.

Existing tags: `laravel` 8.0 and 8.1 keep installing what they install today
(Laravel 9 and 10, both with open advisories). Building below the old `min` again
refreshes the stale tags of the same name. For Laravel below 8.0 that stops their
automatic install, so the owner should confirm it.

### CI cost

- New images: laravel 5.6 to 7.4 (10 PHP/OS pairs), symfony 7.2 to 8.3 (14 pairs),
  three platforms each, so 72 build jobs.
- At about 1.0 to 1.5 minutes per app build job (run 52613232853), about 70 to 110
  job-minutes for the first build. Emulated `arm/v7` may make it higher.
- After that, PHP 8.2 and older rebuild only when the official image changes.
  Symfony 8.3 adds 6 builds, about 8 job-minutes, to each full run.
- Prepare jobs already run for skipped versions, so none are added.

## Design

One rule: ask the project what it has. No framework version lists.

### Laravel (`init-laravel`)

- Do nothing with artisan unless `$APP_PATH/artisan` exists.
- Read `artisan list --raw` once. Run `key:generate`, `migrate`, `storage:link`
  and `optimize` only if listed (`storage:link` starts at 5.3).
- Pass `--force` to `migrate` only if `migrate --help` shows it.
- `queue:work`: pass `--daemon` if its help lists it, or old workers exit after one
  job (unverified).
- `schedule:work`, `horizon`, `pulse`, `reverb` already check for their command.
  Old projects can use `ENABLE_CRONTAB` with `schedule:run`.
- PHP below 7.2: `phpaddmod mcrypt` in the image, needed by Laravel 4.

### Symfony

- `console` and `symfony` use `bin/console` if present, else `app/console`.
- Symfony 2 layout: the image sets `DOCUMENT_ROOT_FALLBACK=web`. `app-root` uses it
  only when `public/` is missing and `web/` has `app.php` or `index.php`.
  `web/.htaccess` handles `app.php`. This one can wait for 7.0.1.
- Deploy tasks run only if the console exists and `list --raw` shows the command.

### WordPress

- PHP below 7.4: ask `api.wordpress.org/core/version-check/1.7/?php=X.Y` and
  download the highest offer whose `php_version` fits (today 6.2 for 5.6, 6.5 for
  7.0, 6.9 for 7.2). PHP 7.4 and newer download the latest, as before. If the
  request fails, keep today's behaviour.
- WP-Cron runs only after `wp core is-installed`.

## Must be in before the freeze

1. Laravel command guards and `app/console` detection.
2. WordPress version by PHP.
3. `min` for laravel and symfony, with `sulu:min=8.4`.

Everything marked 7.0.1 waits. If item 3 cannot be tested in time, ship 1 and 2.

## Test matrix

Needs local or CI builds, so ask before running them.

| App | Project | PHP |
|---|---|---|
| Laravel | 4.2 | 5.6, 7.1 |
| Laravel | 5.5 | 7.4 |
| Laravel | 8 | 8.0 |
| Laravel | latest | 8.5, 8.6 |
| Symfony | 3.4 | 7.4 |
| Symfony | 5.4 | 7.2, 8.0 |
| Symfony | latest | 8.5 |
| WordPress | fresh install | 5.6, 7.3, 8.5 |

Pass: no "not defined", "Could not open input file" or ERROR in the boot log,
HTTP 200, the console command works, no service restarts in a loop.
