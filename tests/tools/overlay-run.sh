#!/usr/bin/env bash
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
set -euo pipefail

usage() {
    cat <<'EOF'
Usage: [BASE=<git ref>] [READY_TIMEOUT=<seconds>] tests/tools/overlay-run.sh <image> [docker create options]

Runs an existing image with the files changed since BASE copied in, so a
change in src/ can be tried without a rebuild. BASE defaults to the revision
label of the image. Example:
  tests/tools/overlay-run.sh shinsenter/php:dev-8.6-fpm-nginx --name try -p 8080:80
  docker logs -f try

Once the container is ready (60 seconds at most), it runs "hook tests" in it:
the scripts in /etc/hooks/tests and in hooks/tests of the app folder, which you
mount with -v. The exit code is 1 or the script's own when one fails, and 0 when
there are none. The
container keeps running. Example:
  tests/tools/overlay-run.sh shinsenter/php:dev-8.6-fpm-nginx --name try \
      -v "$PWD/_OUTPUTS/hooks/tests:/var/www/html/hooks/tests"

A file is copied only when a dockerfile ADDs or COPYs it and the image holds
the BASE version of it unchanged at that path. A file of another image
(apache on an nginx image) is skipped. Anything else needs a build, and the
script stops: a dockerfile, a build script (nginx-build, distro-patch, a
backport), build/, .dockerfile-x/, a deleted file, or a file that a build
step edits or moves. Markdown and other folders are ignored.

This does not replace tests/build-test.sh. It cannot prove RUN steps, s6
services written by a dockerfile, ENV, EXPOSE, the squash and its cleanup
hooks, packages or servers built from source, or a new PHP or OS version.
EOF
}

