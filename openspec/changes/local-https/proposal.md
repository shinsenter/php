<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# One TLS key per container

## Why

The built-in self-signed `localhost` key is made at build time, so anyone can pull it. DH parameters are also generated at build time.

## What changes

1. At start, while `/etc/ssl/site/server.crt` is still the built-in one (stored SHA-256) and the folder is writable, make a new key and certificate (0600). Mounted files are never touched, and `init-f8p` must stop changing their owner.
2. Ship the RFC 7919 `ffdhe2048` parameters as a file.
3. Document the trusted setup: `mkcert -install` on the host, mount the two files read-only. The CA key stays on the host.

Read-only folder: the built-in pair is used. Paths unchanged; only a client that pinned the image certificate is affected. Caddy's internal CA was rejected: FrankenPHP only, and it still needs trusting by hand.

## Tasks

- [ ] Start-up step, stored hash, static DH file, docs
- [ ] Two containers differ; a mounted certificate is unchanged; a read-only `/etc/ssl/site` still serves HTTPS
