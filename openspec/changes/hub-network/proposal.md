<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

# Link the image pages to each other

## Why

Every README links to Docker Hub, but not to the next image a reader needs. A reader of an app page should find the server image under it, the base image, and how to upgrade PHP.

## What changes

A short "Related images" block near the end of each image README, at most five links, chosen by where the page sits:

| Page | Links |
|---|---|
| App | its server image, `shinsenter/php`, `rector`, one close app (`wordpress` and `bedrock`; `laravel` and `statamic`) |
| Server image | `shinsenter/php`, the other servers, `rector` |
| `shinsenter/php` | the four servers, the app list, `rector` |
| Base (`base-os`, `base-s6`) | `shinsenter/php` |
| `rector` | `shinsenter/php`, `laravel`, `symfony` |

```markdown
## Related images

- Built on [shinsenter/phpfpm-nginx](https://hub.docker.com/r/shinsenter/phpfpm-nginx)
- All PHP versions and variants: [shinsenter/php](https://hub.docker.com/r/shinsenter/php)
- Upgrade your PHP: [shinsenter/rector](https://hub.docker.com/r/shinsenter/rector)
```

## One source, checked

- `build/related.txt`: one line per image, `name: related names`.
- `tests/run.sh lint` rebuilds each block from that file and fails when a README differs or a name has no image folder.
- Line 3 is not touched. The 25,000 byte check already runs. A block is about 300 bytes; the root `README.md` is 21,687 bytes today.
- Markdown is outside the build fingerprint, so this rebuilds nothing. The new text reaches Docker Hub with the next publish of each image.

## Repository settings, outside the files

Short description is README line 3 and is already set by the publish step. Categories are set on the repositories seen. GitHub topics are edited by hand: drop `docker-php-nginx-unit`, which matches no image.

## Tasks

- [ ] `build/related.txt` and the lint check.
- [ ] Add the blocks to the READMEs.
- [ ] Read three pages on Docker Hub after publishing.
