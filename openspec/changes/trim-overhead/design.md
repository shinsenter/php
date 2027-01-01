<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Design

Ranked by gain per risk. Each item is done and verified apart from the others, so any one of them can be dropped.

| # | Item | Gain | Risk | Behavior change | Verified by |
|---|---|---|---|---|---|
| 1 | One `shasum` call for context hashes | 1.10 s to 0.04 s per hash (measured, Mac). Watch updates about 2 CPU-min/hour, the fingerprint suite 43 s to under 10 s (estimates) | A different hash rebuilds every image | None | Offline: golden hashes of all 69 Dockerfiles, same before and after |
| 2 | Cache only HTTP 200 and 404 | A rate limit no longer marks a whole run stale (no number: depends on when limits hit) | The 404 detection of `dockerhub_tag_missing` breaks | None on the first call. Later calls retry instead of reading a saved error | Offline: curl stub that answers 200, 404 and 429 |
| 3 | `export_envvars` writes once. Kept (coordinator decision), see section 3 | 956 ms to an estimated 30 ms per start, only with `ALLOW_RUNTIME_PHP_ENVVARS=1` | A syntax error stops PHP config on every container of that PHP version, opt-in or not | None, apart from `'` values that were lost before | Local Docker matrix, PHP 5.6 to 8.6 |

## 1. Context hash

`hash_files_and_modes` (`build/helpers.sh`) reads the sorted list, runs `shasum` once on all files, and prints `+x <file>` before the line of each executable file, as it does now.
Bash 3.2 on a Mac has no `mapfile`, so read into arrays with `while read`. A prototype is in `_OUTPUTS/kiss/hash-proto.sh`: same hash on `src/php`.
`hash_files` already uses one `xargs shasum` and stays as it is.

Identity check: `_OUTPUTS/kiss/trim-overhead/golden.sh` prints `get_context_hash` and `path_hash` for every Dockerfile. `golden-83ffece6.txt` holds the output for 83ffece6. After the change the output is the same. The paths in the hash are absolute, so run both on the same checkout.
Edge cases that the test covers: file names with spaces, an executable file, an unreadable file (`shasum` skips it today and must still skip it), an empty list.

## 2. Lookup cache

`fetch_with_cache` writes the body to a temporary file and reads the status from `-w '%{http_code}'`. 200 and 404 are saved and printed as today. Other codes print the body, return 1 and are not saved.
`dockerhub_tag_missing` still sees `httperror 404` in the body. The callers already treat a failure as "unknown", so their results do not change.

## 3. PHP env file

`php-envvars` is one heredoc that every container runs at start (`bootstrap/00-php-config`), on PHP 5.6 to 8.6, FPM and ZTS, Debian and Alpine. A parse error in any function fails every call, `write_static_config` too, and the start goes on without the generated config: nothing fails loudly.
The first version used `??` (PHP 7.0+). On `shinsenter/php:5.6-fpm` it gives `PHP Parse error: syntax error, unexpected '?'` (`_OUTPUTS/kiss/envmatrix/out/5.6-fpm-new-a1.log`). Checked with `php -l` on the extracted heredoc: old file and a version with `isset() ? :` pass on 5.6.

Decision (coordinator, 2027-01-01): `php-envvars` stays in. The conditions are met:
- PHP 5.6 syntax, and `getenv('ENV')` in place of `shell_exec`.
- Guard: the image build runs `php -l` on the installed heredoc, and `test_lint` greps for newer syntax.
- Matrix: every tag on Docker Hub, old against new, in `_OUTPUTS/kiss/trim-overhead/selfcheck.md`.

Runtime mode also writes an `error_reporting` that uses `E_*` constants into the ini as text, since ini does not evaluate a constant read from `${VAR}`. Only constant names, digits, spaces and `&|^~!()` qualify, and nothing is evaluated by the shell or PHP code. A number stays `${PHP_ERROR_REPORTING}`.

## Constraints

| Item | Runs on | Must hold |
|---|---|---|
| 1, 2 (`build/helpers.sh`) | Runner: Ubuntu, bash 5, GNU tools. Dev and `tests/run.sh`: macOS, bash 3.2, BSD tools | No `mapfile`, `declare -A`, `${var,,}` or `wait -n`. `xargs -0`, `mktemp` without a template, `shasum` (Perl) exist on both. Not used inside images |
| 1 | Same | Output byte for byte the same as before, with the same `sort -dbfi` order. The hash holds absolute paths, so compare on one checkout only |
| 2 | Same | A curl failure (`000`), 3xx after `-L`, 403, 429 and 5xx return 1 and are not saved. The body of a 404 is saved, because `dockerhub_tag_missing` reads `httperror 404` |
| 3 | Every image: PHP 5.6 to 8.6, FPM and ZTS, Debian and Alpine (BusyBox), root and `--user <uid>:0`. 5.6 and 7.0 are amd64 only | See section 3 |

## Catching syntax that old PHP cannot parse

- Build: `php -l` on the heredoc in the image that installs it fails the build on a parse error, for every PHP version that CI builds. Today `$(php-envvars fpm_conf)` hides the exit code.
- Offline: `test_lint` greps the PHP heredocs in `src/php/common/php/shell-php/` for `??`, `?->`, `fn(`, `match(`, `<=>` and return types. It is a heuristic, so the build check stays the real guard.
- Local: `php -l` on the extracted heredoc, in `shinsenter/php:5.6-cli` (`--platform linux/amd64`).

## Needs a user decision

These change what a 6.x or 7.0 user sees, so they are not in `tasks.md`.

| Item | Gain | What changes for users |
|---|---|---|
| Lower `S6_KILL_GRACETIME` from 25 s | About 24 s less per `docker stop` (measured: 26 s to 2 s with 2000) | Long jobs get less time to end on stop |
| `/var/www/html` mode 1777 to 2775 | Other users can no longer write to the app | Setups that write as another user fail |
| `www-data` home `/var/www` to a separate folder | Tools that write dotfiles to home no longer write next to the app | Paths in user scripts |
| Lock around create-project | Two containers sharing one volume no longer install at the same time | First start waits for the other container |

## Dropped

| Item | Why |
|---|---|
| Cross-compile arm/v7 | Faster locally (1020 s to 532 s), but not yet faster on CI and not tested with extensions or the squash. Not safe by 2027-01-02 |
| App images sharing the server layer | Changes the image layout, too big for one day |
| Coolify front-end assets | Needs Node.js in the image |
| Removing untagged images | The owner keeps them |
| kcov coverage | A tool, not a user gain |
| `MAILTO` line in `00-crontab` | Harmless while `/run/cron-output` exists. Removing it could let Debian cron mail again |
| Batching `truncate` in `~unneeded-files`, the strip scan | Measured under 60 ms per build |
| Fewer Composer boots at first start | About 0.2 s, and custom `bin-dir` setups need care |
| Bedrock cron | No detail found for this item. Ask what was meant |

## Delta specs

None. Items 1 to 3 keep every contract. Spec `build-fingerprint` already requires that a rate limit skips no build.
