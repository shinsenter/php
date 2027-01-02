#!/usr/bin/env bash
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

HELPER_CACHE_DIR="${HELPER_CACHE_DIR:-/tmp/helper_cache}"

################################################################################
# Versions
################################################################################

verlte() {
    printf '%s\n' "$1" "$2" | sort -C -V
}

verlt() {
    ! verlte "$2" "$1"
}

is_active_version() {
    verlt "8.2" "$1"
}

################################################################################
# Remote content
################################################################################

# Three attempts, 10s then 40s apart;
# only the output of a successful one is printed
retry() {
    local out attempt
    for attempt in 1 2 3; do
        if out="$("$@")"; then
            [ -z "$out" ] || printf '%s\n' "$out"
            return 0
        fi
        [ -z "$out" ] || printf '%s\n' "$out" >&2
        [ "$attempt" = 3 ] || sleep "$((attempt * attempt * ${RETRY_DELAY:-10}))"
    done
    return 1
}

fetch_with_cache() {
    local url="$1"

    url="${url%-}"
    url="${url%&}"
    url="${url%\/}"

    local cache_dir="$HELPER_CACHE_DIR"
    local today="$(date +"%Y%m%d")"
    local hash="$(echo -n "$url" | md5sum | awk '{print $1}')"
    local cache_file="${cache_dir}/${today}_${hash}.cache"

    mkdir -p "$cache_dir"
    shift

    if [ -f "$cache_file" ]; then
        echo "Cache found for $url" >&2
        cat "$cache_file"
    else
        echo "Fetching $url" >&2
        local body status content=""
        body="$(mktemp)"
        if [ "$TOKEN" != "" ]; then
            status="$(curl --retry 3 --retry-delay 5 -sSLR -o "$body" -w '%{http_code}' $@ \
                --header "Authorization: Bearer $TOKEN" \
                "$url")"
        else
            status="$(curl --retry 3 --retry-delay 5 -sSLR -o "$body" -w '%{http_code}' $@ "$url")"
        fi
        [ "$?" -eq 0 ] && content="$(cat "$body")"
        rm -f "$body"

        # A rate limit or an outage must not be read again as the answer
        case "$status" in
            200|404)
                if [ -n "$content" ]; then
                    echo "$content" | tr -d '[:cntrl:]' >"$cache_file"
                    cat "$cache_file"
                    return 0
                fi
                ;;
        esac
        [ -z "$content" ] || echo "$content" | tr -d '[:cntrl:]'
        echo "Failed to fetch content from $url (HTTP $status)" >&2
        return 1
    fi
}

github_api() {
    TOKEN="$GITHUB_TOKEN" fetch_with_cache "https://api.github.com/repos/$1"
}

dockerhub_api() {
    local auth=
    if [ -n "$DOCKERHUB_USERNAME" ] && [ -n "$DOCKERHUB_PASSWORD" ]; then
        auth="-u $DOCKERHUB_USERNAME:$DOCKERHUB_PASSWORD"
    fi
    fetch_with_cache "https://registry.hub.docker.com/v2/repositories/$1" "$auth"
}

parse_json() {
    local json="$1"
    local limit="${2:-1}"
    local jq_query="${3:-.}"
    local result="$(echo "$json" | jq -r "$jq_query" | head -n "$limit")"

    if [ -z "$result" ]; then
        return 1
    fi

    echo "$result"
}

get_github_latest_tag() {
    parse_json "$(github_api "$1/tags?per_page=5&")" "${2:-1}" \
        '.[] | if type == "object" then (.name // empty) else empty end'
}

get_github_latest_release() {
    local json
    json="$(github_api "$1/releases/latest")" || return 1
    parse_json "$json" 1 '.tag_name // empty'
}

get_dockerhub_tag_digest() {
    local json
    json="$(dockerhub_api "$1/tags/$2")" || return 1
    # Old tags have a null digest, the push time is stable
    parse_json "$json" 1 '.digest // .tag_last_pushed // empty'
}

