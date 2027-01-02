# AGENTS.md

Project context for coding agents and human contributors. Update it when a decision or the layout changes.

## Project

Docker images for PHP (shinsenter/php), built on the official `php` image. PHP 5.6 to 8.6, Debian and Alpine. Variants: `cli`, `zts`, `fpm`, `fpm-apache`, `fpm-nginx`, `roadrunner`, `frankenphp`, plus the webapp images in `src/webapps/`.

Environment variables change PHP and FPM settings, so a change needs no rebuild. `build/docker-squash` slims the images: the PHP image is one layer, and a server or app adds one layer onto its parent.

## Design principles

- Reuse code. One mechanism serves every PHP version, with no per-version branches in the logic.
- Same behavior across PHP versions. Differences live in data, such as a per-version patch folder.
- No bloat in the base image: no extra files or packages. Remove build packages in the layer that installs them.
- Short, readable code.
- Scripts in `src/` run in the images and name their interpreter by path: `#!/bin/bash`, `#!/bin/sh`, `#!/usr/local/bin/php`. `/usr/bin/env` only adds an exec. Only scripts that run before bash is installed use `#!/bin/sh` (`distro-patch`, `pkg-add` and what it calls), and `tests/run.sh lint` lists them. Scripts in `build/` and `tests/` run on the host and keep `#!/usr/bin/env`. `rector-helper` keeps `#!/usr/bin/env php` so that it runs PHP through the alias.
- Spend few resources: bandwidth, runner time, CPU, memory, registry and API requests. Reuse a cached lookup, skip a job with no work, set a timeout on every job.
- Default is no comment: code says what it does, and long comments go stale. Write a short one only for what the code cannot show (a trap, a limit, a non-obvious why), and a section label only where a long file needs it. No history and no issue number (`KNOWN_ISSUES.md` keeps those). Rules: spec `conventions`.
- Wrap comments at about 80 columns, at sense breaks (after punctuation where possible), never inside a word or a command.
- In Markdown, full sentences end with a period. Headings, labels, fragments and the slogan do not; README line 3 does. A table cell ends with a period only when it holds more than one sentence.
- No extra spaces to align Markdown tables or text: write `| a | b |` and `|---|---|`.
- Write docs and comments as a person would: plain and direct, no filler, hype or notes left over from an agent.
- Verify through the build log. Do not ship check files in the image.

## Behavioral guidelines

This file wins on a conflict.

- Think first: state assumptions, ask when unclear, show tradeoffs.
- Keep it simple: minimum code, no speculative features or abstractions.
- Change surgically: touch only what the request needs, match the existing style. Mention unrelated dead code, do not delete it.
- Work toward a goal: define a check for each step and run it.
- Every time you write Markdown (changelog, PR, README, docs, issue reply), write short, like a person. Say what changed and why it matters. Do not list minor details: nobody writes that way.
- When a version's `CHANGELOG.md` entry changes, rewrite the whole entry, short and grouped. Do not append lines to it.
- Save tokens and keep replies short: do what was asked, call the repo's own commands instead of new wrappers, group repeated status reports into one, and ask before widening the scope.

## Specs (OpenSpec)

Specs in `openspec/specs/<capability>/spec.md` hold the rules that the code does not show. Read only the one for your area before changing it.
Change flow (`openspec/changes/<id>/`): spec `conventions`. Edit code directly in the working tree, not `_OUTPUTS/`.

| Area | Read |
|---|---|
| Health endpoints, proxy trust, keep-alive, stop signals, load balancer labels | spec `scaling` |
| `PHP_*` settings, `php-envvars`, boot hooks that run PHP or Composer | spec `settings` |
| Non-root, permissions, image labels, downloaded archives | spec `images` |
| `WAIT_FOR`, `WORKER_COMMAND`, web app hooks | spec `helpers` |
| Cron jobs, `CRONTAB_*`, `sendmail` | spec `cron` |
| `src/php-backports/php<X.Y>/` | spec `backports` |
| Fingerprint, `build/`, source builds, workflows | spec `build-fingerprint` |
| Comments, `KNOWN_ISSUES.md`, specs, published docs, release notes | spec `conventions` |
| Property tests in `tests/run.sh` | spec `testing` |
| `.dockerfile-x/` | `.dockerfile-x/README.md` |

