#!/usr/bin/env bash
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
# check-updates.sh [version...]      PHP versions that need a build (default check)
# check-updates.sh start <versions> [security targets]
#                                    start "Build all" (needs gh and GH_TOKEN)
# check-updates.sh cve [work dir]    images with an installable OS CVE fix
#                                    (needs gh, jq and Docker)
# check-updates.sh cleanup [days]    delete finished runs (default 7)

BASE_DIR="$(git rev-parse --show-toplevel)"
source "$BASE_DIR/build/helpers.sh"
source "$BASE_DIR/build/versions.sh"

FAILED_BUILD_WAIT=10800
KEEP_DAYS_DEFAULT=7

################################################################################
# check: PHP versions that need a new build
################################################################################

# Runs in xargs, so it is exported
probe() {
    local app="$1" os="$2" version="$3"
    local result
    [ "$os" = "debian" ] && os=""
    [ "$version" = "-" ] && version=""
    result="$("$BASE_DIR/build/config.sh" "$os" "$app" "$version" 2>/dev/null | tail -n 1)"
    echo "${version:--} ${os:-debian} $app ${result:-error}"
}
export -f probe

check_updates() {
    local versions=("$@") version os app apps results stale ordered

    export CHECK_ONLY=1
    export PUBLISH_TO_GHCR="${PUBLISH_TO_GHCR:-1}"
    export BASE_DIR

    [ "${#versions[@]}" -eq 0 ] && versions=("${ALL_PHP_VERSIONS[@]}")

    jobs_file="$(mktemp)"
    trap 'rm -f "$jobs_file"' EXIT

    {
        echo "base-s6 alpine -"
        echo "base-os debian -"
        echo "base-os ubuntu -"
        echo "base-os alpine -"
    } >"$jobs_file"

    for version in "${versions[@]}"; do
        for os in debian alpine; do
            if [ "$os" = "alpine" ] && ! has_alpine_php "$version"; then
                continue
            fi

            apps=(cli fpm zts)
            if ! is_outdated_php "$version"; then
                apps+=(with-apache with-nginx with-f8p with-roadrunner)
            fi

            for app in "${apps[@]}"; do
                echo "$app $os $version" >>"$jobs_file"
            done
        done
    done

    results="$(xargs -P 8 -L 1 bash -c 'probe $0 $1 $2' <"$jobs_file" | sort)"

    echo "$results" | awk '{ printf "%-8s %-8s %-16s %s\n", $1, $2, $3, $4 }' >&2

    stale="$(echo "$results" | awk '$4 != "up-to-date" && $1 != "-" { print $1 }' | sort -u)"

    if echo "$results" | awk '$4 != "up-to-date" && $1 == "-" { found=1 } END { exit !found }'; then
        stale="$(printf '%s\n%s\n' "$stale" "${versions[0]}" | sort -u)"
    fi

    ordered=()
    for version in "${versions[@]}"; do
        if echo "$stale" | grep -qx -- "$version"; then
            ordered+=("$version")
        fi
    done

    echo "PHP versions to build: ${ordered[*]:-none}" >&2
    echo "${ordered[*]}"
    [ -z "$GITHUB_OUTPUT" ] || echo "versions=${ordered[*]}" >> "$GITHUB_OUTPUT"
}

################################################################################
################################################################################

# GNU date on the runners, BSD date on a Mac
seconds_since() {
    local then
    then="$(date -d "$1" +%s 2>/dev/null || date -j -u -f '%Y-%m-%dT%H:%M:%SZ' "$1" +%s)" || return 1
    echo $(( $(date +%s) - then ))
}

# GitHub cuts the run name at 512 characters, so the first target of each key
# comes first
security_order() {
    printf '%s\n' $1 | awk -F= '!seen[$2]++ { printf "%s ", $0; next } { rest = rest " " $0 } END { print rest }' | xargs
}