# Only a 404 counts as missing, so an outage skips no build
dockerhub_tag_missing() {
    local json
    json="$(dockerhub_api "$1/tags/$2" 2>/dev/null)" || return 1
    case "$json" in *"httperror 404"*) return 0 ;; esac
    return 1
}

get_dockerhub_tag_digest_or_now() {
    local digest
    digest="$(get_dockerhub_tag_digest "$@")" || true
    echo "${digest:-unknown-$(date +%s)}"
}

cache_dockerhub_digest() {
    get_dockerhub_tag_digest "$@" >/dev/null || true
}

# "os" and empty are refused: Nginx is always built from source
resolve_nginx_version() {
    local want="$1" label page
    case "$want" in
        mainline) label=Mainline ;;
        stable)   label=Stable ;;
        ""|os)    echo "NGINX_VERSION must be mainline, stable or a number" >&2; return 1 ;;
        *)        echo "$want"; return 0 ;;
    esac
    page="$(fetch_with_cache "https://nginx.org/en/download.html")" || return 1
    echo "$page" \
        | sed -n "s|.*<h4>$label version</h4>||p" \
        | grep -oE 'nginx-[0-9]+(\.[0-9]+)+\.tar\.gz' \
        | head -n 1 | sed 's/^nginx-//; s/\.tar\.gz$//'
}

# "os" and empty are refused: Apache is always built from source
resolve_apache_version() {
    local want="$1" page
    case "$want" in
        stable) ;;
        ""|os)  echo "APACHE_VERSION must be stable or a number" >&2; return 1 ;;
        *)      echo "$want"; return 0 ;;
    esac
    page="$(fetch_with_cache "https://httpd.apache.org/download.cgi")" || return 1
    echo "$page" \
        | grep -oE 'httpd-[0-9]+(\.[0-9]+)+\.tar\.gz' \
        | head -n 1 | sed 's/^httpd-//; s/\.tar\.gz$//'
}

################################################################################
# Downloads once per run for the build steps
################################################################################

WPCLI_URL="${WPCLI_URL:-https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar}"

download_file() {
    curl --retry 3 --retry-delay 5 -fsSLo "$2" "$1"
}

cache_file() {
    mkdir -p "$HELPER_CACHE_DIR"
    download_file "$1" "$HELPER_CACHE_DIR/$2"
}

cache_middleware_sources() {
    local tag version

    tag="$(get_github_latest_release "google/brotli")" || return 1
    version="${tag#v}"
    cache_file "https://github.com/google/brotli/archive/refs/tags/v$version.tar.gz" \
        "brotli-$version.tar.gz" || return 1

    tag="$(get_github_latest_release "curl/curl")" || return 1
    version="$(echo "${tag#curl-}" | tr _ .)"
    cache_file "https://curl.se/download/curl-$version.tar.xz" \
        "curl-$version.tar.xz" || return 1
}

cache_nginx_source() {
    local version
    version="$(resolve_nginx_version "${NGINX_VERSION:-mainline}")" || return 0
    [ -n "$version" ] || return 0
    cache_file "https://nginx.org/download/nginx-$version.tar.gz" "nginx-$version.tar.gz" \
        || echo "Cannot cache Nginx $version" >&2
    # Same commit as in src/php/with-nginx/nginx-build
    cache_file "https://github.com/google/ngx_brotli/archive/53e0fb55f250f48fe80c0ddbf6c0f7103cdbaae1.tar.gz" "ngx_brotli.tar.gz" \
        || echo "Cannot cache ngx_brotli" >&2
}

cache_apache_source() {
    local version
    version="$(resolve_apache_version "${APACHE_VERSION:-stable}")" || return 0
    [ -n "$version" ] || return 0
    cache_file "https://dlcdn.apache.org/httpd/httpd-$version.tar.gz" "httpd-$version.tar.gz" \
        || cache_file "https://archive.apache.org/dist/httpd/httpd-$version.tar.gz" "httpd-$version.tar.gz" \
        || echo "Cannot cache Apache $version" >&2
    cache_file "https://downloads.apache.org/httpd/httpd-$version.tar.gz.sha256" "httpd-$version.tar.gz.sha256" \
        || echo "Cannot cache the Apache $version checksum" >&2
}

cache_s6_sources() {
    local version="${S6_VERSION:-}" name url
    case "$version" in ""|latest) version="$(get_github_latest_tag "just-containers/s6-overlay" 1)" ;; esac
    [ -n "$version" ] || return 0
    for name in s6-overlay-noarch syslogd-overlay-noarch \
        s6-overlay-x86_64 s6-overlay-aarch64 s6-overlay-arm s6-overlay-i686 s6-overlay-s390x; do
        url="https://github.com/just-containers/s6-overlay/releases/download/$version/$name.tar.xz"
        cache_file "$url" "s6-$version-$name.tar.xz" || echo "Cannot cache $name $version" >&2
        cache_file "$url.sha256" "s6-$version-$name.tar.xz.sha256" || echo "Cannot cache $name $version checksum" >&2
    done
}

