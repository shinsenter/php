<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

# Local HTTPS: one private key per container

## Today

`src/php/common/os/os-common.dockerfile:173-177` runs the project's own `utils/mkcert` script (openssl, not FiloSottile's mkcert): a self-signed leaf for `localhost`, not a CA, so there is no CA key in the image.

- A new key per build is not needed. It is only a side effect of building.
- The key is public: anyone can pull it. Sharing one across platforms or tags would be no safer and no worse, and would save nothing on pull: images are one squashed layer.
- `utils/mkcert:76-80` generates DH parameters at build time, slow under QEMU (not measured).

## What Changes

1. Keep the built-in certificate and paths. At start, if `server.crt` is still the built-in one (compare a stored SHA-256) and `/etc/ssl/site` is writable, make a new key and certificate (0600). Mounted or copied files are never touched.
2. Ship the RFC 7919 `ffdhe2048` parameters as a file instead of generating them.
3. Document the trusted setup: `mkcert -install` once on the host, `mkcert localhost 127.0.0.1 ::1`, mount the two files read-only. The CA key (`rootCA-key.pem`) stays on the host and is never mounted.

Read-only or unwritable: the built-in pair is used, as today. With `non-root`, the built-in key is `0640 root:0`.
`init-f8p` also chowns `/etc/ssl/site`, which changes the owner of mounted host files; skip mounted files.

Not breaking: same paths, HTTPS still works out of the box. Only the fingerprint now differs per container, so a client that pinned the image's certificate must mount its own.

Caddy's internal CA was not chosen: it covers only FrankenPHP and its root still has to be trusted by hand.

Source: <https://github.com/FiloSottile/mkcert#readme>, <https://www.rfc-editor.org/rfc/rfc7919>.

## Tasks

- [ ] Start-up step and stored hash; static DH file; docs
- [ ] Check: two containers differ; mounted cert unchanged; read-only `/etc/ssl/site` still serves HTTPS