start_build() {
    local versions="$1" security="$2" active last age target version
    local extra=()

    active="$(gh run list --workflow build-all.yml --limit 20 --json status \
        --jq '[.[] | select(.status == "in_progress" or .status == "queued" or .status == "waiting" or .status == "pending")] | length')"
    if [ "$active" != "0" ]; then
        echo "Build all is still running ($active). Will check again later."
        return 0
    fi

    last="$(gh run list --workflow build-all.yml --limit 1 --json conclusion,createdAt \
        --jq '.[0] | select(.conclusion == "failure") | .createdAt')"
    if [ -n "$last" ]; then
        age="$(seconds_since "$last")" || age=
        if [ -n "$age" ] && [ "$age" -lt "$FAILED_BUILD_WAIT" ]; then
            echo "The last build failed ${age}s ago. Waiting before the next try."
            return 0
        fi
    fi

    for target in $security; do
        version="${target%%=*}"
        version="${version##*:}"
        [ "$version" != "-" ] || continue
        case " $versions " in
            *" $version "*) ;;
            *) versions="${versions:+$versions }$version" ;;
        esac
    done
    if [ -n "$security" ]; then
        # Empty would mean every version
        versions="${versions:-${MAINTAINED_PHP_VERSIONS[0]}}"
        extra=(-f apps="$(security_order "$security")")
    fi

    gh workflow run build-all.yml --ref main -f php_versions="$versions" \
        ${extra[@]+"${extra[@]}"}
    echo "Started Build all for: $versions${security:+ (security $security)}"
}

################################################################################
# cve: published images whose OS packages have an installable fix
################################################################################

CVE_BLOCK_WAIT=604800

cve_image() {
    local app="$1" os="$2" version="$3" suffix="" name
    [ "$os" != "alpine" ] || suffix="-alpine"

    case "$app" in
        base-os)         echo "ghcr.io/shinsenter/$os-s6:latest"; return ;;
        cli)             echo "ghcr.io/shinsenter/php:$version-cli$suffix"; return ;;
        with-apache)     name=phpfpm-apache ;;
        with-nginx)      name=phpfpm-nginx ;;
        with-f8p)        name=frankenphp ;;
        with-roadrunner) name=roadrunner ;;
    esac
    echo "ghcr.io/shinsenter/$name:php$version$suffix"
}

cve_report_ok() {
    jq -e '.Metadata.OS.Family' "$1" >/dev/null 2>&1
}

# "<family> <release>" of a Trivy report
cve_release() {
    jq -r '.Metadata.OS | "\(.Family) \(.Name)"' "$1" 2>/dev/null
}

# PkgName@FixedVersion of one Trivy report, nothing for an end of life distro
cve_fixed() {
    jq -r --arg levels "${CVE_REBUILD_SEVERITY:-HIGH,CRITICAL}" '
        ($levels | split(",")) as $levels
        | select(.Metadata.OS.EOSL != true)
        | .Results[]? | select(.Class == "os-pkgs") | .Vulnerabilities[]?
        | select(.Status == "fixed" and (.Severity | IN($levels[])))
        | "\(.PkgName)@\(.FixedVersion)"' "$1" | LC_ALL=C sort -u
}

# The fixes of <name>.json that <name>.upgradable says can be installed now
cve_installable() {
    local fix
    [ -f "$1.upgradable" ] || return 0
    cve_fixed "$1.json" | while read -r fix; do
        ! grep -qxF -- "${fix%@*}" "$1.upgradable" || echo "$fix"
    done
}

# Keys of the security builds of the last 7 days that are running or passed,
# from their run names
recent_security_runs() {
    local list created result title age target keys=" "
    list="$(gh run list --workflow build-all.yml --branch main --limit 100 \
        --json displayTitle,createdAt,conclusion \
        --jq '.[] | "\(.createdAt) \(.conclusion | if . == "" or . == null then "running" else . end) \(.displayTitle)"')" || return 1

    while read -r created result title; do
        # A failed or cancelled build is tried again at the next scan
        case "$result" in success | running) ;; *) continue ;; esac
        case "$title" in "Build all (security "*) ;; *) continue ;; esac
        age="$(seconds_since "$created")" || continue
        [ "$age" -lt "$CVE_BLOCK_WAIT" ] || continue
        title="${title#Build all (security }"
        for target in ${title%)}; do keys="$keys${target##*=} "; done
    done <<<"$list"
    echo "$keys"
}