cache_wpcli_source() {
    local file="$HELPER_CACHE_DIR/wp-cli.phar" expected actual
    expected="$(fetch_with_cache "$WPCLI_URL.sha512" | awk '{print $1}')"
    if cache_file "$WPCLI_URL" wp-cli.phar && [ -n "$expected" ]; then
        actual="$(shasum -a 512 "$file" | awk '{print $1}')"
        [ "$actual" = "$expected" ] && return 0
        echo "Checksum mismatch for wp-cli.phar, not cached" >&2
    fi
    rm -f "$file"
    echo "Cannot cache wp-cli.phar" >&2
}

cache_run_inputs() {
    local distro version variant

    echo "Generating cache keys..."
    get_github_latest_tag "composer/composer"
    get_github_latest_tag "just-containers/s6-overlay"
    get_github_latest_tag "mlocati/docker-php-extension-installer"
    get_github_latest_tag "roadrunner-server/roadrunner"
    cache_middleware_sources
    cache_apache_source
    cache_nginx_source
    cache_s6_sources
    cache_wpcli_source
    get_ipe_unsupported "${1:-8.5}" >/dev/null || true

    for distro in debian alpine; do
        cache_dockerhub_digest "library/$distro" latest
        [ "$distro" = "debian" ] && distro=""
        for version; do
            for variant in cli fpm zts; do
                cache_dockerhub_digest "library/php" "${version}-${variant}${distro:+-$distro}"
                [ "$variant$version" = "zts8.6" ] && cache_dockerhub_digest "library/php" "${version}-rc-${variant}${distro:+-$distro}"
                if [ "$variant" = "zts" ] && verlte "8.2" "$version"; then
                    cache_dockerhub_digest "dunglas/frankenphp" "1-php${version}${distro:+-$distro}"
                fi
            done
        done
    done
    cache_dockerhub_digest "library/ubuntu" latest
}

################################################################################
################################################################################

parse_ipe_unsupported() {
    awk -v v="${1%-rc}" '
        /^#/ || NF < 2 { next }
        {
            found = 0
            for (i = 2; i <= NF; i++) if ($i == v) found = 1
            if (found) ok++; else miss = miss $1 "\n"
        }
        END { if (ok > 0) printf "%s", miss }'
}

get_ipe_unsupported() {
    local data="$HELPER_CACHE_DIR/ipe-supported-extensions"

    if [ -z "$(find "$data" -size +0 -mmin -120 2>/dev/null)" ]; then
        mkdir -p "$HELPER_CACHE_DIR"
        # Temporary file first: parallel runs must not read a half written one
        download_file "https://raw.githubusercontent.com/mlocati/docker-php-extension-installer/master/data/supported-extensions" \
            "$data.$$" 2>/dev/null && [ -s "$data.$$" ] && mv -f "$data.$$" "$data" || { rm -f "$data.$$"; return 1; }
    fi
    parse_ipe_unsupported "$1" < "$data"
}

