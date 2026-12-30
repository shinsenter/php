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

## Ranked by gain over risk

| # | Change | Gain | Risk |
|---|---|---|---|
| 1 | Web apps fail the build on an empty release URL, with TLS checked | No broken image gets published | Low: a GitHub outage now fails that app build instead of publishing it |
| 2 | Magento download checks TLS | The Nginx config cannot be swapped in transit | Low |
| 3 | Pin `ngx_brotli` to one commit | Code compiled into Nginx no longer changes unseen | Low |
| 4 | Pin `yq` to major 4 | A new major cannot break the RoadRunner config tools | Low |
| 5 | Always refresh the generated `meta.dockerfile` | Local builds match CI | Low |

## Evidence

- `common/rootfs/usr/local/utils/download`: `curl --retry 3 --retry-delay 5 -ksSLRJ ${CURL_OPTIONS}`. No `-f` either, so an HTTP error page is returned as data.
- `webapps/coolify/coolify.dockerfile:29`, `espocrm:35`, `invoiceshelf:29`, `joomla:31`, `matomo:30`: `env-default INITIAL_PROJECT "...$(download https://api.github.com/...)..."`. `prestashop.dockerfile:47` already checks its URL.
- `with-nginx/nginx-build` `add_brotli` and `build/helpers.sh` `cache_nginx_source`: `ngx_brotli/archive/HEAD.tar.gz`, not in the fingerprint.
- `with-roadrunner/roadrunner-install.dockerfile`: `mikefarah/yq:latest`, not in the fingerprint. `yq:4` and `yq:latest` had the same digest on 2026-12-29.
- `build/helpers.sh` `prepare_build_context`: copies `meta.dockerfile` only when it is missing. The two local copies differ from `src/php/meta.dockerfile`. CI starts from a clean checkout and is not affected.

## How

- `download` checks TLS. `10-create-project` passes `--insecure` for the user's `INITIAL_PROJECT` URL, so a self-signed host keeps working, and `CURL_OPTIONS=--no-insecure` turns checking on there.
- Build-time calls keep `CURL_OPTIONS='-f --no-insecure'`.
- Each app keeps its own check line, as `prestashop` does. No new utility: it would add a file to every image.

## Looked at, left alone

| Area | Finding |
|---|---|
| 30 web app Dockerfiles | Same shape, but each is short and readable. A generator adds a mechanism and rebuilds every app. Joining their `RUN` lines matters only for unsquashed layers, so it belongs to `pull-size` step 2 |
| Four `with-*.dockerfile` tails | Same about ten lines. A shared fragment saves little and needs a rebuild of every server |
| `apache-build`, `nginx-build` | Different build systems, no useful shared part |
| `php-backports/` | Data only, nothing to change |
| `utilities/rector` | Fine |
| `src/rust/` | Empty and untracked |
| Image bytes | Beyond `kiss-hardening`, the large items left (PHP headers, ICU, `gconv`, server binaries) are all used |

## Owner decisions (can change behavior)

| Idea | Trade-off |
|---|---|
| Check TLS for `INITIAL_PROJECT` URLs too | A host with a self-signed certificate would need `CURL_OPTIONS=--insecure` |
| Add the app's release to its fingerprint (coolify, espocrm, invoiceshelf, joomla, matomo, prestashop) | Today the baked URL stays old until something else rebuilds the image. Fresher, more builds |
| Drop `yq` from RoadRunner (a few MB; not measured in the image) | Users may call it, and `roadrunner-conf` needs it |
| Pin RoadRunner `:latest` to a major | Safer against config format changes, but needs a manual bump |
| Rebuild PHP 8.1 and older less often: every shared file change recompiles them on all platforms | Saves the most runner time, but they would miss shared fixes until the official image changes |
| Check PGP signatures of Nginx and curl sources | Needs `gpg` and key upkeep; they publish no checksum file |

The earlier list in `kiss-hardening/design.md` still applies. The owner has accepted removing systemd, and `scratch` for `dockerfile-x` if no build breaks.