To use the images rather than change them, start at `llms.txt`.

## Layout

| Path | Purpose |
|---|---|
| `src/php/base-php/`, `base-os/`, `base-s6/` | Base PHP image (`INCLUDE`s the fragments in `common/`), OS bases |
| `src/php/with-*/` | Web servers: apache, nginx, roadrunner, frankenphp |
| `src/php/common/` | Shared fragments: `os/` (every image, with `rootfs/` hooks and utils), `php/`, `web/` (servers) |
| `src/php/<name>/` | One folder per image: `<name>.dockerfile`, `README.md` (Docker Hub) and its files. The build context is `src/php` |
| `src/php-backports/php<X.Y>/` | Security patches for end-of-life PHP (spec `backports`) |
| `src/webapps/` | Images for PHP frameworks and applications (`app-<name>`) |
| `src/utilities/` | Command-line tools on top of the `cli` image, built after it with the servers (`utl-<name>`) |
| `build/config.sh` | Produces the build variables: tag, platforms, context, fingerprint |
| `build/versions.sh` | Version lists: maintained 8.6 to 8.3, outdated 8.2 to 5.6 |
| `build/related.txt` | The "Related images" links of each Docker Hub page, checked by `tests/run.sh lint` |
| `build/helpers.sh` | Shared functions, one section per purpose: versions, remote content, downloads, IPE modules, published images, build plan, context and hashes |
| `build/scan-images.sh` | One Trivy scan for the images of a run, with one shared database (job `scan` of `build-all`) |
| `build/check-updates.sh` | Scripts of the Watch updates workflow: `check` (default), `start`, `cleanup` |
| `src/php/common/os/patches/` | `distro-patch` (archived Debian, expired CA) and `middleware-patch` (newer brotli and curl on Alpine) |
| `src/php/with-nginx/nginx-build`, `with-apache/apache-build` | Build Nginx and Apache from source |
| `.dockerfile-x/` | The `# syntax` frontend image, built from the `upstream/` submodule |
| `tests/` | `run.sh` (offline), Docker tests, helpers in `tools/`, logs in `logs/` |
| `.github/` | `build-all`, `watch-updates`, `compose-test` and shared actions |

Dockerfiles use the `INCLUDE ./path/name` syntax (dockerfile-x). `Dockerfile` and `meta.dockerfile` are generated at build time and git ignores them.

Utilities inside the image: `pkg-add` and `pkg-del` (install and remove packages per OS, from `APK_PACKAGES` and `APT_PACKAGES`), `env-default`, `hook`. In image layers, use them instead of `apk` or `apt-get`, so Debian and Alpine behave the same.

## Build and test

- Test a change in `src/` on an existing image first, without a rebuild: `tests/tools/overlay-run.sh <image> [docker create options]` copies in the files changed since the image's revision, starts it and runs the mounted `hooks/tests`. It stops when a change needs a build. Rebuild for what it cannot prove: dockerfiles and `RUN` steps, s6 services, `ENV`, `EXPOSE`, the squash and its cleanup hooks, source builds.
- Trial build: `tests/build-test.sh <os> <app> <php-version> [server]`, for example `tests/build-test.sh '' with-nginx 8.4`. An empty `<os>` is Debian. It also builds the images it depends on. Variables: `SKIP_SQUASH=1`, `BUILD_TAG_PREFIX`, `RECURSIVE=0` (reuse the parent images already built). Run it with the squash, not `SKIP_SQUASH=1`: the cleanup hooks run only there and can overwrite packages built from source, so check `apache2 -v` or `nginx -V` after it. `SKIP_SQUASH=1` never proves that an image works.
- Offline tests need no Docker, so run them after a change and report the real output: `tests/run.sh`, or `tests/run.sh lint|backports|config|ssh|defaults|fingerprint|helpers|updates|rector|download|properties|php` (`PROP_SEED=<n>` repeats a `properties` run). The tests run side by side, and one that calls `curl`, `docker`, `gh` or `wget` fails. `php` needs PHP and lists itself as skipped without it: run it in an image, such as `docker run --rm --network none -v "$PWD":/repo:ro -w /repo --entrypoint /bin/bash shinsenter/php:8.1-fpm tests/run.sh php`. A new test is `test_<topic>` ending in `finish`, added to the default list, with no Docker or network. Test behavior, not how a file is written. Textual rules go in `test_lint`.
- All images at once: `tests/compose-test.sh` starts the servers and webapps in batches. The manual `Compose test` workflow runs it on the published images, one job per service and OS. It pulls first, so retag a local build to a tag absent from ghcr and pass `IMAGE_TAG=`.
- A failing check is a finding. Fix the cause or tell the user. Do not edit a test to make it pass.

