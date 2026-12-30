<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# src/ hardening (design only)

## Why

`kiss-hardening` and `pull-size` leave a few weak spots in `src/`:

- Five web app images bake the latest release URL at build time and do not check it. A failed or rate-limited GitHub API call publishes an image with an empty or broken `INITIAL_PROJECT`.
- `download` passed `-k` (no TLS check) for every caller, build steps included.
- Some build inputs float: `ngx_brotli` HEAD, `yq:latest`.
- Local builds of `invoiceshelf` and `sulu` can use a stale copy of `meta.dockerfile`.
- `src/php/common/` mixes OS, PHP and web files. A tidy layout and the seam for a Rust base are in `layout.md`.

## Scope

In: the tasks in `tasks.md`. No change to a tag, variable, port, path, extension or run-time default.
Out: layer layout and compression (`pull-size`), everything in `kiss-hardening`, the owner list in `design.md`.
