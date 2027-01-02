<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Contributing

Thanks for helping. Bug reports, fixes, docs and new web application images are all welcome.

## Report a bug or ask for a feature

Open an [issue](https://code.shin.company/php/issues/new) with the image tag (for example `shinsenter/php:8.6-fpm-apache`), the OS, the command or compose file you ran, what you expected and what happened. Run with `-e DEBUG=1` for more logs.

Check [KNOWN_ISSUES.md](KNOWN_ISSUES.md) first. For a security problem, follow [SECURITY.md](SECURITY.md) instead.


## Where things are

| Path | What it holds |
|---|---|
| `src/php/` | One folder per image (`base-*`, `with-*`) and the shared fragments (`common/`) |
| `src/php-backports/` | Security patches for end-of-life PHP versions |
| `src/webapps/` | Images for PHP frameworks and applications |
| `build/` | Build variables and version lists (`config.sh`, `versions.sh`) |
| `tests/` | Offline checks (`run.sh`) and Docker tests |


## Make a change

1. Fork the repository and branch from `main`, for example `feature/short-name`.
2. Keep the change small and touch only what it needs.
3. Run the offline tests, no Docker needed: `tests/run.sh`, or `tests/run.sh <name>` for one area (`lint`, `backports`, `config`, `defaults` and more).
4. If you changed an image, build it for one PHP version, for example `tests/build-test.sh '' with-nginx 8.4` (an empty first argument means Debian). Keep the squash step: the cleanup hooks run only there. Try a cleanup hook change on Apache, FrankenPHP, RoadRunner and Nginx, on Debian and Alpine.
5. Open a pull request against `main`. Say what changed, why, and how you tested it, with the test output.

A failing test is a finding. Fix the cause, do not edit the test.


## Commit messages

Use [Conventional Commits](https://www.conventionalcommits.org), one line in English, for example `fix: keep sshd password auth off for accounts without a password`. `fix:` bumps the patch version, `feat:` the minor, and `!` (for example `feat!:`) the major. `refactor:`, `docs:`, `test:` and `chore:` do not bump it.

If you fix a bug from an issue, also add it to [KNOWN_ISSUES.md](KNOWN_ISSUES.md) (format: conventions spec). Read the issue first and do not guess the cause.


## Code style

Follow the rules in [AGENTS.md](AGENTS.md) and [the conventions spec](openspec/specs/conventions/spec.md).


## Add a security backport

Only data changes: see [src/php-backports/README.md](src/php-backports/README.md).


## Documentation

The READMEs in `src/` are published on Docker Hub. Their rules, and how a change in behavior starts, are in [the conventions spec](openspec/specs/conventions/spec.md).

Write docs short and plain, like a person. See also [accessibility](docs/accessibility.md).


## License and credit

By contributing, you agree that your work is licensed under the [GNU General Public License v3.0](LICENSE). If you reuse ideas from this project, please give credit to the author.


## Support the project

If these images help you, you can help keep them maintained:

- ☕ [Donate via PayPal](https://www.paypal.me/shinsenter)
- 💖 [Sponsor on GitHub](https://github.com/sponsors/shinsenter)
