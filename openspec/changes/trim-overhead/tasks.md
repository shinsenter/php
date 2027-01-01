<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Tasks

Due 2027-01-02 12:00 JST. Run `tests/run.sh` after each step, and `bash -n` on each changed script.

## 1. Context hash

- [x] Before editing, run `_OUTPUTS/kiss/trim-overhead/golden.sh` and compare with `golden-83ffece6.txt`.
- [x] `build/helpers.sh`: `hash_files_and_modes` calls `shasum` once.
- [x] `tests/run.sh fingerprint`: a case with a space in a file name, an executable file and an unreadable file, compared with the per-file result.
- [x] Run `golden.sh` again: no difference. Record the time of `tests/run.sh fingerprint` before and after.

## 2. Lookup cache

- [x] `build/helpers.sh`: `fetch_with_cache` saves only 200 and 404.
- [x] `tests/run.sh helpers`: a curl stub on `PATH` answers 429 and then 200. The first call fails, the second returns the body, and only the 200 is in the cache. A 404 is saved and `dockerhub_tag_missing` is true.

## 3. PHP env file

- [x] `php-envvars`: `export_envvars` writes the file once.
- [x] Local Docker, no build: mount the old and the new script in turn into `shinsenter/phpfpm-nginx:local-php8.4` (Debian) and `shinsenter/php:local-8.4-fpm-alpine`, with `ALLOW_RUNTIME_PHP_ENVVARS=1` and extra variables holding `'`, `"`, `\`, `$HOME` and a space. Compare the two env files: they match, except that the new one also has the `'` value. Time both runs.
- [x] Start a container with the new script mounted and `ALLOW_RUNTIME_PHP_ENVVARS=1`: `/healthz` answers, and `php -r 'echo getenv("PHP_MEMORY_LIMIT");'` prints the value set.

## 4. Release

- [ ] CI: one Build all run with `apps` set to `fpm with-nginx app-laravel`, one PHP version and a test tag prefix. Images build, and the `BUILD_FINGERPRINT` in the log equals the annotation of the published image with the same tag.
- [ ] CHANGELOG entry. `KNOWN_ISSUES.md` only if a GitHub issue reports the `'` values.
