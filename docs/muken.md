<!--
################################################################################
#     Part of shinsenter/php: https://code.shin.company/php
#     Copyright (c) Mai Nhut Tan <shin@shin.company>
#     SPDX-License-Identifier: GPL-3.0-or-later
#     If you reuse it, keep this notice and credit the project.
################################################################################
-->

# muken (無間)

muken puts the `shinsenter/php` images on a server you own, with no downtime and no manual steps. It lives in its own repository:

> [!NOTE]
> muken is in development. Try it on a test server first.

- Code, releases and guide: https://github.com/shinsenter/muken
- Site: https://shinsenter.github.io/muken/

You describe your app in a short file and run one command. muken installs Docker and Traefik on the server, starts the new version next to the old one, moves visitors over when it is healthy, and goes back by itself when it is not. It knows every image and app of this project (WordPress, Laravel, Symfony, Drupal, Nextcloud and more).

```shell
muken init     # answer a few questions
muken up       # prepare the server and deploy
```

Download a binary from the [Releases page](https://github.com/shinsenter/muken/releases). To run these images behind Traefik by hand instead, read [Running the images behind Traefik](traefik.md).