## Working rules

- Do not run build or compile commands on your own: `docker build`, `docker buildx`, `tests/build-test.sh`, `./configure`, `make`, building PHP from source. Ask first, with the reason and the command. Or the user runs it and asks for follow-up changes.
- Allowed without asking: `sh -n`, `bash -n`, `git apply --check`, `grep`, `diff`, `tests/run.sh` with or without a test name.
- Do not report test results without a run or a log.
- Work on a `feature/*` branch or the current branch. Never commit or push to `main`.
- Use Conventional Commits: `feat:` `fix:` `refactor:` `docs:` `test:` `chore:`.
- After each change, suggest a one-line English commit message, short: about 60 characters or fewer, one idea, no detail that the diff already shows. The type follows semver: `feat:` is a minor bump, `fix:` a patch bump, and `!` (for example `feat!:`) a major bump. `refactor:` `docs:` `test:` `chore:` do not bump the version. Commit only when the user asks.
- Every commit must carry a valid signature (`%G?` shows `G`). `git commit` signs through `commit.gpgsign`. `git commit-tree` and scripted rewrites need `-S`. After any commit or rewrite, check with `git log --format='%h %G? %s'`.
- `_OUTPUTS/` is a local scratch folder that git ignores. Do not commit it.
- Do not touch `.env`, secrets, `.secrets` or `build/.secrets.example`.
- When you fix a bug from a GitHub issue, also record it in `KNOWN_ISSUES.md` in the same change. Read the issue first and do not guess a cause. Keep the entry short. Format: spec `conventions`.

## Ship flow ("ship N.x")

Work happens on version branches named `N.x` (`N` is the major version). In the steps below, `N.x` is the branch the user names, or the current branch when they only ask for the usual flow. Then do every step without asking again. Start only after the tests for the change pass.

The flow rewrites `N.x` to match `main`, so it is only for the line `main` comes from. First run `git fetch origin && git merge-base --is-ancestor origin/main N.x`. If it fails, `N.x` is an older line or is behind `main`: stop and ask.

1. Commit on `N.x` in groups by topic (`feat`, `fix`, `docs`, `test`, `chore` apart). Use one-line messages, no body, no co-author line. Leave untracked scratch files and `_OUTPUTS/` out.
2. Push `N.x` and open a PR to `main`. Title: `[N.x] <summary>`. Body: plain English with Goal, Scope, Implementation, Risks, Tests, and no AI or tool attribution.
3. Squash merge with a one-line Conventional Commits subject and an empty body. Keep the `N.x` branch.
4. Update `main` (`git pull --ff-only`), then `git reset --hard main` on `N.x` and force push it (`--force-with-lease`).
5. Make no release and no tag unless the user asks. When asked, follow the release notes rules in spec `conventions`.

When a step fails (push rejected, failing checks, merge conflict), stop and report. Do not work around it.

## Hard rules

Specs hold the details. These apply even when you do not read the spec.

- `src/php-backports/php<X.Y>/`: data changes only. Do not edit `php-backports.dockerfile`, `base-php.dockerfile` or `build/config.sh` for a new patch. Do not rename, reorder or skip patches: file name order is the apply order and part of the fingerprint. Do not edit a patch to satisfy a test without asking.
- `.dockerfile-x/`: do not edit files inside `upstream/`. Changes go in `patches/`.

## Copyright and credit

This project is the work of Mai Nhut Tan <shin@shin.company>, licensed under GPL-3.0-or-later: see `LICENSE` (https://code.shin.company/php/blob/main/LICENSE).

- Respect the effort behind it. If you use or copy these ideas, credit the author.
- Keep the author header at the top of every file. For a new dockerfile, script or workflow, copy it from `.github/file-header.txt` in the comment style of that file type. A footer, the closing block of a file or of an embedded script, is copied from `.github/file-footer.txt` the same way.
- Do not remove or rewrite author, license or credit lines when you edit or generate files.
