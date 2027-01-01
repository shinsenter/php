#!/bin/bash
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
# Builds each platform (one layer, see build.dockerfile), pushes it to
# a per-platform tag, then joins those tags into the multi-platform tags.
# The docker driver cannot push by digest, so the build-<platform> tags stay.
set -e

BASE_DIR="$(git rev-parse --show-toplevel)"
CONTEXT="$BASE_DIR/.dockerfile-x"

REPOS=(shinsenter/dockerfile-x ghcr.io/shinsenter/dockerfile-x)
VERSIONS=(v1 latest)
PLATFORMS=(linux/amd64 linux/arm64/v8)

git -C "$BASE_DIR" submodule update --init .dockerfile-x/upstream

sources=()

for platform in "${PLATFORMS[@]}"; do
    slug="${platform//\//-}"

    docker buildx build --pull --platform "$platform" --provenance=true --sbom=true \
        --push $(printf -- "-t %s:build-$slug " "${REPOS[@]}") \
        -f "$CONTEXT/build.dockerfile" "$CONTEXT"
    sources+=("build-$slug")
done

for repo in "${REPOS[@]}"; do
    docker buildx imagetools create \
        $(printf -- "-t $repo:%s " "${VERSIONS[@]}") \
        $(printf -- "$repo:%s " "${sources[@]}")
done