get_php_skip_modules() {
    local unsupported module
    unsupported="$(get_ipe_unsupported "$1")" || return 1
    [ -n "$unsupported" ] || return 0
    for module in $(sed -n '/^modules=(/,/^)/p' "$BASE_DIR/src/php/common/php/php-extensions.dockerfile" \
        | grep -E '^ +[a-z_0-9]+$' | tr -d ' '); do
        case "
$unsupported
" in
            *"
$module
"*) echo "$module" ;;
        esac
    done
}

################################################################################
# Published images
################################################################################

image_manifest() {
    docker buildx imagetools inspect --raw "$1" 2>/dev/null
}

get_image_fingerprint() {
    image_manifest "$1" \
        | jq -r '.annotations["org.shinsenter.build.fingerprint"] // empty' 2>/dev/null
}

manifest_size() {
    jq -r '[.config.size // 0] + [.layers[]?.size] | add // empty' 2>/dev/null
}

get_image_size() {
    local image="$1" arch="${2:-amd64}" digest
    digest="$(image_manifest "$image" \
        | jq -r --arg arch "$arch" '[.manifests[]? | select(.platform.os == "linux" and .platform.architecture == $arch)][0].digest // empty' 2>/dev/null)"
    [ -n "$digest" ] || return 0
    image_manifest "${image%:*}@$digest" | manifest_size
}

################################################################################
# Squash onto the parent
################################################################################

# docker-squash falls back to one layer when the parent has no shell:
# here that is an error.
# Usage: squash_dockerfile <image> <parent> <platform>
squash_dockerfile() {
    local out
    out="$(DEBUG= "$SQUASH_CMD" "$1" -p --platform "$3" ${2:+--parent "$2"})" || return 1
    if [ -n "$2" ] && ! grep -qF "FROM $2 AS squashed-" <<<"$out"; then
        echo "$1 is not squashed onto $2" >&2
        return 1
    fi
    printf '%s\n' "$out"
}

# Without --platform, Docker 29.4 reads the host variant and gets null
# when only another platform was pulled
image_layers() {
    docker image inspect --platform "$2" --format '{{json .RootFS.Layers}}' "$1"
}

# The squash must start from the exact parent the image was built on.
# Usage: check_parent_layers <parent> <image> <platform>
check_parent_layers() {
    starts_with_layers "$(image_layers "$1" "$3")" "$(image_layers "$2" "$3")" && return 0
    echo "$2 is not built on $1" >&2
    return 1
}

# True when the JSON list of layers $2 starts with the non-empty list $1
starts_with_layers() {
    jq -en --argjson p "$1" --argjson i "$2" \
        '($p | length) > 0 and $p == $i[:($p | length)]' >/dev/null 2>&1
}

# Usage: registry_layers <image> <platform>
registry_layers() {
    local manifest os arch variant digest repo="${1%@*}"
    [[ "${repo##*/}" != *:* ]] || repo="${repo%:*}"
    IFS=/ read -r os arch variant <<<"$2"

    manifest="$(image_manifest "$1")"
    if jq -e '.manifests' <<<"$manifest" >/dev/null 2>&1; then
        digest="$(jq -r --arg os "$os" --arg arch "$arch" --arg v "$variant" \
            '[.manifests[] | select(.platform.os == $os and .platform.architecture == $arch
                and ($v == "" or .platform.variant == $v))][0].digest // empty' <<<"$manifest")"
        [ -n "$digest" ] || return 1
        manifest="$(image_manifest "$repo@$digest")"
    fi

    jq -c '[.layers[]?.digest]' <<<"$manifest"
}

# Usage: check_shared_layers <parent> <image> <platform>
check_shared_layers() {
    starts_with_layers "$(registry_layers "$1" "$3")" "$(registry_layers "$2" "$3")" && return 0
    echo "$2 does not share the layers of $1 for $3" >&2
    return 1
}

################################################################################
# Targets of the security rebuild
################################################################################

# Entries are <app>:<os>:<version>, with an optional =<key>. Images without
# a PHP version use "-"
is_security_target() {
    local target="$2:${3:-debian}:${4:--}"
    case " $1 " in *" $target "* | *" $target="*) return 0 ;; esac
    return 1
}

