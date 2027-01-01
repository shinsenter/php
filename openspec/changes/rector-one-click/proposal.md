<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

# One-click PHP upgrade with `shinsenter/rector`

## Today

`rector-upgrade` already does the upgrade: it takes `RECTOR_TARGET_PHP`, reads the current version from `composer.json`, saves a diff and a JSON report, then applies on a new git branch or in place with a backup. Tried on `shinsenter/rector:local-php8.6-alpine` with `--network none`:

- A PHP 7.4 sample upgraded to 8.4 in under 10 s. A second run and a lower target say "nothing to upgrade".
- There is no dry run. `RECTOR_ARGS=--dry-run` ends as "Rector failed with exit code 2".
- A failed run in a git project keeps the new branch, so the next run stops with "branch already exists" (read from the code).
- Without `DISABLE_GREETING=1` about 40 lines of banner come before the result.
- The default config also applies `deadCode` and `codeQuality`, so the diff holds more than the version upgrade.
- No framework rules.
- git and the report files are written by root. In a test with a project owned by uid 1234, `.git/HEAD`, `.git/index`, the new branch ref and `.rector-report/` came out root-owned, so on Linux the user cannot commit. The README says files keep their owner.

## Contract for `docker run`

| Item | Value | Today |
|---|---|---|
| Project | mounted at `/app` (`RECTOR_PROJECT_PATH`) | same |
| Target | `RECTOR_TARGET_PHP`, required, 5.6 to 8.6 | same |
| Source | `RECTOR_SOURCE_PHP`, optional, only for the "nothing to upgrade" check | from `composer.json` |
| Mode | `RECTOR_MODE=preview` or `apply`, or `rector-upgrade --preview` / `--apply`. Without a terminal, `preview` writes the report only and the default is `apply` | only `apply` |
| Exit code | 0 nothing to change or applied, 2 changes pending (preview, or answered no), 1 error, 130 stopped with Ctrl-C | a failed apply returns Rector's own code |
| Report | `.rector-report/rector.json` (`totals`, `file_diffs[].file`, `applied_rectors`, errors) and `rector.diff` | same, none when there is nothing to upgrade |
| Network | not needed. No server access, `.env` is not read | same |
| Image | `shinsenter/rector:latest` or `latest-alpine`. New variables are only added, never renamed | same |

A script or CI needs only:

```shell
docker run --rm --network none -v "$PWD:/app" -e DISABLE_GREETING=1 -e RECTOR_TARGET_PHP=8.4 shinsenter/rector:latest
```

## Asking the user

```shell
docker run --rm -it -v "$PWD:/app" shinsenter/rector:latest
```

The questions come only when stdin and stdout are a terminal and `RECTOR_TARGET_PHP` is empty. That case is an error today, so no working command changes.

```text
Project: /app (composer.json), git branch main, clean
PHP your code runs on now [7.4]:
PHP to upgrade to [8.6]: 8.4

How do you want to run it?
  1) Preview the changes first, then decide
  2) Apply now, no more questions
Choice [1]:

Looking for changes, your code is not touched yet...
  src/A.php       ClassPropertyAssignToConstructorPromotion, StrContains, ReadOnlyProperty
  composer.json   require.php ^7.4 -> ^8.4
2 files would change. Full diff: .rector-report/rector.diff

Apply on the new branch migration-to-php-8.4? [y/N]: y
Done. Review with 'git diff'. Undo: git checkout - && git branch -D migration-to-php-8.4
```

- Enter takes the value in brackets. The source default is the lowest version `composer.json` allows, and has none when `composer.json` gives none. The target default is the newest version the image knows.
- The source does not pick rules: Rector applies every set up to the target. It only answers the "nothing to upgrade" check.
- `RECTOR_TARGET_PHP`, `RECTOR_SOURCE_PHP` and `RECTOR_MODE` answer the questions, so a question is skipped when its variable is set.
- Without a terminal nothing is asked. Without a target nothing is written, as today. With a target the upgrade applies, as documented.
- `docker run -t` without `-i` looks like a terminal but cannot be typed in, so each question waits 10 minutes, then exits 1 with nothing changed.
- Both choices run the same git checks before the first change: a dirty tree or an existing branch stops the run, the changes go on a new branch, and without git the originals are saved first. A dirty tree or an existing branch stops before the first question.
- Without git the last question says that files change in place and where the originals are saved.
- Ctrl-C before the apply exits 130 and only `.rector-report/` exists. During the apply it exits 130 and prints the undo command, because some files may be changed already. Tried in the local image: the signal reaches a script.

## Changes

1. `RECTOR_MODE` and the `--preview` / `--apply` arguments.
2. When Rector fails, go back to the old branch, delete the new one if it holds no change, and exit 1.
3. End with a short summary: changed files, rules used, errors.
4. `RECTOR_SETS`, a list: `php`, `deadCode`, `codeQuality`, `composer`. Default `php,deadCode,codeQuality`, as today. `composer` adds `withComposerBased()` for the installed Symfony, Doctrine, PHPUnit and Twig versions. Rector reads `vendor/composer/installed.json`, so it needs `composer install`.
5. Run git and write the reports as the project owner (`web-do`). This is a bug fix and goes first.
6. The questions above, in `rector-upgrade`, using `read` only.
7. README: the `-it` command, and run `composer install` first so Rector knows the types of your packages.

## Owner decisions

- Ask for both versions on a terminal, each pre-filled: the source from `composer.json` (never the container's PHP), the target with the newest PHP that both the image and its Rector have (8.6 today). No constant for it, and not `LATEST_PHP`.
- Then preview (default) or apply now. Ctrl+C stops at any question with nothing changed.
- `RECTOR_TARGET_PHP` alone still applies without asking, and without a terminal nothing is asked.
- Default rule sets unchanged, no `rector-laravel`, greeting off in this image.

## Out of scope

`composer update`, framework major upgrades, running the project's tests, commit or push.
