<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

# Tasks

- [x] `laravel.dockerfile`: `env-default LARAVEL_AUTO_OPTIMIZE '0'`.
- [x] `init-laravel`: after `storage:link`, when on, run `artisan optimize -n $LARAVEL_AUTO_OPTIMIZE_OPTIONS` and warn on failure.
- [x] `src/webapps/laravel/README.md`: the two variables and the `env()` note.
- [x] Proof on the newest Laravel, after an approved build: new project, start with `1`, `bootstrap/cache/config.php` and `routes-v7.php` exist and are owned by the app user, `/` answers 200. Change an env value, restart, the new value is used. Start with `0`: no cache files.
- [x] Same start test on `bagisto`, `invoiceshelf`, `statamic`, `coolify`. An image that fails keeps the switch off and says so in its README.
- [ ] Only then add it to `docs/production.md` with a screenshot (text added, screenshot open).