################################################################################
# Build plan for the workflows
################################################################################

# amd64 and 386 build on x64, arm on arm, the rest under QEMU
plan_matrix() {
    jq -cn --arg platforms "$1" '
        $platforms | split(",") | map(select(. != "")) | map({
          platform: .,
          slug: gsub("/"; "-"),
          runner: (if . == "linux/amd64" or . == "linux/386" then "ubuntu-26.04" else "ubuntu-26.04-arm" end),
          qemu: (if test("^linux/arm/") then "arm" elif test("ppc64le|s390x") then ltrimstr("linux/") else "" end)
        })'
}

env_value() {
    sed -n "s/^$1=//p" "$2" | tail -n 1
}

# Writes <dir>/<id>.env, and <dir>/<id>.rows with one row per platform
# when the image needs a build
plan_image() {
    local dir="$1" id="$2" os="$3" app="$4" php_version="$5"
    local env="$dir/$id.env" platforms fingerprint readme

    rm -f "$env" "$dir/$id.rows"
    if ! GITHUB_ENV=/dev/null BUILD_ENV_FILE="$env" \
        "$BASE_DIR/build/config.sh" "$os" "$app" "$php_version" >"$dir/$id.log" 2>&1; then
        cat "$dir/$id.log" >&2
        return 1
    fi

    readme="$(env_value BUILD_README "$env")"
    if [ "$(env_value UPDATE_README "$env")" = "1" ] && [ -n "$readme" ]; then
        printf '%s\t%s\t%s\n' "$(env_value BUILD_NAME "$env")" "${readme#"$BASE_DIR"/}" "$(env_value BUILD_DESC "$env")" \
            >"$dir/readme/readme-$(printf '%s' "$(env_value BUILD_NAME "$env") $(env_value BUILD_TAG "$env")" | md5sum | cut -c1-12)"
    fi

    [ "$(env_value SKIP_BUILD "$env")" = "1" ] && return 0
    platforms="$(env_value BUILD_PLATFORM "$env")"
    fingerprint="$(env_value BUILD_FINGERPRINT "$env")"
    plan_matrix "$platforms" | jq -c --arg id "$id" --arg name "$php_version $app ${os:-debian}" --arg fingerprint "$fingerprint" '
        map(.slug) as $slugs
        | map(. + {id: $id, name: $name, fingerprint: $fingerprint, expected: ($slugs | length), slugs: ($slugs | join(" "))})' \
        >"$dir/$id.rows"
}

# One plan per app and OS ("debian" is the empty OS). A failed image is
# reported, the others are still planned.
plan_images() {
    local dir="$1" php_version="$2" apps="$3" oses="$4" filter="$5"
    local app os status=0

    mkdir -p "$dir/readme"
    for app in $apps; do
        [ -z "$filter" ] || [[ "$filter" == *" $app "* ]] || continue
        for os in $oses; do
            [ "$os" = "debian" ] && os=""
            plan_image "$dir" "$app-${os:-debian}${php_version:+-$php_version}" "$os" "$app" "$php_version" || {
                echo "::error::Cannot plan $app ${os:-debian} $php_version"
                status=1
            }
        done
    done
    return $status
}

# The outputs of a plan job: skip, the build rows, and the env of each image
plan_outputs() {
    local dir="$1" matrix

    matrix="$(cat "$dir"/*.rows 2>/dev/null | jq -cs 'add // []')"
    if [ "$matrix" = "[]" ]; then
        echo "skip=1"
        echo 'matrix=[{"id":"none","name":"none","platform":"none","slug":"none","runner":"ubuntu-26.04","qemu":""}]'
        echo "envs={}"
        return 0
    fi
    echo "skip=0"
    echo "matrix=$matrix"
    echo "envs=$(jq -r '.[].id' <<<"$matrix" | sort -u | while read -r id; do
        jq -Rs --arg id "$id" '{($id): .}' "$dir/$id.env"
    done | jq -cs add)"
}