# Images to force for one finding: fpm and zts follow cli, a server finding
# covers every maintained version on the same distro release
cve_expand() {
    local dir="$1" app="$2" os="$3" version="$4" release other

    case "$app" in
        base-os)
            echo "$app:$os:-"
            ;;
        cli)
            echo "cli:$os:$version"
            echo "fpm:$os:$version"
            ! verlt "$version" "8.6" || echo "zts:$os:$version"
            ;;
        *)
            release="$(cve_release "$dir/${app}_${os}_$version.json")"
            for other in "${MAINTAINED_PHP_VERSIONS[@]}"; do
                [ "$(cve_release "$dir/cli_${os}_$other.json")" = "$release" ] || continue
                echo "$app:$os:$other"
            done
            ;;
    esac
}

# Reads <app>_<os>_<version>.json and .upgradable, prints <target>=<key> lines
cve_targets() {
    local dir="$1" recent json app os version fixes key target

    if ! recent="$(recent_security_runs)"; then
        echo "Cannot list the earlier builds, no target" >&2
        return 1
    fi

    for json in "$dir"/*.json; do
        [ -e "$json" ] || continue
        IFS=_ read -r app os version <<<"$(basename "$json" .json)"
        if ! cve_report_ok "$json"; then
            echo "Failed scan: $app:$os:$version" >&2
            continue
        fi

        fixes="$(cve_installable "${json%.json}")"
        # A server gets the fixes of its cli image through the parent digest
        case "$app" in
            with-*)
                fixes="$(LC_ALL=C comm -23 <(printf '%s\n' "$fixes") \
                    <(cve_installable "$dir/cli_${os}_$version"))"
                ;;
        esac
        [ -n "$fixes" ] || continue

        key="$(printf '%s\n' "$fixes" | shasum | cut -c1-8)"
        for target in $(cve_expand "$dir" "$app" "$os" "$version"); do
            case "$recent" in
                *" $key "*) echo "Still present after a security build: $target=$key" >&2 ;;
                *) echo "$target=$key" ;;
            esac
        done
    done | LC_ALL=C sort -u
}

# Both run in xargs, so they are exported
cve_scan_one() {
    local app="$1" os="$2" version="$3" file="$CVE_DIR/$1_$2_$3"

    docker run --rm -v "$CVE_DIR/cache/db:/root/.cache/trivy/db:ro" "$TRIVY_IMAGE" image \
        --skip-db-update --platform "$CVE_PLATFORM" --quiet --scanners vuln --pkg-types os \
        --severity "${CVE_REBUILD_SEVERITY:-HIGH,CRITICAL}" --ignore-unfixed \
        --timeout 5m --format json "$(cve_image "$app" "$os" "$version")" \
        >"$file.json" 2>"$file.err" || : >"$file.json"
}

# Package names that the package manager of the published image can upgrade now
cve_check_one() {
    local app="$1" os="$2" version="$3" file="$CVE_DIR/$1_$2_$3" script list

    if [ "$os" = "alpine" ]; then
        script="apk update -q >&2 && apk version -l '<'"
    else
        script="apt-get update -qq >&2 && apt list --upgradable"
    fi
    list="$(docker run --rm --platform "$CVE_PLATFORM" --user 0 --entrypoint sh \
        "$(cve_image "$app" "$os" "$version")" -c "$script" 2>"$file.err")" || return 0

    if [ "$os" = "alpine" ]; then
        sed -nE 's/^([^ ]+)-[0-9][^ -]*-r[0-9]+ +<.*/\1/p' <<<"$list"
    else
        sed -n 's|^\([^/]*\)/.*upgradable from.*|\1|p' <<<"$list"
    fi >"$file.upgradable"
}

