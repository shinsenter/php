<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Trim build and start-up overhead

## Why

Three scripts spend far more processes or requests than their work needs, and one of them can start builds that nothing asked for.

- `get_context_hash` starts one `shasum` (a Perl script) per file of the build context. Watch updates runs it about 140 times an hour, and each call costs about 1 s. Measured on a Mac: 1.10 s per call; with one `shasum` call, 0.04 s.
- `fetch_with_cache` saves any answer, including a GitHub or Docker Hub rate-limit page. Every later lookup in the same job then reads the error, falls back to `unknown-<time>` and gets a new fingerprint, so images that are up to date can be rebuilt.
- With `ALLOW_RUNTIME_PHP_ENVVARS=1`, `php-envvars export_envvars` runs `env-default` in a new shell for each of about 380 variables, and each run rewrites the env file. Measured: 956 ms per container start. A value with `'` breaks the shell command, so the variable is lost.

## What changes

- One `shasum` call per context hash. Fingerprints stay byte for byte the same, so no image is rebuilt because of this change.
- Only answers with HTTP 200 or 404 are cached. Other answers are still returned as failures, as before.
- `export_envvars` writes the env file once from PHP, in the same format that `env-default` writes.

## Not changed

- Fingerprint values, tags, image contents, env file format, and what each lookup returns on its first call.
- Stop time, file modes, the `www-data` home, and create-project locking. These change what users see, so they are listed in `design.md` for the owner to decide.

## Impact

- Files: `build/helpers.sh`, `src/php/common/php/shell-php/php-envvars`, `tests/run.sh`.
- No new dependency. No workflow change.
- Watch updates: about 1 s less CPU per probe, about 2 CPU-minutes an hour (estimate). `tests/run.sh fingerprint`: 43 s today, estimated under 10 s.