github_env() {
    local name="$1"; shift
    if [ -t 1 ] || [ -z "$GITHUB_ENV" ]; then
        echo "$name='$*'"
        return 0
    fi
    echo "$name=$*"
    echo "$name=$*" >> "$GITHUB_ENV"
    [ -z "$BUILD_ENV_FILE" ] || echo "$name=$*" >> "$BUILD_ENV_FILE"
    return 0
}

################################################################################
# Build context and hashes
################################################################################

find_backport_dir() {
    [ -n "$1" ] && [ -d "$BASE_DIR/src/php-backports/php$1" ] && echo "$BASE_DIR/src/php-backports/php$1"
    return 0
}

prepare_build_context() {
    local dockerfile="$1" context="$2" php_version="$3" backports

    [ ! -d "$context/rootfs" ] && mkdir -p "$context/rootfs"
    mkdir -p "$context/helper_cache"
    [ "$context" -ef "$BASE_DIR/src/php" ] || \
        cp -pf "$BASE_DIR/src/php/meta.dockerfile" "$context/meta.dockerfile"

    if [ "$dockerfile" = "$BASE_DIR/src/php/base-php/base-php.dockerfile" ] && [ "$CHECK_ONLY" != "1" ]; then
        backports="$(find_backport_dir "$php_version")"
        rm -rf "$context/php-backports"
        mkdir -p "$context/php-backports"
        [ -n "$backports" ] && cp -pR "$backports" "$context/php-backports/"
    fi
    return 0
}

hash_files() {
    sort -dbfi | xargs -r shasum 2>/dev/null
}

# A chmod alone changes the image too
hash_files_and_modes() {
    local file i=0 files=() readable=() sums=()
    while IFS= read -r file; do
        files+=("$file")
        [ -r "$file" ] && readable+=("$file")
    done < <(sort -dbfi)
    # One shasum call: it starts Perl, far too slow once per file.
    # Only readable files go in, so the sums stay in step with them
    if [ "${#readable[@]}" -gt 0 ]; then
        while IFS= read -r file; do sums+=("$file"); done \
            < <(printf '%s\0' "${readable[@]}" | xargs -0 shasum 2>/dev/null)
    fi
    for file in "${files[@]}"; do
        [ -x "$file" ] && echo "+x $file"
        [ -r "$file" ] && echo "${sums[i++]}"
    done
}

# INCLUDEd fragments and file modes count,
# other images' Dockerfiles and Markdown do not
get_context_hash() {
    local context="$1" own folder fragment name unused="-"
    own="$(basename "${2%.dockerfile}")"
    for folder in "$context"/*/; do
        folder="${folder%/}"
        unused="$unused"$'\n'"$folder/${folder##*/}.dockerfile"
    done
    if [ "${own#with-}" = "$own" ] && grep -q '^INCLUDE \./common/' "$2" 2>/dev/null; then
        for fragment in "$context"/common/*/*.dockerfile; do
            name="${fragment#"$context"/}"
            grep -qE "^INCLUDE \./${name%.dockerfile}(\.dockerfile)?$" "$2" \
                || unused="$unused"$'\n'"$fragment"
        done
    fi
    find "$context" -type f ! -name .DS_Store ! -name '*.md' \
        ! -path '*/php-backports/*' \
        ! \( -path "$context/*.dockerfile" ! -path "$context/*/*" ! -name 'meta.dockerfile' \) \
        ! \( -path "$context/with-*/*" ! -path "$context/$own/*" \) \
        | grep -vxF -e "$unused" | hash_files_and_modes | shasum | head -c10
}

path_hash() {
    if [ "$#" -eq 0 ]; then
        echo -n "" | shasum
        return
    fi

    for target; do
        if [ -n "$target" ]; then
            if [ -d "$target" ]; then
                find "$target" -type f ! -name '.*' ! -name '*.md' | hash_files
            elif [ -f "$target" ]; then
                shasum "$target" 2>/dev/null
            else
                echo -n "$@" | shasum 2>/dev/null
            fi
        fi
    done
}
