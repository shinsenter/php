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

Step 1: app images keep the server layer. Details in `design.md`.

- [x] `build/config.sh`: `BUILD_PARENT` for `app-*` and `utl-*` only when the parent digest is `sha256:`, cache key `layers:parent`, exported.
- [x] `build/helpers.sh`: `squash_onto_parent` (last stage from the pinned parent, sync `RUN` with the tree check) and `check_parent_layers`.
- [x] `tests/run.sh`: `squash_onto_parent` keeps every metadata line and pins the `FROM`, no change without a parent. `config`: `BUILD_PARENT` set for an app, empty for a server and for an unknown digest.
- [x] `.github/workflows/template-common.yml`: the squash step pulls the parent, checks its layers, uses `squash_onto_parent`.
- [x] `tests/build-test.sh`: same path for apps, with the local parent tag.
- [x] `.github/workflows/test-build.yml`: layer list and parent check for every `app-*` image.
- [ ] `tests/run.sh` passes. Then ask for the Test build run (Verify 2).
- [ ] After approval: Build all on the branch with `dev-` (Verify 3), read the manifests, then `Compose test` (Verify 4).
- [ ] Go or drop with the numbers. On go: fold the rules into `openspec/specs/build-fingerprint/spec.md`, a line in `AGENTS.md`, delete this folder.
