<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

# Screenshots for the showcase docs

Real output only. Capture after the feature is verified on built images, then replace the `<!-- shot ... -->` comment in the doc with the image.

## How

Tools on the maintainer's machine only, nothing shipped in an image: [`freeze`](https://github.com/charmbracelet/freeze) turns real terminal output into a PNG, and `pngquant` compresses it. Both are new tools, installed with Homebrew.

```shell
# pipe the real output, or record an interactive run from a tmux pane with: tmux capture-pane -pet 0
<command> 2>&1 | freeze --language ansi --width 1600 --output shot.png
pngquant --quality 60-85 --force --output docs/images/<name>.png shot.png
find docs/images -name '*.png' -size +150k    # must print nothing
```

Set `DISABLE_GREETING=1` in every run. Check that no token, email or private path is visible.

## Shots

| File in `docs/images/` | Command | Shows |
|---|---|---|
| `rector-questions.png` | `docker run --rm -it -v "$PWD":/app shinsenter/rector` on a PHP 7.4 sample | the questions |
| `rector-preview.png` | the same with `-e RECTOR_TARGET_PHP=8.6 -e RECTOR_MODE=preview` | the file and rule list |
| `rector-applied.png` | apply, then `git diff --stat` | the branch and result |
| `frankenphp-worker.png` | the worker command, then three `curl -H 'Host: app.example.com' http://localhost/` | one worker serving |
| `frankenphp-octane.png` | `docker compose up` of the Octane file | "Server running" |
| `cosign-verify.png` | the `cosign verify` command, first lines | a verified signature |
| `production-laravel.png` | `docker compose up -d --build && docker compose ps` | healthy services |
| `production-symfony.png` | the same for Symfony | healthy services |
| `production-wordpress.png` | the same for WordPress | healthy services |
| `migrate-official.png` | build of the "after" Dockerfile and `php -m` | intl installed |
| `migrate-serversideup.png` | `docker run` of the matching tag and `curl -I` | served on 80 |
| `migrate-webdevops.png` | the same with `APP_PATH=/app` | served from `/app/public` |

Non-root and `LARAVEL_AUTO_OPTIMIZE` get their shots after they pass their own checks.