cve_scan() {
    local os version release seen app targets json jobs=()

    export CVE_DIR="${1:-$(mktemp -d)}"
    export TRIVY_IMAGE="${TRIVY_IMAGE:-ghcr.io/aquasecurity/trivy:latest}"
    export CVE_PLATFORM=linux/amd64
    case "$(uname -m)" in aarch64 | arm64) CVE_PLATFORM=linux/arm64 ;; esac
    export -f cve_image cve_scan_one cve_check_one
    mkdir -p "$CVE_DIR/cache"

    docker run --rm -v "$CVE_DIR/cache:/root/.cache/trivy" "$TRIVY_IMAGE" \
        image --download-db-only --quiet || { echo "Cannot download the Trivy database" >&2; return 1; }

    for os in debian ubuntu alpine; do
        jobs+=("base-os $os -")
    done
    # Below 7.1 the distro is end of life and there is no arm64 image
    for version in "${ALL_PHP_VERSIONS[@]}"; do
        has_alpine_php "$version" || continue
        jobs+=("cli debian $version" "cli alpine $version")
    done
    printf '%s\n' "${jobs[@]}" | xargs -P 4 -L 1 bash -c 'cve_scan_one $0 $1 $2'

    # The servers, on the newest PHP of each distro release
    jobs=()
    for os in debian alpine; do
        seen=""
        for version in "${MAINTAINED_PHP_VERSIONS[@]}"; do
            release="$(cve_release "$CVE_DIR/cli_${os}_$version.json")"
            [ -n "$release" ] || continue
            case "$seen" in *"|$release|"*) continue ;; esac
            seen="$seen|$release|"
            for app in with-apache with-nginx with-f8p with-roadrunner; do
                jobs+=("$app $os $version")
            done
        done
    done
    [ "${#jobs[@]}" -eq 0 ] ||
        printf '%s\n' "${jobs[@]}" | xargs -P 4 -L 1 bash -c 'cve_scan_one $0 $1 $2'

    jobs=()
    for json in "$CVE_DIR"/*.json; do
        [ -n "$(cve_fixed "$json" 2>/dev/null)" ] || continue
        jobs+=("$(basename "$json" .json | tr _ ' ')")
    done
    [ "${#jobs[@]}" -eq 0 ] ||
        printf '%s\n' "${jobs[@]}" | xargs -P 4 -L 1 bash -c 'cve_check_one $0 $1 $2'

    targets="$(cve_targets "$CVE_DIR" 2>"$CVE_DIR/notes")" || { cat "$CVE_DIR/notes" >&2; return 1; }
    targets="$(echo $targets)"

    {
        echo "## OS CVE scan"
        echo "Scanned $(find "$CVE_DIR" -name '*.json' | wc -l | tr -d ' ') images, ${#jobs[@]} with a fixed CVE."
        echo "Targets: ${targets:-none}"
        sed 's/^/- /' "$CVE_DIR/notes"
    } | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}" >&2

    echo "$targets"
    [ -z "$GITHUB_OUTPUT" ] || echo "security=$targets" >>"$GITHUB_OUTPUT"

    for json in "$CVE_DIR"/*.json; do
        ! cve_report_ok "$json" || return 0
    done
    echo "Every image scan failed" >&2
    return 1
}

################################################################################
################################################################################

# Runs started by a release are kept, 0 days deletes all finished runs
cleanup_runs() {
    local days="${1:-$KEEP_DAYS_DEFAULT}" id

    case "$days" in
        ''|*[!0-9]*) echo "keep_days must be a whole number, got: $days" >&2; return 1 ;;
    esac

    echo "Delete finished runs older than $days days"
    gh run list --limit 1000 --json databaseId,event,status,createdAt \
        --jq ".[] | select(.status == \"completed\" and .event != \"release\" and (.createdAt | fromdateiso8601) < (now - $days * 86400)) | .databaseId" |
        while read -r id; do
            gh run delete "$id"
        done
}

################################################################################
################################################################################
if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    set -e
    case "$1" in
        start)   shift; start_build "$@" ;;
        cve)     shift; cve_scan "$@" ;;
        cleanup) shift; cleanup_runs "$@" ;;
        *)       check_updates "$@" ;;
    esac
fi
