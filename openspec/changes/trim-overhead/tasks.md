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

`php-envvars` stays in (coordinator decision, see `design.md`).

- [x] PHP 5.6 syntax, `getenv('ENV')` instead of `shell_exec`.
- [x] Build guard (`php -l` in `php-extensions.dockerfile`) and lint check in `tests/run.sh`.
- [x] `error_reporting` with `E_*` constants works with `ALLOW_RUNTIME_PHP_ENVVARS=1`.

## Self-check (show the output of each)

Item 1:
- [ ] `bash _OUTPUTS/kiss/trim-overhead/golden.sh | diff - _OUTPUTS/kiss/trim-overhead/golden-83ffece6.txt` prints nothing.
- [ ] `tests/run.sh fingerprint` passes. Times: `time tests/run.sh fingerprint` before (43 s) and after.
- [ ] `bash -n build/helpers.sh`, and grep shows no `mapfile`, `declare -A` or `${x,,}` in the diff.

Item 2:
- [ ] `tests/run.sh helpers` passes with stub answers 200, 404, 429, 500 and curl exit 7 (status `000`). Only 200 and 404 are in `/tmp/helper_cache`.
- [ ] One real lookup on the Mac: `source build/helpers.sh; get_github_latest_release curl/curl` prints a tag.

Item 3:
- [ ] `php -l` of the extracted heredoc on 5.6 (`--platform linux/amd64`) and 8.6 prints "No syntax errors".
- [ ] Matrix: `_OUTPUTS/kiss/envmatrix/one.sh <tag> old|new 0|1` for every tag in `tags.txt` (PHP 5.6 to 8.6; `fpm`, `zts`, `fpm-alpine`, `zts-alpine`), plus one Debian and one Alpine tag run with `--user 1000:0`. Mount `probe2.sh` so each probe also prints `php_envvars_rc`, the env file and the generated `.ini` and `.conf`.
- [ ] `_OUTPUTS/kiss/envmatrix/compare.sh` exits 0: old and new probes match for every tag, before and after a restart, apart from the `'` value.
- [ ] `grep -il 'parse error\|fatal error\|syntax error' _OUTPUTS/kiss/envmatrix/out/*.log` prints nothing. The state `up` alone does not count.

## 4. Release

- [ ] CI: one Build all run with `apps` set to `fpm with-nginx app-laravel`, one PHP version and a test tag prefix. Images build, and the `BUILD_FINGERPRINT` in the log equals the annotation of the published image with the same tag.
- [ ] CHANGELOG entry. `KNOWN_ISSUES.md` only if a GitHub issue reports the `'` values.
