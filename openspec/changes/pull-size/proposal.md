<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Share layers between images

## Why

Each image is one squashed layer, so pulling WordPress, Laravel and Symfony downloads about 260 MB although each differs from its server by 1.3 to 2.5 MB. zstd level 11 is done.

## What changes

1. **App images keep the server layer** (largest gain, about 175 MB for those three). Same filesystem, only the layer list changes.
2. Later, measure first: server images keep the PHP layer (about 97 MB instead of 250 MB for three servers). Riskier: replaced base files stay in the lower layer.

Before step 1:

- Cleanup hooks run only in the squash, and `10-upgrade` in an app build would copy upgraded packages into the app layer: apps must not upgrade.
- App fingerprints lack the parent digest (`build/config.sh`, only `IS_SERVER`), so an app could stay on an old server layer.
- The inherited layer digest must survive `force-compression=true`.

Rejected: zstd:chunked, eStargz, splitting one image into layers, gzip. None helps a default Docker client.