[ $# -gt 0 ] && [ "${1#-}" = "$1" ] || { usage >&2; exit 2; }
image="$1"; shift
cd "$(git rev-parse --show-toplevel)"

docker image inspect "$image" >/dev/null 2>&1 || docker pull -q "$image" >/dev/null
base="${BASE:-$(docker image inspect -f '{{index .Config.Labels "org.opencontainers.image.revision"}}' "$image")}"
if ! git rev-parse -q --verify "${base:-none}^{commit}" >/dev/null; then
    echo "ERROR: unknown base '$base', run git fetch or set BASE=<git ref>." >&2
    exit 1
fi

# Local ADD and COPY lines as "source|dest|mode", with ARG defaults
# in the dest; the build context is src/php or the folder of the dockerfile
adds() {
    local f ctx
    for f in $(git ls-files 'src/*.dockerfile'); do
        ctx="${f%/*}"
        case "$f" in src/php/*) ctx=src/php ;; esac
        awk -v ctx="$ctx" '
            /^ARG [A-Za-z_]+=/ { n = substr($2, 1, index($2, "=") - 1)
                v[n] = substr($2, index($2, "=") + 1); gsub(/"/, "", v[n]) }
            /^(ADD|COPY)[ \t]/ && !/--from/ {
                m = ""; if (match($0, /--chmod=[0-7]+/)) m = substr($0, RSTART + 8, RLENGTH - 8)
                s = $(NF - 1); d = $NF; gsub(/"/, "", d); sub(/^\.\//, "", s)
                for (k in v) { gsub("\\$\\{" k "\\}", v[k], d); gsub("\\$" k, v[k], d) }
                print ctx "/" s "|" d "|" m
            }' "$f"
    done
}

# dest <file>: where the ADD or COPY puts it, as "dest|mode|source"
dest() {
    local s d m
    while IFS='|' read -r s d m; do
        case "$1" in
            "$s") [ "${d%/}" = "$d" ] || d="$d${1##*/}" ;;
            "${s%/}"/*) [ "${s%/}" != "$s" ] || continue; d="${d%/}/${1#"$s"}" ;;
            *) continue ;;
        esac
        printf '%s|%s|%s\n' "$d" "$m" "$s"
        return
    done <<<"$ADDS"
}

ADDS="$(adds)"
changed="$(git diff --name-status --no-renames "$base" -- src build .dockerfile-x
    git ls-files -o --exclude-standard -- src build .dockerfile-x | sed 's/^/A\t/')"

# The image paths to look up: every changed file, and the BASE files of
# each source it comes from, to tell whether this image has that source
list=""; groups=""; errors=""
while IFS=$'\t' read -r status file; do
    [ -n "$file" ] || continue
    IFS='|' read -r d m s <<<"$(dest "$file")" || true
    if [ -z "${d:-}" ]; then
        case "$file" in
            *.md) echo "ignored: $file" ;;
            *) errors+="needs a build: $file (no ADD or COPY puts it in an image)"$'\n' ;;
        esac
        continue
    fi
    case "$d" in *'$'*) errors+="needs a build: $file (dest $d)"$'\n'; continue ;; esac
    list+="$status|$file|$d|$m|$s"$'\n'
    groups+="$s|$d"$'\n'
    case "$groups" in *"$s|"*"$s|"*) continue ;; esac
    groups+="$(git ls-tree -r --name-only "$base" -- "$s" |
        sed "s#^$s#$s|${d%"${file#"$s"}"}#")"$'\n'
done <<<"$changed"

sums=""
if [ -n "$list" ]; then
    sums="$(cut -d'|' -f2 <<<"$groups" | sort -u | tr '\n' '\0' | docker run --rm -i --user 0 \
        --entrypoint sh "$image" -c 'xargs -0 sha256sum 2>/dev/null; true')"
fi
has() { awk -v p="$1" '$2 == p { print $1 }' <<<"$sums"; }
present="$(awk -F'|' 'NR == FNR { seen[substr($0, 67)] = 1; next } seen[$2] { print $1 }' \
    <(printf '%s\n' "$sums") <(printf '%s' "$groups") | sort -u)"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
while IFS='|' read -r status file d m s; do
    [ -n "$file" ] || continue
    now="$(has "$d")"
    if ! grep -qxF "$s" <<<"$present"; then
        echo "skipped: $file (not in this image)"
        continue
    fi
    was=""
    [ "$status" = A ] || was="$(git show "$base:$file" | shasum -a 256 | cut -d' ' -f1)"
    if [ "$status" = D ]; then
        errors+="needs a build: $file (deleted)"$'\n'
    elif [ "$now" != "$was" ]; then
        errors+="needs a build: $file (the image has another $d than $base: the image is older, or a build step or a later layer changes it)"$'\n'
    else
        mkdir -p "$tmp${d%/*}"
        cp -p "$file" "$tmp$d"
        [ -z "$m" ] || chmod "$m" "$tmp$d"
        echo "copied: $file -> $d"
    fi
done <<<"$list"

if [ -n "$errors" ]; then
    printf 'ERROR: %s' "$errors" >&2
    echo "Build the image with tests/build-test.sh to test these." >&2
    exit 1
fi

owner=(--owner=0 --group=0)
tar --version | grep -q bsdtar && owner=(--uid 0 --gid 0 --no-xattrs --no-mac-metadata)
cid="$(docker create "$@" "$image")"
# Files only, so that the folders in the image keep their owner and mode
(cd "$tmp" && find . -type f | COPYFILE_DISABLE=1 tar "${owner[@]}" -cf - -T -) |
    docker cp -q - "$cid:/" || { docker rm -f "$cid" >/dev/null; exit 1; }
docker start "$cid" >/dev/null
name="$(docker inspect -f '{{.Name}}' "$cid")"
echo "Started ${name#/} from $image with the changes since ${base:0:12}."

# Ready: the boot is past config-test (the onready hook ran) and healthcheck
# passes. An image without a web server has nothing to check
ready='[ -f /tmp/hooks/onready ] &&
    { healthcheck || with-env sh -c '\''[ -z "$HEALTH_CHECK_URL" ] && ! has-cmd php-fpm'\''; }'
SECONDS=0
until docker exec "$cid" sh -c "$ready" >/dev/null 2>&1; do
    if [ "$(docker inspect -f '{{.State.Running}}' "$cid")" != true ] ||
        [ "$SECONDS" -ge "${READY_TIMEOUT:-60}" ]; then
        docker logs "$cid" >&2
        echo "ERROR: ${name#/} stopped or is not ready, see its log above." >&2
        exit 1
    fi
    sleep 1
done

# The scripts that hook would run: executable files and *.sh
if ! docker exec "$cid" sh -c 'for d in /etc/hooks/tests "$APP_PATH/hooks/tests"; do
    for f in "$d" "$d"/* "$d"/.[!.]*; do
        [ -f "$f" ] && { [ -x "$f" ] || [ "${f%.sh}" != "$f" ]; } && exit 0
    done
done; exit 1'; then
    echo "No test scripts in /etc/hooks/tests or hooks/tests of the app folder."
    exit 0
fi
# hook returns the status of the app folder only, so a failure in
# /etc/hooks/tests shows only in the output
status=0
docker exec "$cid" hook tests 2>&1 | tee "$tmp/tests.log" || status=$?
[ "$status" -ne 0 ] || status="$(sed -n 's/^autorun: .*hooks\/tests.* exited with return code //p' "$tmp/tests.log" | tail -n 1)"
exit "${status:-0}"
