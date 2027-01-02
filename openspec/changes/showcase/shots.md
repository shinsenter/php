<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

# Screenshots for the showcase docs

Screenshots still missing in `docs/`. Real output only, from built images: each one replaces its `<!-- shot ... -->` comment.

## How

Tools on the maintainer's machine only, nothing shipped in an image: [`freeze`](https://github.com/charmbracelet/freeze) turns real terminal output into a PNG, and `pngquant` compresses it. Install both with Homebrew.

```shell
# pipe the real output, or record an interactive run from a tmux pane with: tmux capture-pane -pet 0
<command> 2>&1 | freeze --language ansi --width 1600 --output shot.png
pngquant --quality 60-85 --force --output docs/images/<name>.png shot.png
find docs/images -name '*.png' -size +150k    # must print nothing
```

Set `DISABLE_GREETING=1` in every run. Check that no token, email or private path is visible.

## Left

| File in `docs/images/` | Command | Shows |
|---|---|---|
| `frankenphp-octane.png` | `docker compose up` of the Octane file | "Server running" |
| `cosign-verify.png` | the `cosign verify` command, first lines | a verified signature |
| `production-laravel.png` | `docker compose up -d --build && docker compose ps` | healthy services |
| `production-symfony.png` | the same for Symfony | healthy services |
| `production-wordpress.png` | the same for WordPress | healthy services |
| `migrate-official.png` | build of the "after" Dockerfile and `php -m` | intl installed |
| `multi-container-ps.png` | `docker compose up -d --scale queue=3 && sleep 30 && docker compose ps` with the file in production.md, "Web, queue workers and scheduler from one folder" | one web, three workers, one scheduler |
| `multi-container-jobs.png` | dispatch 9 jobs (below), then `docker compose logs queue scheduler \| grep -E 'done\|tick'` | jobs split across workers, one tick a minute |

For `multi-container-jobs.png`, add to the new project an `App\Jobs\Ping` queued job that logs `job N done on <hostname>` to the `stderr` channel, and a `Schedule::call` in `routes/console.php` that logs `tick from <hostname>` every minute. Then run:

```shell
docker compose exec -e XDG_CONFIG_HOME=/tmp web web-do php artisan tinker \
    --execute='foreach (range(1,9) as $n) { App\Jobs\Ping::dispatch($n); }'
```
