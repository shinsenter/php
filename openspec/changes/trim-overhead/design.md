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
| 3 | `export_envvars` writes once | 956 ms to an estimated 30 ms per start with `ALLOW_RUNTIME_PHP_ENVVARS=1`. Values with `'` are kept | Env file differs and a variable changes | None, apart from `'` values that were lost before | Local Docker: run old and new script on the same image and compare the files |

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

`export_envvars` builds the lines in PHP, the same way `env-default` does: a `# ---` section header, then one `export NAME="${NAME:="value"}"` per variable, with `\` and `"` escaped. An existing line for the same name is replaced; new names are appended.
`$` and backquotes stay unescaped, as today, so values keep expanding when the file is sourced. `with-env @` still runs once at the end.
The file is `env-path @` (default `/usr/local/etc/.env`), since the class gets an empty env file name.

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
