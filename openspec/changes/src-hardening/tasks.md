<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Tasks

Start after `kiss-hardening` is verified. Ship tasks 1 to 4 and 6 together: each changes a fingerprint.

Coded and checked offline. The "approved build" parts of each Verify line are still open.

## 1. Check the release URL of five web apps

- [x] Files: `webapps/{coolify,espocrm,invoiceshelf,joomla,matomo}/<name>.dockerfile`. Read the URL or tag into a variable with
  `CURL_OPTIONS='-f --no-insecure'`, stop with a message when it is empty, then call `env-default`. Same change for the flags in `prestashop`.
- Gain: no image with a broken `INITIAL_PROJECT`.
- Verify: `tests/run.sh lint`. Approved build of one app of each shape (`app-matomo`, `app-joomla`): the baked value is unchanged. A wrong repo name fails the build.
- Risk: low. The value must be written exactly as today.

## 2. Check TLS for the Magento config

- [x] File: `webapps/magento/magento.dockerfile` (`CURL_OPTIONS=-f` becomes `-f --no-insecure`).
- Verify: approved build of `app-magento`, or `tests/run.sh lint` plus the same `curl` call on the host.
- Risk: low.

## 3. Pin ngx_brotli

- [x] Files: `php/with-nginx/nginx-build` (`add_brotli`), `build/helpers.sh` (`cache_nginx_source`). Use one commit in both, today `53e0fb55f250f48fe80c0ddbf6c0f7103cdbaae1`
  (`.../archive/<commit>.tar.gz`). Update the two comments.
- Verify: `tests/run.sh`. Approved build `with-nginx`: `nginx -V` lists `ngx_brotli`, because a failed download only drops brotli.
- Risk: low. Bumping the pin becomes a manual step.

## 4. Pin yq

- [x] File: `php/with-roadrunner/roadrunner-install.dockerfile` (`mikefarah/yq:4`).
- Verify: approved build `with-roadrunner`: `yq --version` shows 4.
- Risk: low.

## 5. Refresh meta.dockerfile

- [x] File: `build/helpers.sh` (`prepare_build_context`): copy `meta.dockerfile` on every run when the context is not `src/php`, not only when missing.
  `git ls-files` must still show only `src/php/meta.dockerfile`.
- Verify: `tests/run.sh`; after `build/config.sh` for `app-sulu`, `cmp` shows the copy equals the source.
- Risk: low. Meanwhile, delete the two stale copies before a local build.

## 6. Tidy src/php/common (approved by the owner)

- [x] Files: moves and path edits listed in `layout.md`. Use `git mv`. No content change beyond paths.
- Gain: OS, PHP and web files are apart, which makes a second base easy to place.
- Verify: `tests/run.sh`, `git grep -n 'common/'`, then approved builds of each server with identical file lists before and after.
- Risk: medium. A missed path fails the build; every image rebuilds.
