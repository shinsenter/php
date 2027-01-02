#!/usr/bin/env bash
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

set -e
BASE_DIR="$(git rev-parse --show-toplevel)"
LOG_DIR="$BASE_DIR/tests/logs"
SQUASH_SCRIPT="$BASE_DIR/build/docker-squash/docker-squash.sh"

mkdir -p "$LOG_DIR"

if [ ! -x "$SQUASH_SCRIPT" ]; then
    echo "No squash script." 1>&2
    exit 1
fi

if [ "$1" = "clean" ] || [ "$1" = "clear" ]; then
    rm -rf "$LOG_DIR/"* /tmp/helper_cache
    shift
fi

################################################################################

slugify() {
    echo "$1" | \
        tr '[:upper:]' '[:lower:]' | \
        sed -E 's/[^a-z0-9\.]+/-/g' | \
        sed -E 's/^-+|-+$//g'
}

################################################################################

# Without GITHUB_ENV the values come out quoted, which eval needs
eval $(GITHUB_ENV= BUILD_TAG_PREFIX=${BUILD_TAG_PREFIX:-local-} $BASE_DIR/build/config.sh "$@" 2>/dev/null | grep -vF 'BUILD_DESC')

if [ "$SKIP_BUILD" = "1" ]; then
    echo "Skip building $BUILD_TAG."
    exit 0
fi

# base-os and base-s6 have no PHP version, so no PHP image to build first;
# RECURSIVE=0 reuses the parent images already built
if [ "${RECURSIVE:-1}" != 0 ] && [ -n "$BUILD_FROM_IMAGE" ] && [ -n "$PHP_VERSION" ]; then
    deps=""
    case "$BUILD_FROM_IMAGE" in
        */php)              deps="${PHP_VARIANT/-$1/}"; deps="${deps:-cli}" ;;
        */phpfpm-apache)    deps="with-apache" ;;
        */phpfpm-nginx)     deps="with-nginx" ;;
        */roadrunner)       deps="with-roadrunner" ;;
        */frankenphp)       deps="with-f8p" ;;
        *)  # a webapp image that another webapp is built from
            [ -d "$BASE_DIR/src/webapps/${BUILD_FROM_IMAGE##*/}" ] && deps="app-${BUILD_FROM_IMAGE##*/}"
            ;;
    esac

    if [ -n "$deps" ]; then
        echo "INFO: $BUILD_TAG needs $BUILD_FROM_IMAGE"
        $0 "$1" "$deps" "$3" "$4"
        if [ $? -ne 0 ]; then
            echo "ERROR: Failed to build $BUILD_FROM_IMAGE"
            exit 1
        fi
    fi
fi

# A server or app is built first, then squashed onto its local parent tag below
if [ "$SKIP_SQUASH" = "1" ] || [ -n "$BUILD_PARENT" ]; then
    command="docker buildx build -f $BUILD_DOCKERFILE $BUILD_CONTEXT"
else
    dockerfile="$BUILD_DOCKERFILE"
    if [ "$(dirname "$dockerfile")" != "$BUILD_CONTEXT" ]; then
        dockerfile="$BUILD_CONTEXT/${BUILD_DOCKERFILE##*/}"
        cp -f "$BUILD_DOCKERFILE" "$dockerfile"
        trap 'rm -f "$dockerfile"' EXIT
    fi
    command="$SQUASH_SCRIPT $dockerfile"
fi

# The pipe to tee hides the exit status, so it goes through a file
status_file="$(mktemp)"

{
    status=0
    echo ""
    echo "-------------------------------------------------"
    echo "📦 $BUILD_DATE Build: $BUILD_TAG"
    $command --tag "$BUILD_TAG" \
        --provenance=true --sbom=true \
        --platform  "linux/${PLATFORM:-$(uname -m)}" \
        --build-arg APACHE_VERSION=$APACHE_VERSION \
        --build-arg BUILD_DATE=$BUILD_DATE \
        --build-arg BUILD_DESC=$BUILD_TAG \
        --build-arg BUILD_FROM_IMAGE=$BUILD_FROM_IMAGE \
        --build-arg BUILD_NAME=$BUILD_TAG \
        --build-arg BUILD_SOURCE_IMAGE=$BUILD_SOURCE_IMAGE \
        --build-arg BUILD_TAG=$BUILD_TAG \
        --build-arg BUILD_TAG_PREFIX=$BUILD_TAG_PREFIX \
        --build-arg DEBUG=$BUILD_DEBUG \
        --build-arg NGINX_VERSION=$NGINX_VERSION \
        --build-arg OS_BASE=$OS_BASE \
        --build-arg OS_VERSION=$OS_VERSION \
        --build-arg PHP_SKIP_MODULES="$PHP_SKIP_MODULES" \
        --build-arg PHP_VARIANT=$PHP_VARIANT \
        --build-arg PHP_VERSION=$PHP_VERSION \
        --build-arg S6_PATH=$S6_PATH \
        --build-arg S6_VERSION=$S6_VERSION || status=$?
    if [ "$status" -eq 0 ] && [ "$SKIP_SQUASH" != "1" ] && [ -n "$BUILD_PARENT" ]; then
        source "$BASE_DIR/build/helpers.sh"
        parent="${BUILD_PARENT%@*}"
        platform="linux/${PLATFORM:-$(uname -m)}"
        squashed="$(mktemp)"

        { check_parent_layers "$parent" "$BUILD_TAG" "$platform" \
            && SQUASH_CMD="$SQUASH_SCRIPT" squash_dockerfile "$BUILD_TAG" "$parent" "$platform" >"$squashed" \
            && docker buildx build -f "$squashed" "$BUILD_CONTEXT" --tag "$BUILD_TAG" \
                --provenance=true --sbom=true --platform "$platform" \
            && check_parent_layers "$parent" "$BUILD_TAG" "$platform"; } || status=$?
        rm -f "$squashed"
    fi
    echo "$status" >"$status_file"
} 2>&1 | tee "$LOG_DIR/$(date +%Y%m%d)-build-$(slugify "${BUILD_TAG/shinsenter\//}").txt"

exit_code="$(cat "$status_file")"
rm -f "$status_file"

if [ "$BUILD_CONTEXT" != "$BASE_DIR/src/php" ]; then
    rm -rf "$BUILD_CONTEXT/meta.dockerfile"
fi

exit "${exit_code:-1}"

# Example: PLATFORM=amd64 ./tests/build-test.sh alpine with-nginx 8.5
