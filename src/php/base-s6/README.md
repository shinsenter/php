# shinsenter/s6-overlay

⚙️ (PHP) s6-overlay v3 binaries as a multi-platform build stage.

_Production-ready PHP. Pull, code, ship - no Dockerfile homework._

[![Sponsor on GitHub](https://img.shields.io/badge/Sponsor_on_GitHub-%E2%9D%A4-ea4aaa?style=flat&logo=githubsponsors&logoColor=white)](https://github.com/sponsors/shinsenter) [![Donate with PayPal](https://img.shields.io/badge/Donate_with-PayPal-0070ba?style=flat&logo=paypal&logoColor=white)](https://www.paypal.me/shinsenter) [![Docker pulls](https://img.shields.io/docker/pulls/shinsenter/s6-overlay?logo=docker&logoColor=white)](https://hub.docker.com/r/shinsenter/s6-overlay) [![Image size](https://img.shields.io/docker/image-size/shinsenter/s6-overlay/latest?label=image%20size)](https://hub.docker.com/r/shinsenter/s6-overlay/tags) [![GitHub stars](https://img.shields.io/github/stars/shinsenter/php?style=flat&logo=github)](https://code.shin.company/php) [![License](https://img.shields.io/github/license/shinsenter/php)](https://code.shin.company/php/blob/main/LICENSE)

- Docker Hub: https://hub.docker.com/r/shinsenter/s6-overlay
- GitHub Packages: https://code.shin.company/php/pkgs/container/s6-overlay
- Main documentation (PHP images built on this stage): [shinsenter/php](https://hub.docker.com/r/shinsenter/php)


## Introduction

Unpacked [s6-overlay](https://github.com/just-containers/s6-overlay) binaries. They let one Dockerfile build for several platforms with BuildKit.

> 💡 Hint: See [s6-overlay/README.md](https://github.com/just-containers/s6-overlay/blob/master/README.md) to learn more.


## Usage

Copy the binaries into any image:

```Dockerfile
# Any base image
FROM ubuntu

# Copy the unpacked binaries (or pin an s6-overlay version tag, for example v3.2.3.2)
COPY --from=shinsenter/s6-overlay:latest / /

ENTRYPOINT ["/init"]
```


## Supported Platforms

- linux/386
- linux/amd64
- linux/arm/v6
- linux/arm/v7
- linux/arm64
- linux/ppc64le
- linux/s390x


## Related images

- [shinsenter/php](https://hub.docker.com/r/shinsenter/php)


## Support the project

Keeping these images rebuilt for every PHP release takes ongoing work. If they save you time, please consider a donation to keep them going. Thank you! ❤️

[![Sponsor on GitHub](https://img.shields.io/badge/Sponsor_on_GitHub-%E2%9D%A4-ea4aaa?style=flat&logo=githubsponsors&logoColor=white)](https://github.com/sponsors/shinsenter) [![Donate with PayPal](https://img.shields.io/badge/Donate_with-PayPal-0070ba?style=flat&logo=paypal&logoColor=white)](https://www.paypal.me/shinsenter)

Reporting a bug, sharing the project or giving it a star on [GitHub](https://code.shin.company/php) also helps.


## Issues and license

- Questions and bugs: [GitHub issues](https://code.shin.company/php/issues/new).
- Licensed under the [GNU General Public License v3.0 or later](https://code.shin.company/php/blob/main/LICENSE). If you reuse ideas from this project, please give credit.

---

From Vietnam 🇻🇳 with love.
