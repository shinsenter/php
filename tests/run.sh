#!/usr/bin/env bash
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
# Offline tests, no Docker: tests/run.sh [test name...]

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NAME="$(basename "$0")"
PASSED=0
FAILED=0

fail() {
    FAILED=$((FAILED + 1))
    echo "FAIL: $*" >&2
}

# Indented, so that the output of a failed check stands apart
quote() { printf '%s\n' "$1" | head -n "${2:-5}" | sed 's/^/    | /' >&2; }

skip() { echo "skip: $*"; }

# check "<description>" <command...>
check() {
    local description="$1" output
    shift
    if output="$("$@" 2>&1)"; then
        PASSED=$((PASSED + 1))
    else
        fail "$description"
        [ -z "$output" ] || quote "$output"
    fi
}

# check_not "<description>" <command...>
check_not() {
    local description="$1" output
    shift
    if output="$("$@" 2>&1)"; then
        fail "$description"
        [ -z "$output" ] || quote "$output"
    else
        PASSED=$((PASSED + 1))
    fi
}

# check_eq "<description>" <expected> <actual>
check_eq() {
    if [ "$2" = "$3" ]; then
        PASSED=$((PASSED + 1))
    elif [ -z "$2" ]; then
        fail "$1"
        quote "$3" 20
    elif [[ "$2$3" == *$'\n'* ]]; then
        fail "$1"
        echo "    expected:" >&2; quote "$2" 20
        echo "    got:" >&2; quote "$3" 20
    else
        fail "$1 (expected '$2', got '$3')"
    fi
}

# check_re "<description>" <text> <regex>
check_re() {
    if [[ "$2" =~ $3 ]]; then
        PASSED=$((PASSED + 1))
    else
        fail "$1 ('$2')"
    fi
}

# has "<description>" <file> <text>
has() { check "$1" grep -qF -- "$3" "$2"; }

# lacks "<description>" <file> <text>
lacks() { check_not "$1" grep -qF -- "$3" "$2"; }

join_lines() { tr '\n' ' ' | sed 's/ $//'; }

finish() {
    echo "$NAME: $PASSED passed, $FAILED failed"
    [ "$FAILED" -eq 0 ]
}

# The README of a Docker Hub page in build/related.txt, empty when none
readme_of() {
    local file
    case "$1" in
        php)           file=README.md ;;
        phpfpm-nginx)  file=src/php/with-nginx/README.md ;;
        phpfpm-apache) file=src/php/with-apache/README.md ;;
        frankenphp)    file=src/php/with-f8p/README.md ;;
        roadrunner)    file=src/php/with-roadrunner/README.md ;;
        base-os|base-s6) file="src/php/$1/README.md" ;;
        *) file="src/webapps/$1/README.md"
           [ -f "$BASE_DIR/$file" ] || file="src/utilities/$1/README.md" ;;
    esac
    [ -f "$BASE_DIR/$file" ] && echo "$file"
}

# The "Related images" block that build/related.txt gives a page
related_block() {
    local name
    echo "## Related images"
    echo
    for name in $(sed -n "s/^$1://p" "$BASE_DIR/build/related.txt"); do
        echo "- [shinsenter/$name](https://hub.docker.com/r/shinsenter/$name)"
    done
}

# The block in a README, up to the next heading. $( ) drops the blank lines
readme_block() {
    awk '/^## / { on = ($0 == "## Related images") } on' "$1"
}

test_lint() {
    cd "$BASE_DIR" || exit 1

    while IFS= read -r -d '' file; do
        [ -f "$file" ] || continue
        case "$file" in
            build/docker-squash/*) continue ;;  # third-party
        esac

        first="$(head -n 1 "$file" 2>/dev/null | LC_ALL=C tr -d '\0')"
        case "$first" in
            '#!'*bash*) check "bash -n $file" bash -n "$file" ;;
            '#!'*sh*)   check "sh -n $file" sh -n "$file" ;;
        esac
    done < <(git ls-files -z)

    # PHP 5.6 parses these heredocs too. A heuristic, the build runs php -l
    local newer='\?\?|\?->|<=>|(^|[^_[:alnum:]>$])(fn|match)[[:space:]]*\(|\)[[:space:]]*:[[:space:]]*\??[a-z]+[[:space:]]*\{'
    check_eq "PHP heredocs keep to PHP 5.6 syntax" "" \
        "$(grep -nE "$newer" src/php/common/php/shell-php/* || true)"

    # Scripts are bash. These run with sh: before bash is installed on Alpine
    # (distro-patch, pkg-add and what it calls), or in the dockerfile-x build stage
    local sh_allowed=" .dockerfile-x/patches/bump-go-deps.sh .dockerfile-x/patches/bump-yarn-deps.sh
        src/php/common/os/patches/distro-patch
        src/php/common/os/rootfs/usr/local/utils/pkg-add src/php/common/os/rootfs/usr/local/utils/has-cmd
        src/php/common/os/rootfs/usr/local/utils/debug-echo src/php/common/os/rootfs/usr/local/utils/is-debug
        src/php/common/os/rootfs/usr/local/utils/is-true "
    local sh_files="" file
    while IFS= read -r file; do
        [ -f "$file" ] && head -n 1 "$file" 2>/dev/null | grep -qE '^#!.*[/ ]sh( |$)' || continue
        [[ "$sh_allowed" == *[[:space:]]"$file"[[:space:]]* ]] || sh_files="$sh_files $file"
    done < <(git ls-files | grep -v '^\.dockerfile-x/upstream')
    check_eq "sh scripts outside the allowed list" "" "${sh_files# }"

    check_eq "files with a tab character" "" \
        "$(grep -l "$(printf '\t')" tests/*.sh tests/tools/*.sh build/*.sh)"

    # Deploy labels are a contract: every key is in the docs table
    local key missing=""
    for key in $(git ls-files '*.dockerfile' | xargs grep -ho 'org\.shinsenter\.deploy\.[a-z-]*' | sort -u); do
        grep -qF "| \`$key\`" docs/settings.md || missing="$missing $key"
    done
    check_eq "deploy labels missing from docs/settings.md" "" "${missing# }"

    # A port that listens on localhost only would be published with -P for nothing
    check_eq "EXPOSE of a port other than 22, 80 and 443" "" \
        "$(git ls-files -z src/php | xargs -0 grep -nE '^EXPOSE' | grep -vE 'EXPOSE (22|80|443|443/udp)$' || true)"

    # Docker Hub cuts a longer description
    check_eq "READMEs over the Docker Hub limit of 25000 bytes" "" \
        "$(find README.md src -name README.md -size +25000c)"

    local page name names readme unknown="" unlisted=""
    while IFS=: read -r page names; do
        readme="$(readme_of "$page")"
        for name in $page $names; do
            [ -n "$(readme_of "$name")" ] || unknown="$unknown $name"
        done
        [ -n "$readme" ] || continue
        check_eq "Related images in $readme differ from build/related.txt" \
            "$(related_block "$page")" "$(readme_block "$readme")"
    done < <(grep -E '^[a-z0-9-]+:' build/related.txt)
    check_eq "names in build/related.txt with no image folder" "" "${unknown# }"
    for readme in README.md src/php/with-*/README.md src/php/base-*/README.md src/webapps/*/README.md src/utilities/*/README.md; do
        grep -q '^## Related images$' "$readme" || unlisted="$unlisted $readme"
    done
    check_eq "image READMEs without related images" "" "${unlisted# }"

    # PHP that reads its script from stdin has no STDIN, STDOUT or STDERR
    # before PHP 8.3. php -r and script files have them
    check_eq "STDIN, STDOUT or STDERR in PHP read from stdin" "" \
        "$(git ls-files -z src | xargs -0 grep -lE '(^|[^-[:alnum:]_])php[^|;&]*<<' | xargs awk -v q="'" '
            FNR == 1 { end = "" }
            end != "" && $0 == end { end = ""; next }
            end != "" && /(^|[^[:alnum:]_])STD(IN|OUT|ERR)([^[:alnum:]_]|$)/ { print FILENAME ":" FNR }
            end == "" && /(^|[^-[:alnum:]_])php[^|;&]*<</ {
                end = $0; sub(/.*<<-?[ \t]*/, "", end); gsub("[" q "\"]", "", end); sub(/[^[:alnum:]_].*/, "", end)
            }')"

    # A health path in the labels is one the image answers: its server
    # has the path, and without PHP-FPM /readyz has nothing to ask
    local path server wrong=""
    for file in src/php/with-*/with-*.dockerfile; do
        server="${file%/*}"
        for path in $(sed -n 's/.*org\.shinsenter\.deploy\.health-path="\([^"]*\)".*/\1/p' "$file"); do
            grep -rqF "$path" "$server/rootfs" || wrong="$wrong $file:$path"
        done
    done
    for file in $(git ls-files 'src/*.dockerfile' | xargs grep -l 's6-service php-fpm disable'); do
        path="$(sed -n 's/.*org\.shinsenter\.deploy\.health-path="\([^"]*\)".*/\1/p' "$file")"
        [ -n "$path" ] && [ "$path" != /readyz ] || wrong="$wrong $file:${path:-/readyz of the parent}"
    done
    check_eq "health paths an image cannot answer" "" "${wrong# }"

    # A job for another platform runs, pulls or inspects that platform,
    # without --platform Docker takes the one of the runner
    check_eq "docker commands without --platform in a job for another platform" "" \
        "$(grep -lE 'matrix\.platform|inputs\.platform|setup-qemu-action' .github/workflows/*.yml .github/actions/*/action.yml |
            xargs grep -nE 'docker +(run|create|pull|inspect|image +inspect)( |$)' | grep -v -- '--platform')"

    # GitHub wraps a longer one on a phone, and the Run button leaves the screen
    check_eq "workflow_dispatch input descriptions over 30 characters" "" \
        "$(awk '
            FNR == 1 { on = 0 }
            /^  workflow_dispatch:/ { on = 1; next }
            on && /^  [^ ]/ { on = 0 }
            on && /^ +description:/ {
                text = $0; sub(/^ +description: */, "", text); gsub(/^["\047]|["\047]$/, "", text)
                if (length(text) > 30) print FILENAME ":" FNR ": " text
            }' .github/workflows/*.yml)"

    finish
}

test_backports() {
    source "$BASE_DIR/build/versions.sh"

    ROOT="$BASE_DIR/src/php-backports"
    NAME_RE='^[0-9]{4}(0[1-9]|1[0-2])(0[1-9]|[12][0-9]|3[01])-(10|90)-[A-Za-z0-9._-]+\.patch$'

    for dir in "$ROOT"/php*/; do
        [ -d "$dir" ] || continue
        folder="$(basename "$dir")"
        version="${folder#php}"

        check_re "$folder: folder name is php<major.minor>" "$version" '^[0-9]+\.[0-9]+$'
        for maintained in "${MAINTAINED_PHP_VERSIONS[@]}"; do
            check_not "$folder: $version is still maintained" \
                [ "${maintained%-rc}" = "$version" ]
        done
        check "$folder: has at least one patch" \
            bash -c 'ls "$1"/*.patch' _ "$dir"

        for file in "$dir"*; do
            name="$(basename "$file")"
            rel="$folder/$name"

            check_re "$rel: name is <YYYYMMDD>-<10|90>-<name>[.alpine|.debian].patch" \
                "$name" "$NAME_RE"
            check "$rel: is mentioned in README.md" grep -qF "$name" "$ROOT/README.md"
            check "$rel: has a diff" grep -q '^diff ' "$file"
            check_not "$rel: touches NEWS" grep -q '^diff .* [ab]/NEWS' "$file"
            check_not "$rel: touches a .phpt test" grep -q '^diff .*\.phpt' "$file"

            case "$name" in
                ????????-90-*)
                    check "$rel: starts with Backport-Fix:" \
                        bash -c 'head -n 1 "$1" | grep -q "^Backport-Fix: ."' _ "$file"
                    while IFS= read -r line; do
                        text="${line#Backport-Fix: }"
                        check "$rel: Backport-Fix text is under 80 characters" \
                            [ "${#text}" -lt 80 ]
                    done < <(sed -n '/^diff /q;/^Backport-Fix: /p' "$file")
                    ;;
            esac
        done
    done

    finish
}

test_config() {
    # The lookups get fixed answers, and the local- images are not published
    local net
    net="$(mktemp -d)"
    cat >"$net/curl" <<'EOF'
#!/bin/sh
out=/dev/stdout
for arg; do [ "$prev" = -o ] && out="$arg"; prev="$arg"; done
case "$arg" in
    *api.github.com/*/tags*) echo '[{"name":"v1.2.3"}]' >"$out" ;;
    *api.github.com/*/releases/latest) echo '{"tag_name":"v1.2.3"}' >"$out" ;;
    */tags/local-*) echo '{"message":"httperror 404: not found"}' >"$out"; printf 404; exit 0 ;;
    *registry.hub.docker.com/*/tags/*) echo '{"digest":"sha256:0123"}' >"$out" ;;
    *) echo 'httperror 404: not found' >"$out"; printf 404; exit 0 ;;
esac
printf 200
EOF
    printf '#!/bin/sh\nexit 1\n' >"$net/docker"
    chmod +x "$net"/*
    config_value() {
        PATH="${STUBS:+$STUBS:}$net:$PATH" BUILD_TAG_PREFIX=local- "$BASE_DIR/build/config.sh" "$@" 2>/dev/null
    }

    for version in 5.6 7.0; do
        output="$(config_value alpine cli "$version")"
        check_eq "alpine cli $version: SKIP_BUILD" "SKIP_BUILD='1'" \
            "$(grep '^SKIP_BUILD=' <<<"$output")"
        check_eq "alpine cli $version: BUILD_DOCKERFILE" "BUILD_DOCKERFILE=''" \
            "$(grep '^BUILD_DOCKERFILE=' <<<"$output")"
        check_eq "alpine cli $version: BUILD_TAG" \
            "BUILD_TAG='shinsenter/php:local-$version-cli-alpine'" \
            "$(grep '^BUILD_TAG=' <<<"$output")"
    done

    for case in app-invoiceshelf:8.3:1 app-invoiceshelf:8.4:0 app-sulu:8.1:1 app-sulu:8.2:0; do
        IFS=: read -r app version want <<<"$case"
        check_eq "$app $version: SKIP_BUILD" "SKIP_BUILD='$want'" \
            "$(config_value '' "$app" "$version" | grep '^SKIP_BUILD=')"
    done

    local stub fingerprint
    stub="$(mktemp -d)"
    plan_of() { STUBS="$stub" config_value '' base-os '' | grep -v '^BUILD_DATE='; }
    fingerprint="$(SECURITY_TARGETS= config_value '' base-os '' | sed -n "s/^BUILD_FINGERPRINT='\(.*\)'$/\1/p")"
    printf '#!/bin/sh\necho %s\n' "'{\"annotations\":{\"org.shinsenter.build.fingerprint\":\"$fingerprint\"}}'" >"$stub/docker"
    chmod +x "$stub/docker"
    output="$(unset SECURITY_TARGETS; plan_of)"
    check "security: an up to date image is skipped" grep -qx "SKIP_BUILD='1'" <<<"$output"
    check_eq "security: an empty list keeps the plan" "$output" "$(SECURITY_TARGETS= plan_of)"
    check_eq "security: another target keeps the plan" "$output" "$(SECURITY_TARGETS='cli:debian:8.4=ab' plan_of)"
    check "security: a listed target is rebuilt" \
        grep -qx "SKIP_BUILD='0'" <<<"$(SECURITY_TARGETS='base-os:debian:-=ab' plan_of)"
    rm -rf "$stub"

    # No prefix: only released images get archive tags
    fp() { PATH="$net:$PATH" BUILD_TAG_PREFIX= "$BASE_DIR/build/config.sh" '' cli 8.5 2>/dev/null | grep '^BUILD_FINGERPRINT='; }
    check_eq "the dated archive tags stay out of the fingerprint" \
        "$(ARCHIVES_REPO= fp)" "$(ARCHIVES_REPO=example/archives fp)"

    local snippet
    snippet="$(sed -n '/# Detect the target architecture/,/^    untar() {/p' \
        "$BASE_DIR/src/php/common/os/os-s6-overlay.dockerfile" | sed '$d')"
    s6_arch() { (TARGETARCH="$1" TARGETVARIANT="$2" machine="$3"; uname() { echo "$machine"; }; eval "$snippet"; echo "$S6_ARCH"); }
    check_eq "s6 arch arm/v7 on an arm64 builder" arm "$(s6_arch arm v7 aarch64)"
    check_eq "s6 arch arm/v6" armhf "$(s6_arch arm v6 aarch64)"
    check_eq "s6 arch arm64" aarch64 "$(s6_arch arm64 '' x86_64)"
    check_eq "s6 arch without platform args" arm "$(s6_arch '' '' armv7l)"

    # s6 waits the whole kill grace on every stop, after the servers have stopped:
    # it must stay well below the 10 s after which Docker kills the container
    local kill_grace
    kill_grace="$(sed -n 's/.*env-default S6_KILL_GRACETIME \([0-9]*\).*/\1/p' "$BASE_DIR/src/php/common/os/os-s6-overlay.dockerfile")"
    check "s6 kill grace leaves docker stop its 10 s" test "${kill_grace:-99999}" -le 5000

    check_eq "an app keeps the layers of its parent" "BUILD_PARENT='shinsenter/phpfpm-apache:local-php8.5'" \
        "$(config_value '' app-wordpress 8.5 | grep '^BUILD_PARENT=')"
    check_eq "a mirrored app keeps the mirrored parent" "BUILD_PARENT='example/phpfpm-nginx:local-php8.5-alpine'" \
        "$(MIRROR_REPO=example config_value alpine app-laravel 8.5 | grep '^BUILD_PARENT=')"
    local server
    for server in "'' with-nginx 8.5 fpm" "'' with-apache 8.5 fpm" "'' with-roadrunner 8.5 cli" \
        "'' with-f8p 8.5 zts" "'' with-f8p 8.6 cli" "alpine with-nginx 8.5 fpm-alpine"; do
        eval "set -- $server"
        check_eq "$2 $3 ${1:-debian} keeps the layers of its base" "BUILD_PARENT='shinsenter/php:local-$3-$4'" \
            "$(config_value "$1" "$2" "$3" | grep '^BUILD_PARENT=')"
    done
    check_eq "a mirrored server keeps the mirrored base" "BUILD_PARENT='example/php:local-8.5-fpm'" \
        "$(MIRROR_REPO=example config_value '' with-nginx 8.5 | grep '^BUILD_PARENT=')"
    check_eq "an image without a parent is squashed into one layer" "BUILD_PARENT=''" \
        "$(config_value '' base-os '' | grep '^BUILD_PARENT=')"
    check "the squash mode is in the server fingerprint" grep -qF '(layers:parent)' \
        <<<"$(config_value '' with-nginx 8.5 | grep '^BUILD_CACHE_KEY=')"
    check "the squash mode is in the app fingerprint" grep -qF '(layers:parent)' \
        <<<"$(config_value '' app-wordpress 8.5 | grep '^BUILD_CACHE_KEY=')"

    rm -rf "$net"
    finish
}

# musl crypt() returns '*' for long passwords,
# which would match the shadow field
test_ssh() {
    cd "$BASE_DIR" || exit 1
    local hook="$BASE_DIR/src/php/common/os/rootfs/etc/hooks/post-boot/00-ssh-server"
    local utils="$BASE_DIR/src/php/common/os/rootfs/usr/local/utils"
    local tmp stub
    tmp="$(mktemp -d)"
    stub="$tmp/bin"
    mkdir -p "$stub"
    trap 'rm -rf "$tmp"' RETURN

    cp "$utils/is-true" "$stub/is-true"
    for cmd in has-cmd has-s6 s6-service debug-echo pkg-add groupadd useradd ssh-keygen chown; do
        printf '#!/bin/sh\nexit 0\n' > "$stub/$cmd"
    done
    printf '#!/bin/sh\nexit 1\n' > "$stub/is-debug"
    # The hook runs as root, the application user is 1000
    printf '#!/bin/sh\n[ "$*" = -u ] && echo 0 || echo 1000\n' > "$stub/id"
    printf '#!/bin/sh\nexit 0\n' > "$stub/with-env"
    printf '#!/bin/sh\nfor a; do :; done; echo "$a"\n' > "$stub/realpath"
    printf '#!/bin/sh\nif [ "$1" = shadow ]; then echo "$2:$(cat "$SHADOW"):::"; else echo "$2:x:1000:1000::$HOME_STUB:/bin/bash"; fi\n' > "$stub/getent"
    printf '#!/bin/sh\n[ "$1" = "-p" ] && printf %%s "$2" > "$SHADOW"\nexit 0\n' > "$stub/usermod"
    printf '#!/bin/sh\nread -r line; printf %%s "\\$6\\$hash" > "$SHADOW"\n' > "$stub/chpasswd"
    chmod +x "$stub"/*

    run_hook() {
        local shadow="$1"
        shift
        printf %s "$shadow" > "$tmp/shadow"
        mkdir -p "$tmp/home" "$tmp/run"
        sed "s#/run#$tmp/run#g; s#/var$tmp/run#$tmp/run#g" "$hook" > "$tmp/hook.sh"
        env -i PATH="$stub:/usr/bin:/bin" SHADOW="$tmp/shadow" HOME_STUB="$tmp/home" APP_USER=www-data \
            ENABLE_SSHD=1 "$@" bash "$tmp/hook.sh" >/dev/null 2>&1
        cat "$tmp/run/sshd_env.conf" 2>/dev/null
    }

    ssh_case() {
        local description="$1" want="$2" shadow="$3"
        shift 3
        check "ssh: $description" grep -qx "PasswordAuthentication $want" <<< "$(run_hook "$shadow" "$@")"
    }
    ssh_case "password auth without a password is off" no '!' SSHD_PASSWORD_AUTH=1
    ssh_case "'*' account with password auth requested is off" no '*' SSHD_PASSWORD_AUTH=1
    ssh_case "empty SSHD_PASSWORD is off" no '!' SSHD_PASSWORD_AUTH=1 SSHD_PASSWORD=
    ssh_case "password auth stays on with a password" yes '!' SSHD_PASSWORD_AUTH=1 SSHD_PASSWORD=secret hash=abc
    ssh_case "default is off" no '!'
    ssh_case "account with an existing hash keeps password auth" yes '$6$salt$realhash' SSHD_PASSWORD_AUTH=1

    finish
}

test_download() {
    local stub script=src/php/common/os/rootfs/usr/local/utils/download
    stub="$(mktemp -d)"
    printf '#!/bin/sh\nexit 0\n' >"$stub/has-cmd"
    cat >"$stub/curl" <<'EOF'
#!/bin/sh
for url; do :; done
case "$url" in
    */o/r/releases/latest) printf '%s' https://github.com/o/r/releases/tag/1.2 ;;
    */o/r/releases/expanded_assets/1.2) echo '<a href="/o/r/releases/download/1.2/app.zip.asc"><a href="/o/r/releases/download/1.2/app.zip">' ;;
    */releases/latest) printf '%s' "${url%/latest}" ;;
    *) echo "curl $url" ;;
esac
EOF
    chmod +x "$stub"/*
    dl() { PATH="$stub:$PATH" bash "$script" "$@"; }
    check "download: a URL goes to curl" test "$(dl http://x/y)" = 'curl http://x/y'
    check "download --tag: latest release" test "$(dl --tag o/r)" = 1.2
    check "download --asset: first matching file" test "$(dl --asset o/r 'app\.zip$')" = https://github.com/o/r/releases/download/1.2/app.zip
    check "download --tag: fails without a release" bash -c "! PATH='$stub':\$PATH bash '$script' --tag o/none"
    check "download --asset: fails without a match" bash -c "! PATH='$stub':\$PATH bash '$script' --asset o/r nothing"
    rm -rf "$stub"
    finish download
}

# Each value goes through ini_val and back through the ini parser
ini_quoting() {
    local code
    code="$(sed -n '/private function ini_val/,/^    }/{s/private //;p;}' "$BASE_DIR/src/php/common/php/shell-php/php-envvars")"
    check_eq "ini values survive the parser" "" "$(INI_HOME=/h php -n -r "$code"'
        $same = array("a&b", "a^b", "x (y)", "1;/tmp", "a|b!~", "a=b", "a\$b", "$", "a\"b", "a\x27b",
            "a\x27b\"c (d)", "a\\b", "x\\", "a\x27b\\", "[a] {b} ?", "#f", "a\nb (c)", "plain", "");
        $cases = array_combine($same, $same);
        $cases["\${INI_HOME}/x (y)"] = "/h/x (y)";
        $cases["\"quoted (v;1)\""] = "quoted (v;1)";
        $cases["\x27single ;v\x27"] = "single ;v";
        foreach (array("Turn on the light", "x null", "no x", "a \${ b", "\${") as $v) {
            $cases[$v] = $v;
        }
        foreach ($cases as $in => $want) {
            $ini = parse_ini_string("k = " . ini_val($in) . "\nz = end");
            if (!$ini || $ini["k"] !== (string) $want || $ini["z"] !== "end") {
                echo json_encode($in), " ";
            }
        }' 2>&1)"
}

# A broken expression written as is would drop the whole ini
ini_expression() {
    local regex
    regex="$(sed -n "s/.*preg_match('\(.*(?<e>.*\/D\)', .*/\1/p" "$BASE_DIR/src/php/common/php/shell-php/php-envvars")"
    check_eq "only whole expressions are written as is" "" "$(RE="$regex" php -n -r '
        $re = getenv("RE");
        $good = array("E_ALL", "E_ALL & ~E_STRICT & ~E_DEPRECATED", "-1", "!E_ALL", "(E_ALL ^ E_NOTICE) | 4", "E_ERROR|~(E_ALL&8)");
        $bad = array("E_ALL & (", "E_ALL &", "()", "!!", "~", "(", ")", "E_ALL )", "E_ALL && 1", "ON OFF", "E_ALL NONE", "8", " ", "- -", "E_ALL\n");
        foreach ($good as $v) {
            if (!preg_match($re, $v) || !parse_ini_string("k = $v")) echo json_encode($v), " ";
        }
        foreach ($bad as $v) {
            if (preg_match($re, $v) !== 0) echo json_encode($v), " ";
        }' 2>&1)"
    # The config test stops on an expression PHP would read as 0
    local v check10="$BASE_DIR/src/php/common/os/rootfs/etc/hooks/config-test/10-php"
    for v in "E_ALL & ~E_STRICT & ~E_DEPRECATED & ~E_USER_DEPRECATED" E_ALL 32767 -1 "~0" "E_ALL & ~(E_NOTICE | E_WARNING)"; do
        check "config-test: PHP_ERROR_REPORTING=$v passes" env PHP_ERROR_REPORTING="$v" bash "$check10"
    done
    for v in "E_ALL & ~E_FOO" "E_ALL & ~" abc; do
        check_eq "config-test: PHP_ERROR_REPORTING=$v stops" \
            "PHP_ERROR_REPORTING=$v: use a number, or E_ names PHP knows joined with & | ^ ~ and parentheses." \
            "$(PHP_ERROR_REPORTING="$v" bash "$check10" 2>&1)"
    done
}

# The build guard must not pass on a script it could not extract
build_guard() {
    local tmp guard script
    tmp="$(mktemp -d)"
    script="$BASE_DIR/src/php/common/php/shell-php/php-envvars"
    guard="$(sed -n '/^# Fails the build when this PHP/,/^fi$/p' "$BASE_DIR/src/php/common/php/php-extensions.dockerfile")"
    printf '#!/bin/sh\nexit 0\n' >"$tmp/has-cmd"
    chmod +x "$tmp/has-cmd"
    run_guard() { PATH="$tmp:$PATH" sh -ec "${guard//\/usr\/local\/utils\/php-envvars/$1}" >/dev/null 2>&1; }

    check "build guard passes the script" run_guard "$script"
    sed 's/DockerPHP/Renamed/g' "$script" >"$tmp/renamed"
    check_not "build guard fails on a renamed marker" run_guard "$tmp/renamed"
    printf "exec php <<'DockerPHP'\nDockerPHP\n" >"$tmp/empty"
    check_not "build guard fails on an empty script" run_guard "$tmp/empty"

    # The services ask for the paths at each start, without PHP
    printf '#!/bin/sh\nexit 1\n' >"$tmp/php"
    chmod +x "$tmp/php"
    check_eq "php-envvars: php_conf without PHP" "/x/conf.d/zz-docker-shinsenter-php.ini" "$(PHP_INI_DIR=/x PATH="$tmp:$PATH" bash "$script" php_conf)"
    check_eq "php-envvars: fpm_conf without PHP" "/x-fpm.d/zz-docker-shinsenter-php.conf" "$(PHP_INI_DIR=/x PATH="$tmp:$PATH" bash "$script" fpm_conf)"
    check_eq "php-envvars: the /etc/php paths without PHP_INI_DIR" "/etc/php/conf.d/zz-docker-shinsenter-php.ini /etc/php/php-fpm.d/zz-docker-shinsenter-php.conf" \
        "$(PHP_INI_DIR='' PATH="$tmp:$PATH" bash "$script" php_conf; echo -n ' '; PHP_INI_DIR='' PATH="$tmp:$PATH" bash "$script" fpm_conf)"
    rm -r "$tmp"
}

fpm_pools() {
    local tmp conf pool pass
    tmp="$(mktemp -d)"
    mkdir "$tmp/php-fpm.d"
    cat >"$tmp/php-fpm" <<'STUB'
#!/bin/sh
# Like FPM, no dump when a loaded file holds a wrong value
files="${0%/*}"/php-fpm.d/*.conf
root=no; case " $* " in *" --allow-to-run-as-root "*) root=yes ;; esac
while [ $# -gt 0 ]; do [ "$1" != -y ] || files="$(sed -n 's/^include *= *//p' "$2")"; shift; done
! grep -qs '^pm = bogus' $files || exit 78
! echo $files | grep -q 'bad\.conf' || { echo '[01-Jan-2027 00:00:00] ERROR: [bad.conf:5] unable to parse'; exit 78; }
# As root, a pool without a user needs --allow-to-run-as-root, as the service has
[ $root = yes ] || ! grep -qs '^\[nouser\]' $files || { echo '[01-Jan-2027 00:00:00] ALERT: [pool nouser] no user'; exit 78; }
printf '[%s]\n' global
echo 'daemonize = no'
echo '[www]'
echo 'user = www-data'
echo 'group = www-data'
echo 'listen = 9000'
echo 'pm = dynamic'
echo 'request_terminate_timeout = 0'
echo 'pm.max_children = 5'
echo '[two]'
echo 'user = www-data'
echo 'group = www-data'
echo 'listen = 9001'
echo 'pm.max_children = 2'
echo 'request_slowlog_trace_depth = 20'
echo 'clear_env = yes'
echo 'catch_workers_output = no'
echo 'request_terminate_timeout = 30s'
echo 'php_value[error_reporting] = E_ALL & ~E_NOTICE'
echo 'env[MODE] = off'
echo 'env[SEMI] = a;b'
STUB
    printf '#!/bin/sh\necho "${FAKE_UID:-0}"\n' >"$tmp/id"
    chmod +x "$tmp/php-fpm" "$tmp/id"
    for pool in www app; do
        for pass in 1 2; do
            env PATH="$tmp:$PATH" PHP_INI_DIR="$tmp/php" PHP_POOL_NAME="$pool" PHP_PM_MAX_CHILDREN=7 \
                bash "$BASE_DIR/src/php/common/php/shell-php/php-envvars" write_static_config >/dev/null 2>&1
        done
        conf="$(cat "$tmp"/php-fpm.d/*.conf)"
        check_eq "FPM pools: PHP_* reaches only the main pool $pool" "[$pool] 7 [two] 2" \
            "$(echo "$conf" | awk '/^\[(www|app|two)\]/{s=$0} /^pm.max_children/{printf "%s%s %s", sep, s, $3; sep=" "}')"
        # FPM before 8.2 refuses a quoted boolean, and reads a bare "off" in env as empty
        check_eq "FPM pools: another pool keeps its values ($pool)" \
            "no|yes|\"off\"|\"a;b\"|'E_ALL & ~E_NOTICE'|30s" \
            "$(echo "$conf" | sed -n '/^\[two\]/,$p' | awk -F' = ' '$1 ~ /^(clear_env|catch_workers_output|request_terminate_timeout|php_value|env)/{printf "%s%s", sep, $2; sep="|"}')"
        check_not "FPM pools: no slowlog depth without a slowlog ($pool)" grep -q trace_depth "$tmp"/php-fpm.d/*.conf
        rm "$tmp"/php-fpm.d/*.conf
    done

    # A wrong value must reach FPM on every start, so that the test stops the container
    for pass in 1 2 3; do
        env PATH="$tmp:$PATH" PHP_INI_DIR="$tmp/php" PHP_PM=bogus \
            bash "$BASE_DIR/src/php/common/php/shell-php/php-envvars" write_static_config >/dev/null 2>&1
        check_eq "FPM pools: a wrong value is written again on restart ($pass)" "pm = bogus|[two]" \
            "$(grep -E '^pm =|^\[two\]' "$tmp"/php-fpm.d/*.conf | head -n2 | paste -sd'|' -)"
    done
    rm "$tmp"/php-fpm.d/*.conf

    # FPM names a file of yours it cannot read, the config test then finds no pool
    touch "$tmp/php-fpm.d/bad.conf"
    check_eq "FPM pools: the error of a file FPM cannot read is shown" \
        "[01-Jan-2027 00:00:00] ERROR: [bad.conf:5] unable to parse" \
        "$(env PATH="$tmp:$PATH" PHP_INI_DIR="$tmp/php" bash "$BASE_DIR/src/php/common/php/shell-php/php-envvars" write_static_config 2>&1 >/dev/null)"
    check_not "FPM pools: and the generated file has no pool" grep -q '^\[www\]' "$tmp/php-fpm.d/zz-docker-shinsenter-php.conf"
    rm "$tmp"/php-fpm.d/*.conf

    # FPM refuses an empty time, and Compose passes ${X} of an unset X as empty
    env PATH="$tmp:$PATH" PHP_INI_DIR="$tmp/php" PHP_REQUEST_TERMINATE_TIMEOUT= \
        bash "$BASE_DIR/src/php/common/php/shell-php/php-envvars" write_static_config >/dev/null 2>&1
    check_not "FPM pools: an empty variable writes no empty setting" \
        grep -qE '^request_terminate_timeout = ?$' "$tmp/php-fpm.d/zz-docker-shinsenter-php.conf"
    rm "$tmp"/php-fpm.d/*.conf

    # The service runs FPM as root when a pool names no user
    printf '[nouser]\nlisten = 9003\n' >"$tmp/php-fpm.d/nouser.conf"
    env PATH="$tmp:$PATH" PHP_INI_DIR="$tmp/php" bash "$BASE_DIR/src/php/common/php/shell-php/php-envvars" write_static_config >/dev/null 2>&1
    check "FPM pools: a pool file without a user keeps the main pool" grep -q '^\[www\]' "$tmp/php-fpm.d/zz-docker-shinsenter-php.conf"
    rm "$tmp"/php-fpm.d/*.conf

    # The settings of the user apply to PHP and FPM, not to the script that writes them.
    # A new value at each pass shows that both files are written again
    local ini="$tmp/php/conf.d" opts
    for opts in "PHP_DISABLE_FUNCTIONS=exec" "PHP_OPEN_BASEDIR=/nowhere PHP_AUTO_PREPEND_FILE=/nowhere.php" \
        "PHP_DISABLE_FUNCTIONS=exec,shell_exec,passthru,system,proc_open PHP_OPEN_BASEDIR=/nowhere"; do
        for pass in 1 2 3; do
            env PATH="$tmp:$PATH" PHP_INI_DIR="$tmp/php" PHP_INI_SCAN_DIR="$ini" $opts PHP_PRECISION="1$pass" PHP_PM_MAX_CHILDREN="$pass" \
                bash "$BASE_DIR/src/php/common/php/shell-php/php-envvars" write_static_config >/dev/null 2>&1
            check_eq "FPM pools: $opts does not stop the script ($pass)" "precision = 1$pass|pm.max_children = $pass|[two]" \
                "$(cat "$ini"/*.ini "$tmp"/php-fpm.d/*.conf | grep -E '^(precision|pm.max_children) =|^\[two\]' | head -n3 | paste -sd'|' -)"
        done
        rm -r "$ini" "$tmp"/php-fpm.d/*.conf
    done

    # Without root, FPM logs a notice for every user or group it is given.
    # The dump above holds them in both pools, as www.conf does
    local uid mode owners
    fpm_owners() {
        env PATH="$tmp:$PATH" PHP_INI_DIR="$tmp/php" FAKE_UID="$1" PHP_USER=app PHP_GROUP=grp PHP_PM_MAX_CHILDREN=7 \
            bash "$BASE_DIR/src/php/common/php/shell-php/php-envvars" "write_$2_config" >/dev/null 2>&1
        awk '/^\[/{s=($0 == "[two]" ? "two" : "main")} /^(user|group) =/{printf "%s%s:%s", sep, s, $1; sep=" "}' \
            "$tmp"/php-fpm.d/*.conf
    }
    for mode in static dynamic; do
        owners="$(fpm_owners 0 "$mode")"
        check_eq "FPM pools: root keeps every owner ($mode)" \
            "main:group main:user two:group two:user" "$owners"
        owners="$(fpm_owners 1000 "$mode")"
        check_eq "FPM pools: non-root writes no owner, even over a root run ($mode)" "" "$owners"
        check_eq "FPM pools: non-root keeps the other settings ($mode)" "2" \
            "$(grep -c '^pm.max_children' "$tmp"/php-fpm.d/*.conf)"
        sed '/^; Generated at/d' "$tmp"/php-fpm.d/*.conf >"$tmp/first"
        fpm_owners 1000 "$mode" >/dev/null
        check "FPM pools: a non-root restart writes the same file ($mode)" \
            cmp -s "$tmp/first" <(sed '/^; Generated at/d' "$tmp"/php-fpm.d/*.conf)
        check_eq "FPM pools: root after non-root gets the owners back ($mode)" \
            "main:group main:user two:group two:user" "$(fpm_owners 0 "$mode")"
        rm "$tmp"/php-fpm.d/*.conf
    done
    rm -rf "$tmp"
}

envfile_multiline() {
    local tmp utils name pass
    utils="$BASE_DIR/src/php/common/os/rootfs/usr/local/utils"
    tmp="$(mktemp -d)"
    printf '#!/bin/sh\n[ "$1" = @ ] || exec "$@"\n' >"$tmp/with-env"
    printf '#!/bin/sh\necho "$ENV_FILE"\n' >"$tmp/env-path"
    printf '#!/bin/sh\nexit 0\n' >"$tmp/has-cmd"
    printf '#!/bin/sh\nexit 1\n' >"$tmp/is-debug"
    chmod +x "$tmp"/*
    cp "$utils/env-default" "$tmp/env-default"
    echo 'export PHP_FROM=plain' >"$tmp/.env"

    local agent from prepend
    agent="x
touch $tmp/pwned #"
    from="a
export PHP_USER_AGENT=touch $tmp/pwned
export PHP_ERROR_APPEND_STRING=\"b\""
    prepend='q " b \ end'
    for pass in 1 2 3; do
        env -u PHP_INI_DIR PATH="$tmp:$PATH" ENV="$tmp/.env" ENV_FILE="$tmp/.env" PHP_USER_AGENT="$agent" \
            PHP_FROM="$from" PHP_ERROR_PREPEND_STRING="$prepend" \
            bash "$BASE_DIR/src/php/common/php/shell-php/php-envvars" reset_envvars >/dev/null
        cp "$tmp/.env" "$tmp/env.$pass"
    done
    check "env file: repeated runs change nothing" cmp -s "$tmp/env.1" "$tmp/env.3"

    for name in PHP_USER_AGENT PHP_FROM PHP_ERROR_PREPEND_STRING; do
        case "$name" in
            PHP_USER_AGENT) pass="$agent" ;;
            PHP_FROM) pass="$from" ;;
            *) pass="$prepend" ;;
        esac
        check_eq "env file: $name is read back as written" "$pass" \
            "$(env -i bash -c 'source "$1"; printf %s "${!2}"' _ "$tmp/.env" "$name" 2>/dev/null)"
    done
    check_not "env file: a value never runs as code" [ -e "$tmp/pwned" ]
    rm -rf "$tmp"
}

test_defaults() {
    cd "$BASE_DIR" || exit 1
    local wrapper=src/php/common/os/rootfs/usr/local/utils/msmtp-wrapper

    lacks "smtp: TLS is not forced when only a user or password is set" "$wrapper" '--tls=on'
    has "smtp: SMTP_TLS is passed to msmtp" "$wrapper" '--tls=$SMTP_TLS'
    lacks "nginx: no open_file_cache" src/php/with-nginx/rootfs/etc/nginx/nginx.conf 'open_file_cache'
    has "apache: request read timeout is off by default" src/php/with-apache/apache-config.dockerfile "APACHE_REQUEST_READ_TIMEOUT 'header=0 body=0'"
    lacks "php: session strict mode is not forced" src/php/common/php/php-ini-directives.dockerfile 'PHP_SESSION_USE_STRICT_MODE'

    # su-exec is not setuid, and web-do switches users only as root
    local web_do=src/php/common/os/rootfs/usr/local/utils/web-do bin
    check_eq "su-exec: installed mode" "--chown=root:root --chmod=0755" \
        "$(grep -B1 '^ */su-exec ' src/php/common/os/os-common.dockerfile | head -n1 | sed 's/^ *//; s/ *\\$//')"
    bin="$(mktemp -d)"
    printf '#!/bin/sh\necho "$FAKE_UID"\n' >"$bin/id"
    printf '#!/bin/sh\nexit 0\n' >"$bin/has-cmd"
    printf '#!/bin/sh\necho "su-exec $*"\n' >"$bin/su-exec"
    chmod +x "$bin"/*
    run_web_do() { FAKE_UID="$1" APP_USER=app APP_GROUP=grp PATH="$bin:$PATH" bash "$web_do" echo ok; }
    check_eq "web-do: root switches to APP_USER" "su-exec app:grp echo ok" "$(run_web_do 0)"
    check_eq "web-do: others run the command directly" "ok" "$(run_web_do 33)"

    # The Nginx service script, run as it is written, with stub commands
    local nginx_run
    nginx_run="$(awk "/s6-service nginx longrun '/{on=1; next} on && /^'\$/{exit} on" \
        src/php/with-nginx/nginx-config.dockerfile)"
    check "nginx: the service script is found and parses" bash -n <(printf '%s\n' "$nginx_run")
    mkdir "$bin/nginx-stubs"
    printf '#!/bin/sh\nexit 0\n' >"$bin/nginx-stubs/s6-service"
    printf '#!/bin/sh\nshift; exec "$@"\n' >"$bin/nginx-stubs/wait-for"
    printf '#!/bin/sh\necho "$*"\n' >"$bin/nginx-stubs/nginx"
    chmod +x "$bin/nginx-stubs"/*
    run_nginx() {
        FAKE_UID="$1" APP_USER=app APP_GROUP=grp NGINX_PID="$bin/nginx.pid" PATH="$bin/nginx-stubs:$bin:$PATH" \
            bash -c "$nginx_run"
    }
    touch "$bin/nginx.pid"
    check_eq "nginx: root drops the workers to APP_USER" "-g daemon off;user app grp;pid $bin/nginx.pid;" "$(run_nginx 0)"
    check_not "nginx: the old PID file is removed" [ -e "$bin/nginx.pid" ]
    check_eq "nginx: non-root passes no user, which Nginx would ignore with a warning" \
        "-g daemon off;pid $bin/nginx.pid;" "$(run_nginx 1000)"

    # The Apache service script, run in its service folder as s6 runs it
    local apache_run
    apache_run="$(awk "/s6-service apache longrun '/{on=1; next} on && /^'\$/{exit} on" \
        src/php/with-apache/apache-config.dockerfile)"
    mkdir "$bin/apache-svc"
    printf '#!/bin/sh\necho "$*"\n' >"$bin/nginx-stubs/apache2"
    printf '#!/bin/sh\necho /dev/stderr\n' >"$bin/nginx-stubs/log-path"
    printf '#!/bin/sh\n[ -n "$DEBUG" ]\n' >"$bin/nginx-stubs/is-debug"
    chmod +x "$bin/nginx-stubs"/*
    run_apache() { (cd "$bin/apache-svc" && DEBUG="$1" APACHE_PID="$bin/apache.pid" PATH="$bin/nginx-stubs:$PATH" bash -c "$apache_run" apache); }

    check_eq "apache: the service script starts Apache" "-E /dev/stderr -DFOREGROUND" "$(run_apache '')"
    check_not "apache: it keeps the stop signal of the service" test -e "$bin/apache-svc/down-signal"
    check_eq "apache: DEBUG runs one process" "-E /dev/stderr -DFOREGROUND -X" "$(run_apache 1)"
    check_eq "apache: which stops on SIGTERM, as it ignores SIGWINCH then" "SIGTERM" "$(cat "$bin/apache-svc/down-signal")"

    # WordPress cron: crond as root, the service loop without root
    local app="$bin/app-stubs" wp_cron wp_env
    mkdir "$app"
    cp src/php/common/os/rootfs/usr/local/utils/is-true "$app/"
    printf '#!/bin/sh\necho "s6-svc $*"\n' >"$app/s6-svc"
    printf '#!/bin/sh\necho "wp $*"\n' >"$app/wp"
    # one turn of the loop, then the second sleep ends it
    printf '#!/bin/sh\n[ ! -e "%s/slept" ] && touch "%s/slept"\n' "$app" "$app" >"$app/sleep"
    chmod +x "$app"/*

    wp_cron="$(awk "/s6-service wordpress-cron longrun '/{on=1; next} on && /^'\$/{exit} on" \
        src/webapps/wordpress/wordpress.dockerfile)"
    run_wp_cron() { rm -f "$app/slept"; FAKE_UID="$1" WORDPRESS_CRON="$2" PATH="$app:$bin:$PATH" bash -c "$wp_cron"; }
    check_eq "wordpress: the cron service stays down as root, where crond runs" "s6-svc -Od ." "$(run_wp_cron 0 1)"
    check_eq "wordpress: the cron service stays down without WORDPRESS_CRON" "s6-svc -Od ." "$(run_wp_cron 1000 '')"
    check_eq "wordpress: without root the service runs the due events" \
        "wp core is-installed"$'\n'"wp cron event run --due-now" "$(run_wp_cron 1000 1)"

    wp_env="$(grep -o "ENABLE_CRONTAB *'.*'" src/webapps/wordpress/wordpress.dockerfile | sed "s/^ENABLE_CRONTAB *'//; s/'\$//")"
    crontab_on() { FAKE_UID="$1" WORDPRESS_CRON="$2" PATH="$app:$bin:$PATH" bash -c "echo $wp_env"; }
    check_eq "wordpress: WORDPRESS_CRON turns on crond as root" "1" "$(crontab_on 0 1)"
    check_eq "wordpress: but not without root, which has no crond" "0" "$(crontab_on 1000 1)"

    # Symfony: the cache is rebuilt before migrations read it
    mkdir -p "$app/sf/bin"
    touch "$app/sf/bin/console"
    printf '#!/bin/sh\n[ "$2" = --help ] || echo "$1"\n' >"$app/console"
    printf '#!/bin/sh\necho "$*"\n' >"$app/debug-echo"
    chmod +x "$app"/*

    check_eq "symfony: cache:clear runs before the migrations" "cache:clear"$'\n'"doctrine:migrations:migrate" \
        "$(APP_PATH="$app/sf" SYMFONY_AUTO_MIGRATION=1 SYMFONY_AUTO_OPTIMIZE=1 PATH="$app:$PATH" \
            bash src/webapps/symfony/rootfs/etc/hooks/application/init-symfony)"

    # with-env: APP_ROOT from the default env file, or from the file in ENV
    local with_env
    with_env="$(sed "s#/etc/environment#$bin/none#; s#/usr/local/etc/.env#$bin/default.env#" src/php/common/os/rootfs/usr/local/utils/with-env)"
    printf '#!/bin/sh\necho "${WEBHOME:-/app}/$DOCUMENT_ROOT"\n' >"$bin/app-root"
    chmod +x "$bin/app-root"
    # shellcheck disable=SC2016
    echo 'APP_ROOT="$(app-root)"' >"$bin/default.env"
    app_root() { (cd "$bin" && ENV="$1" PATH="$bin:$PATH" bash -c "$with_env" with-env printenv APP_ROOT); }

    check_eq "with-env: APP_ROOT from the default env file" "/app/" "$(app_root '')"
    echo 'export APP_ROOT=/custom' >"$bin/set.env"
    check_eq "with-env: an ENV file that sets APP_ROOT keeps it" "/custom" "$(app_root "$bin/set.env")"
    echo 'export DOCUMENT_ROOT=web' >"$bin/root.env"
    check_eq "with-env: an ENV file that sets DOCUMENT_ROOT changes APP_ROOT" "/app/web" "$(app_root "$bin/root.env")"
    echo 'export WEBHOME=/srv' >"$bin/home.env"
    check_eq "with-env: an ENV file that sets WEBHOME changes APP_ROOT" "/srv/" "$(app_root "$bin/home.env")"

    local utils="${web_do%/*}" dir="$bin/made"
    printf '#!/bin/sh\necho "$*" >&2\n' >"$bin/debug-echo"
    printf '#!/bin/sh\nexit 1\n' >"$bin/keep-owner"
    chmod +x "$bin"/*
    as_user() { FAKE_UID=1000 APP_USER=app APP_GROUP=grp PATH="$bin:$PATH" bash "$@"; }
    check "web-mkdir: non-root creates the directory" bash -c "FAKE_UID=1000 PATH='$bin':\$PATH bash $utils/web-mkdir '$dir' && test -d '$dir'"
    check "web-chown: non-root skips" as_user "$utils/web-chown" fix "$dir"
    check "ownership: non-root skips" as_user "$utils/ownership" g 1 u 1
    check_not "pkg-add: non-root cannot install" as_user "$utils/pkg-add" some-package
    check "pkg-add: non-root with nothing to do succeeds" as_user "$utils/pkg-add"
    check_not "pkg-del: non-root cannot remove" as_user "$utils/pkg-del" some-package

    local svc="$bin/s6"
    s6_add() { S6_RUNTIME_BUNDLEDIR="$svc" PATH="$bin:$PATH" bash "$utils/s6-service" "$@" 2>/dev/null; }
    s6_add one longrun 'echo one' </dev/null
    check_eq "s6-service: one script argument" "echo one" "$(cat "$svc/one/run")"
    s6_add many longrun echo a b </dev/null
    check_eq "s6-service: several words are joined" "echo a b" "$(cat "$svc/many/run")"
    printf 'echo piped\n' | s6_add piped longrun
    check_eq "s6-service: the script can come from stdin" "echo piped" "$(cat "$svc/piped/run")"

    check_eq "listen-port: a number is used" "8080" "$(bash "$utils/listen-port" 8080 80)"
    check_eq "listen-port: empty gives the default" "80" "$(bash "$utils/listen-port" '' 80)"
    check_eq "listen-port: a Kubernetes service URL is ignored" "443" "$(bash "$utils/listen-port" tcp://10.0.0.1:443 443)"
    check_eq "listen-port: not a number gives the default" "80" "$(bash "$utils/listen-port" 80a 80)"

    # site-cert: a key per container, only in place of the built-in pair
    if command -v openssl >/dev/null && command -v sha256sum >/dev/null; then
        local site="$bin/site" site_cert="$bin/site-cert" builtin_pair
        sed "s#/etc/ssl/site#$site#; s#/usr/local/share/site-cert.sha256#$bin/builtin.sum#; s#/proc/self/mountinfo#$bin/mountinfo#" \
            "$utils/site-cert" >"$site_cert"
        cp "$utils/mkcert" "$bin/mkcert"
        chmod +x "$site_cert" "$bin/mkcert"

        reset_site() {
            rm -rf "$site"; mkdir -p "$site"; : >"$site/dhparam.pem"
            PATH="$bin:$PATH" bash "$utils/mkcert" --cert-file "$site/server.crt" --key-file "$site/server.key" localhost >/dev/null 2>&1
            sha256sum "$site/server.crt" >"$bin/builtin.sum"
            : >"$bin/mountinfo"
            builtin_pair="$(cat "$site/server.crt" "$site/server.key")"
        }
        site_cert() { PATH="$bin:$PATH" bash "$site_cert" 2>/dev/null; }
        pair() { cat "$site/server.crt" "$site/server.key"; }

        reset_site; site_cert
        local first; first="$(pair)"
        check_not "site-cert: the test has a built-in pair" [ -z "$builtin_pair" ]
        check_not "site-cert: the built-in pair is replaced" [ "$first" = "$builtin_pair" ]
        check "site-cert: the new key matches the new certificate" bash -c \
            "[ \"\$(openssl x509 -in '$site/server.crt' -noout -pubkey)\" = \"\$(openssl pkey -in '$site/server.key' -pubout)\" ]"
        check_eq "site-cert: the key is not readable by others" "640" "$(stat -c %a "$site/server.key" 2>/dev/null || stat -f %Lp "$site/server.key")"
        check_eq "site-cert: nothing is left in the folder" "dhparam.pem server.crt server.key" "$(ls -A "$site" | join_lines)"
        site_cert
        check_eq "site-cert: a second start keeps the key" "$first" "$(pair)"

        reset_site; echo "1 2 3 4 $site rw - x" >"$bin/mountinfo"; site_cert
        check_eq "site-cert: a mounted folder is not touched" "$builtin_pair" "$(pair)"
        reset_site; echo "1 2 3 4 $site/server.key rw - x" >"$bin/mountinfo"; site_cert
        check_eq "site-cert: a mounted key is not touched" "$builtin_pair" "$(pair)"

        reset_site; printf '#!/bin/sh\nexit 1\n' >"$bin/mkcert"; site_cert
        check_eq "site-cert: a failure keeps the built-in pair" "$builtin_pair" "$(pair)"
        check_eq "site-cert: a failure leaves nothing behind" "dhparam.pem server.crt server.key" "$(ls -A "$site" | join_lines)"
        check "site-cert: a failure does not stop the start" site_cert

        cp "$utils/mkcert" "$bin/mkcert"
        if [ "$(id -u)" != 0 ]; then
            reset_site; chmod 555 "$site"; site_cert
            check_eq "site-cert: a read-only folder keeps the built-in pair" "$builtin_pair" "$(pair)"
            chmod 755 "$site"
        fi
    else
        skip "site-cert: no openssl or sha256sum"
    fi

    printf '#!/bin/bash\nexec "$@"\n' >"$bin/with-env"
    printf '#!/bin/bash\n[ "$1" != php-fpm ] || [ -n "$FAKE_FPM" ]\n' >"$bin/has-cmd"
    printf '#!/bin/bash\necho "curl ${*: -1}"\n' >"$bin/curl"
    printf '#!/bin/bash\necho "php $*"\n' >"$bin/php"
    chmod +x "$bin"/*
    health() { HEALTH_CHECK_URL="$1" FAKE_FPM="$2" PATH="$bin:$PATH" bash "$utils/healthcheck" 2>&1; }
    check_eq "healthcheck: /healthz becomes /readyz with PHP-FPM" "curl http://127.0.0.1:2020/readyz" "$(health http://127.0.0.1:2020/healthz 1)"
    check_eq "healthcheck: /healthz stays without PHP-FPM" "curl http://127.0.0.1:2020/healthz" "$(health http://127.0.0.1:2020/healthz '')"
    check_eq "healthcheck: another URL is kept" "curl http://127.0.0.1/up" "$(health http://127.0.0.1/up 1)"
    check_eq "healthcheck: no URL pings PHP-FPM" "php -n /usr/local/utils/fpm-ping" "$(health '' 1)"
    check_not "healthcheck: no URL and no PHP-FPM fails" health '' ''

    # The entrypoint of the php image, with the block the build writes in it
    local init="$bin/init" stubs="$bin/init-stubs" block
    block="$(sed -n '/^    sed -i .\/exec "\$@"\/c\\$/,/^exec "\$@"'"'"' \/init$/p' src/php/common/php/php-extensions.dockerfile)"
    check "entrypoint: the block for /init is found" test -n "$block"

    mkdir "$stubs"
    # As GNU sed writes it: the lines after c\, without their \n\ ends
    { printf '#!/bin/sh\nset -e\nif [ "${1#-}" != "$1" ]; then\n\tset -- php-fpm "$@"\nfi\n\n'
      sed -e 1d -e 's/\\n\\$//' -e "s/' \/init\$//" <<<"$block"; } >"$init"
    printf '#!/bin/sh\necho "$CONF/$1"\n' >"$stubs/php-envvars"
    for cmd in php-fpm web-do args; do printf '#!/bin/sh\nprintf "[%%s]" %s "$@"\n' "$cmd" >"$stubs/$cmd"; done
    chmod +x "$stubs"/*
    touch "$stubs/php_conf" "$stubs/fpm_conf"
    entry() { CONF="$stubs" PATH="$stubs:$PATH" bash "$init" "$@"; }
    local fpm="[php-fpm][-c][$stubs/php_conf][-y][$stubs/fpm_conf][--allow-to-run-as-root][-d][clear_env=no]"

    check_eq "entrypoint: arguments that name php-fpm pass as they are" "[args][echo a; : php-fpm x; echo b]" \
        "$(entry args 'echo a; : php-fpm x; echo b')"
    check_eq "entrypoint: an argument php does not switch the user" "[args][true php]" "$(entry args 'true php')"
    check_eq "entrypoint: php-fpm gets the generated files" "$fpm[-F]" "$(entry php-fpm -F)"
    check_eq "entrypoint: an option alone runs php-fpm" "$fpm[-F][-R]" "$(entry -F -R)"
    check_eq "entrypoint: php runs as the app user" "[web-do][php][-r][echo 1;]" "$(entry php -r 'echo 1;')"
    check_eq "entrypoint: php-fpm without the generated files runs as is" "[php-fpm][-t]" "$(CONF=/none PATH="$stubs:$PATH" bash "$init" php-fpm -t)"
    rm -rf "$bin"

    local nginx=src/php/with-nginx apache=src/php/with-apache f8p=src/php/with-f8p rr=src/php/with-roadrunner
    local common=src/php/common hook
    # an idle FastCGI connection holds an FPM child
    check_not "nginx: FastCGI connections are closed" grep -rqE 'fastcgi_keep_conn +on' "$nginx/rootfs/etc/nginx"
    check_not "nginx: no proxy is trusted by default" grep -qE '^[[:space:]]*set_real_ip_from' "$nginx/rootfs/etc/nginx/nginx.conf"
    # Without any entry Apache trusts every client (#456), so only a reserved address is listed
    check_eq "apache: no proxy is trusted by default" "RemoteIPTrustedProxy 192.0.2.1" \
        "$(grep -E '^[[:space:]]*RemoteIP(Trusted|Internal)Proxy' "$apache/rootfs/etc/apache2/apache2.conf" | xargs)"
    check_not "roadrunner: private ranges are not trusted by default" grep -q '10.0.0.0/8' "$rr/rootfs/etc/hooks/server/init-roadrunner"
    has "frankenphp: trusted proxies come from TRUSTED_PROXIES only" "$f8p/rootfs/etc/caddy/Caddyfile" 'trusted_proxies static {$CADDY_TRUSTED_PROXIES}'
    has "frankenphp: a forged X-Forwarded-For entry is skipped" "$f8p/rootfs/etc/caddy/Caddyfile" 'trusted_proxies_strict'
    has "frankenphp: no proxy sets HTTPS by default" "$f8p/rootfs/etc/caddy/Caddyfile" 'remote_ip {$CADDY_TRUSTED_PROXIES:192.0.2.1}'
    check_eq "frankenphp: both sites pass the client to PHP" "2" "$(grep -c 'import php-client' "$f8p/rootfs/etc/caddy/Caddyfile")"
    has "apache: a listed proxy may report a private client" "$apache/rootfs/etc/hooks/server/init-apache" 'RemoteIPInternalProxy $cidr'
    check_not "roadrunner: the forgeable proxy_ip_parser stays off" grep -rq 'proxy_ip_parser' "$rr/rootfs"
    check_eq "hook: a marker that cannot be written is silent" "" "$(PATH="$common/os/rootfs/usr/local/utils:$PATH" bash "$common/os/rootfs/usr/local/utils/hook" no-such-dir/marker 2>&1)"
    has "apache: the OS package is removed after the source build (#479)" "$apache/apache-install.dockerfile" 'keep-libs'
    lacks "apache: no fallback to the OS package" "$apache/apache-install.dockerfile" 'APACHE_VERSION=os'

    local tp="$common/os/rootfs/usr/local/utils/trusted-proxies" stub
    stub="$(mktemp -d)"
    printf '#!/bin/sh\necho "$@" >&2\n' >"$stub/debug-echo"
    chmod +x "$stub/debug-echo"
    tp_run() { PATH="$stub:$PATH" TRUSTED_PROXIES="$1" bash "$tp" 2>/dev/null | join_lines; }
    check_eq "trusted-proxies: private" "10.0.0.0/8 172.16.0.0/12 192.168.0.0/16 fd00::/8" "$(tp_run private)"
    check_eq "trusted-proxies: a mixed list" "203.0.113.0/24 10.0.0.0/8 172.16.0.0/12 192.168.0.0/16 fd00::/8 2001:db8::/32" "$(tp_run '203.0.113.0/24,private 2001:db8::/32')"
    check_eq "trusted-proxies: a bad item is skipped" "10.1.2.3" "$(tp_run '10.1.2.3,bad!,a;b')"
    check_eq "trusted-proxies: empty list" "" "$(tp_run '')"
    check "trusted-proxies: a bad item gives a warning on stderr" test -n "$(PATH="$stub:$PATH" TRUSTED_PROXIES='bad!' bash "$tp" 2>&1 >/dev/null)"
    rm -rf "$stub"
    for hook in "$nginx/rootfs/etc/hooks/server/init-nginx" "$apache/rootfs/etc/hooks/server/init-apache" \
        "$f8p/rootfs/etc/hooks/server/init-f8p" "$rr/rootfs/etc/hooks/server/init-roadrunner"; do
        check "trusted-proxies: $(basename "$hook") uses the utility" grep -q '\$(trusted-proxies)' "$hook"
    done

    for hook in nginx apache frankenphp roadrunner; do
        case "$hook" in
            nginx) hook="$nginx/nginx-config.dockerfile" ;;
            apache) hook="$apache/apache-config.dockerfile" ;;
            frankenphp) hook="$f8p/f8p-config.dockerfile" ;;
            roadrunner) hook="$rr/roadrunner-config.dockerfile" ;;
        esac
        check "health: $(basename "$hook") checks /healthz" grep -qE 'HEALTH_CHECK_URL +.*:\$\{HEALTH_PORT\}/healthz' "$hook"
    done

    check "apache: /readyz is allowed" sh -c 'grep -A1 "<Location \"/readyz\">" "$1" | grep -q "Require all granted"' _ "$apache/rootfs/etc/apache2/sites-enabled/01-health.conf"

    # One reading of PHP_LISTEN for the web servers
    local handler listen upstream
    # On * and localhost FPM binds where PHP resolves, a stub answers ::1 here
    local stub
    stub="$(mktemp -d)"
    printf '#!/bin/sh\necho "[::1]"\n' >"$stub/php"
    chmod +x "$stub/php"
    for listen in /run/php-fpm.sock=unix:/run/php-fpm.sock 9000=127.0.0.1:9000 127.0.0.1:9001=127.0.0.1:9001 \
        0.0.0.0:9000=127.0.0.1:9000 '*:9000=[::1]:9000' localhost:9000=[::1]:9000 '[::1]:9000=[::1]:9000' \
        '[::]:9000=127.0.0.1:9000' fpm:9000=fpm:9000 =127.0.0.1:9000; do
        check_eq "php-listen: PHP_LISTEN=${listen%%=*}" "${listen#*=}" \
            "$(PHP_LISTEN="${listen%%=*}" PATH="$stub:$PATH" bash "$common/os/rootfs/usr/local/utils/php-listen")"
    done
    rm -r "$stub"

    handler="$(sed -n '/^# Apache names a Unix socket/,/^esac$/p' "$apache/rootfs/etc/hooks/server/init-apache")"
    check "apache: the PHP handler code is found" test -n "$handler"
    for listen in '/run/php-fpm.sock=proxy:unix:/run/php-fpm.sock|fcgi://localhost' 9000=proxy:fcgi://127.0.0.1:9000 \
        '[::]:9000=proxy:fcgi://127.0.0.1:9000' fpm:9000=proxy:fcgi://fpm:9000; do
        check_eq "apache: PHP_LISTEN=${listen%%=*} reaches PHP-FPM" "${listen#*=}" \
            "$(PHP_LISTEN="${listen%%=*}" PATH="$common/os/rootfs/usr/local/utils:$PATH" bash -c "$handler"'; echo "$php_handler"')"
    done

    upstream="$(sed -n '/^# PHP-FPM at PHP_LISTEN/,/php-upstream.conf$/p' "$nginx/rootfs/etc/hooks/server/init-nginx" | sed 's#/etc/nginx/php-upstream.conf#/dev/stdout#')"
    for listen in '127.0.0.1:9001=server "127.0.0.1:9001";' '/run/my php.sock=server "unix:/run/my php.sock";'; do
        check_eq "nginx: the upstream follows PHP_LISTEN=${listen%%=*}" "${listen#*=}" \
            "$(PHP_LISTEN="${listen%%=*}" PATH="$common/os/rootfs/usr/local/utils:$PATH" bash -c "$upstream")"
    done
    check "nginx: the upstream reads the file that the start hook writes" \
        grep -q 'include /etc/nginx/php-upstream.conf;' "$nginx/rootfs/etc/nginx/nginx.conf"
    check_eq "nginx: without the start hook it uses the default socket" "server unix:/run/php-fpm.sock;" \
        "$(grep -v '^#' "$nginx/rootfs/etc/nginx/php-upstream.conf")"

    for hook in apache2.conf sites-enabled/01-health.conf; do
        check "apache: $hook has the handler the start hook rewrites" grep -q 'SetHandler "proxy:unix:' "$apache/rootfs/etc/apache2/$hook"
    done

    static_dir() { # <static.dir in .rr.yaml> [root] [options]
        (
            has-cmd() { return 0; }
            yq() { echo "$dir"; }
            app-root() { echo "$root"; }
            dir="$1" root="${2:-/tmp}" APP_PATH=/tmp ROADRUNNER_COMMAND_OPTIONS="${3:-}"
            . "$rr/rootfs/usr/local/bin/roadrunner-static"
        )
    }
    check_eq "roadrunner: static files come from DOCUMENT_ROOT" "http.static.dir=/tmp" "$(static_dir .)"
    check_eq "roadrunner: a static.dir of your own is kept" "" "$(static_dir public)"
    check_eq "roadrunner: a config file of your own is kept" "" "$(static_dir . /tmp '-c /tmp/other.yaml')"

    rr_args() { # <root>: the arguments the start script passes to rr
        (
            id() { echo 0; }
            in-app() { printf '[%s]' "$@"; }
            exec() { "$@"; }
            listen-port() { echo "$2"; }
            is-debug() { return 1; }
            log-path() { :; }
            roadrunner-health() { :; }
            roadrunner-static() { static_dir . "$root"; }
            root="$1" ROADRUNNER_COMMAND_OPTIONS=
            eval "$(sed -n "/s6-service roadrunner longrun/,/^'$/p" "$rr/roadrunner-config.dockerfile" |
                sed "1d;\$d;s#/run/roadrunner.err#$rr_err#")"
        )
    }

    local space rr_err rr_exit
    space="$(mktemp -d)/my public"
    mkdir "$space"
    rr_err="${space%/*}/err"
    check "roadrunner: a DOCUMENT_ROOT with a space stays one argument" \
        grep -qF "[-o][http.static.dir=$space]" <<<"$(rr_args "$space")"

    # An error in the config stops the container, another one restarts rr
    stub="${space%/*}"
    rr_exit="$(sed "s#/run/roadrunner.err#$rr_err#; s#/run/s6-linux-init-container-results#$stub#; s#/run/s6/basedir/bin/halt#$stub/halt#" \
        "$rr/rootfs/etc/hooks/s6-exit-roadrunner/00-config-error")"
    printf '#!/bin/sh\necho halt\n' >"$stub/halt"
    printf '#!/bin/sh\necho "pkill $*"\n' >"$stub/pkill"
    printf '#!/bin/sh\nshift; echo "$*"\n' >"$stub/debug-echo"
    chmod +x "$stub/halt" "$stub/pkill" "$stub/debug-echo"

    rr_exits() { printf '%b' "$1" >"$rr_err"; PATH="$stub:$PATH" bash -c "$rr_exit" 2>&1 | paste -sd'|' -; }

    check_eq "roadrunner: a stop without an error is quiet" "" "$(rr_exits '')"
    check_eq "roadrunner: an error after the start shows, rr starts again" "serve error from the plugin" \
        "$(rr_exits 'serve error from the plugin\n')"
    check_not "roadrunner: and the exit code stays" test -e "$stub/exitcode"
    check_eq "roadrunner: a config error shows and stops the container" \
        "handle_serve_command:|  http_plugin_init:|The config above is wrong, so the container stops.|pkill -f ~verify-server/run|halt" \
        "$(rr_exits 'handle_serve_command:\n  http_plugin_init:\n')"
    check_eq "roadrunner: with exit code 1" "1" "$(cat "$stub/exitcode")"
    rm -rf "$stub"

    # autorun: byte order in any case, env reloaded only after a change
    local ar="$common/os/rootfs/usr/local/utils/autorun" name
    stub="$(mktemp -d)"
    mkdir -p "$stub/d/sub" "$stub/f" "$stub/ok" "$stub/r" "$stub/bin"

    for name in b C a _x 10-x 2-x .dot x.sh 'z y' b.1 B-2 '~last' zz; do printf '#!/bin/sh\necho "%s $*"\n' "$name" >"$stub/d/$name"; done
    printf '#!/bin/sh\necho sub\n' >"$stub/d/sub/s"
    printf '#!/bin/sh\necho f1; exit 4\n' >"$stub/f/1"
    printf '#!/bin/sh\necho f2; exit 5\n' >"$stub/f/2"
    printf '#!/bin/sh\necho f3\n' >"$stub/f/3"
    printf '#!/bin/sh\necho ok\n' >"$stub/ok/1"
    mkdir -p "$stub/in"
    printf '#!/bin/sh\nread -r line; echo "got $line"\n' >"$stub/in/1"
    printf '#!/bin/sh\n[ -z "$WRITE" ] || echo "export NEW=1" >>"$ENV"\n' >"$stub/r/1"
    printf '#!/bin/sh\necho "NEW=${NEW:-unset}"\n' >"$stub/r/2"
    printf '#!/bin/sh\n. "$ENV"\nexec "$@"\n' >"$stub/bin/with-env"
    printf '#!/bin/sh\necho "session $1" >&2\nexec "$@"\n' >"$stub/bin/setsid"
    chmod +x "$stub"/*/* "$stub/d/.dot"
    chmod -x "$stub/d/x.sh"
    printf '#!/bin/sh\necho noexec\n' >"$stub/d/noexec"
    # An env file written before autorun starts
    : >"$stub/env"
    touch -t 202001010000 "$stub/env"

    autorun() { ENV="$stub/env" PATH="$stub/bin:$PATH" bash "$ar" "$@" 2>/dev/null; }

    check_eq "autorun: any case, digits and dots in byte order, ~ last, dot files and .sh files, no subfolder, AUTORUN_ARGS" \
        ".dot 1 two words|10-x 1 two words|2-x 1 two words|a 1 two words|b 1 two words|B-2 1 two words|b.1 1 two words|C 1 two words|x.sh 1 two words|z y 1 two words|zz 1 two words|_x 1 two words|~last 1 two words" \
        "$(AUTORUN_ARGS="1 'two words'" LC_ALL=C autorun "$stub/d" | paste -sd'|' -)"
    check_eq "autorun: a script reads the stdin of autorun" "got input" "$(echo input | autorun "$stub/in")"
    check_eq "autorun: each script runs in its own session" "session $stub/ok/1" \
        "$(ENV="$stub/env" PATH="$stub/bin:$PATH" bash "$ar" "$stub/ok" 2>&1 >/dev/null)"
    check_eq "autorun: a failing script is reported and the next one runs" "f1|autorun: $stub/f/1 exited with return code 4|f2|autorun: $stub/f/2 exited with return code 5|f3" \
        "$(ENV="$stub/env" PATH="$stub/bin:$PATH" bash "$ar" "$stub/f" 2>&1 | grep -v '^session ' | paste -sd'|' -)"
    check_eq "autorun: no env file changed, no reload" "NEW=unset" "$(autorun "$stub/r")"
    check_eq "autorun: a script changes the env file, the next one sees it" "NEW=1" "$(WRITE=1 autorun "$stub/r")"

    check "autorun: without --strict a failure is only reported" autorun "$stub/f"
    check_eq "autorun: --strict stops at the first failure" "f1" "$(autorun --strict "$stub/f" "$stub/ok" | paste -sd'|' -)"
    autorun --strict "$stub/f" >/dev/null
    check_eq "autorun: with its status" "4" "$?"
    rm -rf "$stub"

    # config-test: hook --strict runs the checks, here with stub commands
    local hk ok cmd server checks
    stub="$(mktemp -d)"
    checks="$stub/etc/hooks/config-test"
    mkdir -p "$checks" "$stub/app/hooks/config-test" "$stub/app/hooks/loose" "$stub/etc/hooks/loose" "$stub/tmp/hooks"
    hk="$(sed "s#/etc/hooks#$stub/etc/hooks#g; s#/tmp/hooks#$stub/tmp/hooks#g" "$common/os/rootfs/usr/local/utils/hook")"

    printf '#!/bin/sh\ncase " $BAD " in *" ${0##*/} "*) echo "${0##*/}: wrong"; exit 1 ;; esac\n[ "${0##*/}" != php ] || [ -z "$BADINI" ] || echo "PHP:  syntax error, unexpected END_OF_LINE in /x.ini on line 2"\nexit 0\n' >"$stub/tool"
    for cmd in php php-fpm nginx apache2 frankenphp; do cp "$stub/tool" "$stub/$cmd"; done
    cp "$common/os/rootfs/usr/local/utils/autorun" "$stub/autorun"
    printf '#!/bin/sh\nexec "$@"\n' >"$stub/in-app"
    printf '#!/bin/sh\nexec "$@"\n' >"$stub/setsid"
    printf '#!/bin/sh\n' >"$stub/debug-echo"
    printf '#!/bin/sh\nprintf "/gen/%%s" "$1"\n' >"$stub/php-envvars"
    chmod +x "$stub"/*

    config_test() { BAD="$1" BADINI="$2" APP_PATH="$stub/app" PATH="$stub:$PATH" bash -c "$hk" hook --strict config-test 2>&1; }
    # autorun names the failing script after its error
    config_error() { config_test "$@" | grep -v ' exited with return code '; }

    check "config-test: an empty folder passes" config_test '' ''

    for ok in "$common/os" "$nginx" "$apache" "$f8p" "$rr"; do
        for cmd in "$ok"/rootfs/etc/hooks/config-test/*; do
            check "config-test: $(basename "$ok") ships the executable check $(basename "$cmd")" test -x "$cmd"
            cp "$cmd" "$checks/"
        done
    done

    check_eq "config-test: PHP runs first, then PHP-FPM, then the servers" "10-php 20-php-fpm 30-apache 30-frankenphp 30-nginx 30-roadrunner" "$(cd "$checks" && echo *)"
    check "config-test: a valid config passes" config_test '' ''
    check_eq "config-test: a broken ini fails with the PHP error" "PHP:  syntax error, unexpected END_OF_LINE in /x.ini on line 2" "$(config_error '' 1)"
    check_not "config-test: and fails" config_test '' 1
    for cmd in php-fpm nginx apache2 frankenphp; do
        check_eq "config-test: a failing $cmd check stops with its error" "$cmd: wrong" "$(config_error "$cmd" '')"
    done
    check_eq "config-test: it stops at the first failure, not only the last" "php-fpm: wrong" "$(config_error 'php-fpm nginx' '')"

    printf '#!/bin/sh\necho mine >&2; exit 3\n' >"$stub/app/hooks/config-test/mine"
    chmod +x "$stub/app/hooks/config-test/mine"
    check_eq "config-test: a check of your own in \$APP_PATH/hooks runs too" "mine" "$(config_error '' '')"
    config_test '' '' >/dev/null
    check_eq "config-test: and its status comes back" "3" "$?"
    chmod -x "$stub/app/hooks/config-test/mine" "$checks/30-nginx"
    check "config-test: a file that is not executable is skipped" config_test nginx ''

    # Other hooks keep ignoring a failure that is not the last script
    cp "$stub/app/hooks/config-test/mine" "$stub/etc/hooks/loose/mine"
    chmod +x "$stub/etc/hooks/loose/mine"
    check "hook: without --strict a failing script does not fail the hook" \
        env APP_PATH="$stub/app" PATH="$stub:$PATH" bash -c "$hk" hook loose
    mkdir -p "$stub/app/hooks/fine"
    printf '#!/bin/sh\necho fine\n' >"$stub/app/hooks/fine/ok"
    chmod +x "$stub/app/hooks/fine/ok"
    check_eq "hook: --strict stops at the first failing hook, with its status" "mine|3" \
        "$( (APP_PATH="$stub/app" PATH="$stub:$PATH" bash -c "$hk" hook --strict loose fine 2>&1 | grep -v ' exited with return code '; echo "${PIPESTATUS[0]}") | paste -sd'|' -)"

    # The socket folders come from the pools FPM dumps, yours too
    printf '#!/bin/sh\nprintf "[t] NOTICE: [www]\\n[t] NOTICE: \\tlisten = %%s\\n[t] NOTICE: [app]\\n[t] NOTICE: \\tpm.status_listen = %%s\\n" "$LISTEN" "$STATUS"\n' >"$stub/php-fpm"
    check_eq "config-test: a socket in a missing folder stops the container" \
        "$stub/none/php.sock: the folder of this socket does not exist." "$(LISTEN="$stub/none/php.sock" config_error '' '')"
    check_eq "config-test: in a pool of your own too" \
        "$stub/none/s.sock: the folder of this socket does not exist." "$(LISTEN=9000 STATUS="$stub/none/s.sock" config_error '' '')"
    LISTEN="$stub/php.sock" STATUS="$stub/s.sock" config_test '' '' >/dev/null
    check_eq "config-test: sockets in folders that exist pass" "0" "$?"

    # Values PHP or FPM would read as 0
    local v
    for v in 512M 1g -1 1024; do
        PHP_MEMORY_LIMIT="$v" config_test "" "" >/dev/null
        check_eq "config-test: PHP_MEMORY_LIMIT=$v passes" "0" "$?"
    done
    for v in abc 256MB 1.5G; do
        check_eq "config-test: PHP_MEMORY_LIMIT=$v stops" "PHP_MEMORY_LIMIT=$v: use a number of bytes, with K, M or G, or -1." "$(PHP_MEMORY_LIMIT="$v" config_error '' '')"
    done

    for v in 9000 '*:9000' localhost:9000 127.0.0.1:9000 '[::]:9000' php-fpm.local:9000 /run/php-fpm.sock; do
        PHP_LISTEN="$v" config_test '' '' >/dev/null
        check_eq "config-test: PHP_LISTEN=$v passes" "0" "$?"
    done
    for v in '*:abc' abc php.sock localhost: :9000; do
        check_eq "config-test: PHP_LISTEN=$v stops" \
            "PHP_LISTEN=$v: use a port, host:port or a socket path such as /run/php-fpm.sock." "$(PHP_LISTEN="$v" config_error '' '')"
    done

    for v in 0660 660 0777; do
        PHP_LISTEN_MODE="$v" config_test '' '' >/dev/null
        check_eq "config-test: PHP_LISTEN_MODE=$v passes" "0" "$?"
    done
    for v in abc 0999 u+rw; do
        check_eq "config-test: PHP_LISTEN_MODE=$v stops" "PHP_LISTEN_MODE=$v: use an octal mode such as 0660." "$(PHP_LISTEN_MODE="$v" config_error '' '')"
    done

    # The service loads only the generated files, with a renamed pool among them
    printf '#!/bin/sh\necho "$*"; exit 1\n' >"$stub/php-fpm"
    check_eq "config-test: PHP-FPM tests the files the service starts with" \
        "-tt --allow-to-run-as-root -c /gen/php_conf -y /gen/fpm_conf" "$(config_error '' '')"
    printf '#!/bin/sh\necho "[t] NOTICE: a dump line"; echo "[t] ERROR: wrong"; exit 1\n' >"$stub/php-fpm"
    check_eq "config-test: a failing PHP-FPM shows its error without the dump" "[t] ERROR: wrong" "$(config_error '' '')"

    # RoadRunner: the config file, with the service of the image
    local rr_check
    rr_check="$(sed "s#/etc/s6-overlay/user-bundles.d#$stub/s6#" "$rr/rootfs/etc/hooks/config-test/30-roadrunner")"
    mkdir -p "$stub/s6/roadrunner" "$stub/rr"
    cp "$common/os/rootfs/usr/local/utils/has-cmd" "$stub/has-cmd"
    printf '#!/bin/sh\n! grep -q broken "$2" || { echo "yq: $2 is broken" >&2; exit 1; }\ncase "$1" in .server.command*) echo "$RR_CMD" ;; esac\n' >"$stub/yq"
    chmod +x "$stub/has-cmd" "$stub/yq"
    rr_test() { APP_PATH="$stub/rr" ROADRUNNER_COMMAND_OPTIONS="$1" PATH="$stub:$PATH" bash -c "$rr_check" 2>&1; }

    check "config-test: RoadRunner without its service is not checked" rr_test ''
    touch "$stub/s6/roadrunner/run"
    check_eq "config-test: RoadRunner without .rr.yaml stops" "RoadRunner config not found: $stub/rr/.rr.yaml" "$(rr_test '')"
    check_not "config-test: and fails" rr_test ''
    check "config-test: RoadRunner with a config file of your own is not checked" rr_test '-o a=b -c /x.yaml'
    echo 'version: "3"' >"$stub/rr/.rr.yaml"
    check "config-test: RoadRunner with a valid .rr.yaml passes" rr_test ''
    echo 'broken: [1,' >"$stub/rr/.rr.yaml"
    check_eq "config-test: RoadRunner with a broken .rr.yaml stops with the error" "yq: $stub/rr/.rr.yaml is broken" "$(rr_test '')"
    check_not "config-test: and fails" rr_test ''

    # server.command: only a program or a .php file that does not exist stops
    echo 'version: "3"' >"$stub/rr/.rr.yaml"
    touch "$stub/rr/worker.php"
    local cmd_ok cmd_bad
    for cmd_ok in '' 'sh worker.php' "sh $stub/rr/worker.php" 'sh -d x=1 worker.php' 'sh ${APP_PATH}/none.php' '$PHP worker.php' 'sh artisan octane:start'; do
        RR_CMD="$cmd_ok" rr_test '' >/dev/null
        check_eq "config-test: RoadRunner server.command '$cmd_ok' passes" "0" "$?"
    done
    RR_CMD='sh none.php' rr_test '-o server.command=x' >/dev/null
    check_eq "config-test: RoadRunner server.command set in ROADRUNNER_COMMAND_OPTIONS is not checked" "0" "$?"
    for cmd_bad in "sh none.php:$stub/rr/none.php" "sh /none/w.php:/none/w.php" "no-such-php worker.php:no-such-php"; do
        check_eq "config-test: RoadRunner server.command '${cmd_bad%%:*}' stops" \
            "RoadRunner server.command: ${cmd_bad#*:} not found." "$(RR_CMD="${cmd_bad%%:*}" rr_test '')"
    done
    rm -rf "$stub"

    # A broken ini skips the project setup, so Composer does not repeat its error
    stub="$(mktemp -d)"
    printf '#!/bin/sh\necho "PHP:  syntax error, unexpected END_OF_LINE in /x.ini on line 2" >&2\n' >"$stub/php"
    printf '#!/bin/sh\necho composer >>"$LOG"\n' >"$stub/composer"
    printf '#!/bin/sh\necho "$*" >>"$LOG"\n' >"$stub/debug-echo"
    printf '#!/bin/sh\ncommand -v "$1" >/dev/null\n' >"$stub/has-cmd"
    printf '#!/bin/sh\nmkdir -p "$@"\n' >"$stub/web-mkdir"
    printf '#!/bin/sh\nexit 1\n' >"$stub/is-true"
    chmod +x "$stub"/*
    mkdir "$stub/app"

    for script in 10-create-project 20-create-index 30-other-fixes; do
        LOG="$stub/log" APP_PATH="$stub/app" APP_ROOT="$stub/app/public" PATH="$stub:$PATH" \
            bash "$common/os/rootfs/etc/hooks/bootstrap/$script" >/dev/null 2>&1
    done
    check_eq "create-project: a broken ini skips Composer" "-w PHP cannot read an ini file, so the project is not set up." "$(cat "$stub/log")"
    # A later boot with a fixed ini creates the project in the empty folder
    check_eq "bootstrap: a broken ini leaves the app folder empty" "" "$(ls -A "$stub/app")"
    rm -rf "$stub"

    local health="$rr/rootfs/usr/local/bin/roadrunner-health"
    stub="$(mktemp -d)"
    printf '#!/bin/sh\nfor a; do u=$a; done\necho "$u"\n' >"$stub/curl"
    printf '#!/bin/sh\nexit 1\n' >"$stub/is-debug"
    chmod +x "$stub/curl" "$stub/is-debug"
    rr_ask() { printf 'GET %s HTTP/1.1\r\nHost: x\r\n\r\n' "$1" | HEALTH_PORT= ROADRUNNER_COMMAND_OPTIONS= PATH="$stub:$PATH" bash "$health"; }
    check_eq "roadrunner: /healthz" "http://127.0.0.1:2114/health?plugin=http" "$(rr_ask /healthz)"
    check_eq "roadrunner: /readyz" "http://127.0.0.1:2114/ready?plugin=http" "$(rr_ask /readyz)"
    check_eq "roadrunner: the old URL is passed as is" "http://127.0.0.1:2114/health?plugin=http" "$(rr_ask '/health?plugin=http')"
    check_eq "roadrunner: a target without a slash is refused" "" "$(rr_ask '@example.com/')"
    printf '#!/bin/sh\nexit 0\n' >"$stub/is-debug"
    chmod +x "$stub/is-debug"
    rr_debug() { printf 'GET %s HTTP/1.1\r\n\r\n' "$1" | HEALTH_PORT= ROADRUNNER_COMMAND_OPTIONS= PATH="$stub:$PATH" bash "$health" | grep "^HTTP/" | tr -d '\r'; }
    check_eq "roadrunner: DEBUG=1 is healthy while the status server answers" "HTTP/1.1 200 OK" "$(rr_debug /healthz)"
    check_eq "roadrunner: DEBUG=1 is ready while the status server answers" "HTTP/1.1 200 OK" "$(rr_debug /readyz)"
    printf '#!/bin/sh\nexit 7\n' >"$stub/curl"
    check_eq "roadrunner: DEBUG=1 without a status server is not healthy" "HTTP/1.1 503 Service Unavailable" "$(rr_debug /healthz)"
    rr_get() { HEALTH_PORT= ROADRUNNER_COMMAND_OPTIONS="$2" bash "$health" "$1"; }
    check_eq "roadrunner: a custom status.address is the backend" "0.0.0.0:9999" "$(rr_get backend '-o status.address=0.0.0.0:9999')"
    check_eq "roadrunner: a custom status.address on another port is kept" "" "$(rr_get override '-o status.address=0.0.0.0:9999')"
    check_eq "roadrunner: status.address on HEALTH_PORT is moved" "-o status.address=127.0.0.1:2114" "$(rr_get override '-o status.address=0.0.0.0:2020')"
    rm -rf "$stub"

    finish
}

# Runs the PHP of the scripts, which the host may not have
test_php() {
    if ! command -v php >/dev/null 2>&1; then
        skip "php: the PHP scripts (no php)"
        finish
        return
    fi
    echo "php: $(php -r 'echo PHP_VERSION;')$(command -v php-fpm >/dev/null || echo ', no php-fpm')"
    envfile_multiline
    fpm_pools
    ini_quoting
    ini_expression
    build_guard
    php_restarts
    fpm_starts
    finish
}

# Each start runs PHP with the ini that the start before wrote,
# so what it disables or sets must not change the next files
php_restarts() {
    local tmp script="$BASE_DIR/src/php/common/php/shell-php/php-envvars" case want action vars first
    tmp="$(mktemp -d)"
    mkdir "$tmp/bin" "$tmp/stop"
    printf '#!/bin/sh\nexec "$@"\n' >"$tmp/bin/with-env"
    printf '#!/bin/sh\nexit 0\n' >"$tmp/bin/has-cmd"
    printf '#!/bin/sh\nexit 1\n' >"$tmp/bin/is-debug"
    printf '#!/bin/sh\nprintf "[global]\\ndaemonize = no\\n[www]\\nlisten = 9000\\npm = dynamic\\npm.max_children = 5\\n"\n' >"$tmp/bin/php-fpm"
    # Stops PHP while it reads the FPM dump
    printf '#!/bin/sh\nwhile [ ! -s "$PID_FILE" ]; do sleep 0.1; done\nkill -9 "$(cat "$PID_FILE")"\n' >"$tmp/stop/php-fpm"
    chmod +x "$tmp"/bin/* "$tmp"/stop/*

    start() { # <action> [VAR=value...]
        local action="$1"
        shift
        env PATH="$tmp/bin:$PATH" PHP_INI_DIR="$tmp/php" PHP_INI_SCAN_DIR="$tmp/php/conf.d" ENV="$tmp/env" \
            "$@" bash "$script" "$action" 2>&1
    }
    files() { sed '/^; Generated at/d' "$tmp"/php/conf.d/* "$tmp"/php-fpm.d/* 2>/dev/null; }

    for case in 'memory_limit = 256M|write_static_config|PHP_MEMORY_LIMIT=256M' \
        'pm.max_children = 7|write_static_config|PHP_POOL_NAME=app PHP_PM_MAX_CHILDREN=7' \
        'disable_functions = exec,shell_exec,passthru,system,proc_open,popen|write_static_config|PHP_DISABLE_FUNCTIONS=exec,shell_exec,passthru,system,proc_open,popen' \
        'disable_functions = ${PHP_DISABLE_FUNCTIONS}|write_dynamic_config|PHP_DISABLE_FUNCTIONS=exec,shell_exec,passthru,system,proc_open,popen' \
        'listen = 9000|write_static_config|PHP_LISTEN=*:9000' 'listen = 9000|write_dynamic_config|PHP_LISTEN=*:9000' \
        'listen = ${PHP_LISTEN}|write_dynamic_config|PHP_LISTEN=127.0.0.1:9000'; do
        IFS='|' read -r want action vars <<<"$case"
        rm -rf "$tmp/php" "$tmp/php-fpm.d" "$tmp/env"
        # shellcheck disable=SC2086
        start "$action" $vars >/dev/null
        first="$(files)"
        check "php-envvars: the first start writes '$want'" grep -qxF "$want" <<<"$first"
        # shellcheck disable=SC2086
        check "php-envvars: a restart succeeds ($vars, $action)" start "$action" $vars
        check_eq "php-envvars: a restart writes the same files ($vars, $action)" "$first" "$(files)"
    done

    rm -rf "$tmp/php" "$tmp/php-fpm.d"
    start write_static_config PHP_POOL_NAME=app >/dev/null
    first="$(files)"

    (
        env PATH="$tmp/stop:$tmp/bin:$PATH" PHP_INI_DIR="$tmp/php" PHP_INI_SCAN_DIR="$tmp/php/conf.d" PID_FILE="$tmp/pid" \
            PHP_POOL_NAME=app bash "$script" write_static_config >/dev/null 2>&1 &
        echo "$!" >"$tmp/pid"
        wait "$!"
    ) 2>/dev/null
    check_eq "php-envvars: PHP stopped midway leaves the files whole" "$first" "$(files)"
    rm -rf "$tmp"
}

# The start hook, then the config test, with the PHP-FPM of the image
fpm_starts() {
    if ! command -v php-fpm >/dev/null || [ ! -x /usr/local/utils/container-limits ] || [ "$(id -u)" != 0 ]; then
        skip "php: PHP-FPM reads the generated files (run in an image with PHP-FPM)"
        return
    fi

    # One container restarted with other values. The files go where
    # FPM of the image reads them, next to its www.conf
    local tmp pool dynamic pass common="$BASE_DIR/src/php/common/os/rootfs/etc/hooks"
    tmp="$(mktemp -d)"
    mkdir "$tmp/bin"
    ln -s "$BASE_DIR/src/php/common/php/shell-php/php-envvars" "$tmp/bin/php-envvars"
    in_container() { env PATH="$tmp/bin:$PATH" ENV="$tmp/env" "$@" 2>&1; }

    local generated file
    generated="$(in_container php-envvars php_conf) $(in_container php-envvars fpm_conf)"
    for file in $generated; do
        [ ! -e "$file" ] || cp -p "$file" "$tmp/${file##*/}"
    done

    for pool in www app my-pool pool_2; do
        for dynamic in 0 1; do
            for pass in 1 2; do
                in_container PHP_POOL_NAME="$pool" ALLOW_RUNTIME_PHP_ENVVARS="$dynamic" ENABLE_TUNING_FPM=1 \
                    with-env bash "$common/bootstrap/00-php-config" >/dev/null
                check "php-fpm: PHP_POOL_NAME=$pool passes the config test, start $pass (runtime envvars $dynamic)" \
                    in_container PHP_POOL_NAME="$pool" with-env bash "$common/config-test/20-php-fpm"
            done
        done
    done

    for file in $generated; do
        if [ -e "$tmp/${file##*/}" ]; then cp -p "$tmp/${file##*/}" "$file"; else rm -f "$file"; fi
    done
    rm -rf "$tmp"
}

test_fingerprint() {
    source "$BASE_DIR/build/helpers.sh"
    local tmp ctx
    tmp="$(mktemp -d)"
    cp -R "$BASE_DIR/src/php" "$tmp/php"
    ctx="$tmp/php"

    changes() {
        local before after result=
        before="$(get_context_hash "$ctx" "$ctx/base-php/base-php.dockerfile") $(get_context_hash "$ctx" "$ctx/with-nginx/with-nginx.dockerfile")"
        echo "# changed" >> "$ctx/$1"
        after="$(get_context_hash "$ctx" "$ctx/base-php/base-php.dockerfile") $(get_context_hash "$ctx" "$ctx/with-nginx/with-nginx.dockerfile")"
        [ "${before% *}" = "${after% *}" ] || result="base"
        [ "${before#* }" = "${after#* }" ] || result="$result nginx"
        echo "${result# }"
    }
    check_eq "a common fragment changes both images" "base nginx" "$(changes common/php/php-extensions.dockerfile)"
    check_eq "nginx files change the nginx image only" "nginx" "$(changes with-nginx/rootfs/etc/nginx/nginx.conf)"
    check_eq "an nginx fragment changes the nginx image only" "nginx" "$(changes with-nginx/nginx-config.dockerfile)"
    check_eq "apache files change neither image" "" "$(changes with-apache/rootfs/etc/apache2/apache2.conf)"
    check_eq "an image Dockerfile is hashed apart" "" "$(changes with-nginx/with-nginx.dockerfile)"
    check_eq "markdown does not change the hash" "" "$(changes common/NOTES.md)"
    check_eq "a dotfile is part of the hash" "base nginx" "$(changes common/os/rootfs/etc/.hidden)"
    check_eq "Finder metadata does not change the hash" "" "$(changes common/.DS_Store)"
    check_eq "a server-only fragment changes nginx, not base" "nginx" "$(changes common/os/os-s6-overlay.dockerfile)"
    check_eq "the shutdown delay changes nginx, not base" "nginx" "$(changes common/web/web-shutdown-delay.dockerfile)"
    check_eq "an included fragment changes the base image" "base nginx" "$(changes common/php/php-ini-directives.dockerfile)"
    check_eq "a common rootfs file changes both images" "base nginx" "$(changes common/os/rootfs/etc/welcome.txt)"

    local mode
    mode="$(get_context_hash "$ctx" "$ctx/base-php/base-php.dockerfile")"
    chmod +x "$ctx/common/os/rootfs/etc/welcome.txt"
    check_not "a chmod alone changes the hash" \
        [ "$mode" = "$(get_context_hash "$ctx" "$ctx/base-php/base-php.dockerfile")" ]

    fragments() { grep '^INCLUDE ./common/' "$ctx/$1/$1.dockerfile"; }
    check_eq "base-s6 and base-os include the same fragments" "$(fragments base-os)" "$(fragments base-s6)"
    local before
    before="$(get_context_hash "$ctx" "$ctx/base-s6/base-s6.dockerfile")"
    echo "# changed" >> "$ctx/common/os/os-s6-overlay.dockerfile"
    check_not "a fragment of base-os changes base-s6" \
        [ "$before" = "$(get_context_hash "$ctx" "$ctx/base-s6/base-s6.dockerfile")" ]

    mkdir "$tmp/h"
    echo 1 > "$tmp/h/a b"; echo 2 > "$tmp/h/run"; echo 3 > "$tmp/h/secret"; echo 4 > "$tmp/h/z"
    chmod +x "$tmp/h/run"; chmod 000 "$tmp/h/secret"
    per_file() {
        find "$tmp/h" -type f | sort -dbfi | while IFS= read -r f; do
            [ -x "$f" ] && echo "+x $f"
            shasum "$f" 2>/dev/null
        done
    }
    check_eq "one shasum call hashes like one per file" \
        "$(per_file)" "$(find "$tmp/h" -type f | hash_files_and_modes)"
    check_eq "no files give no hash lines" "" "$(printf '' | hash_files_and_modes)"
    unset -f per_file

    rm -rf "$tmp"
    finish
}

test_helpers() {
    source "$BASE_DIR/build/helpers.sh"
    local tmp
    tmp="$(mktemp -d)"

    waited() {
        ( debug-echo() { shift; echo "$*"; }; export -f debug-echo
          TIMEOUT=1 bash "$BASE_DIR/src/php/common/os/rootfs/usr/local/utils/wait-for" "$1" true 2>&1 ) || true
    }
    local listen
    for listen in 9000 0.0.0.0:9000 '[::]:9000' 127.0.0.1:9000; do
        check_eq "wait-for reads $listen as an address" "Timeout waiting for tcp://127.0.0.1:9000." "$(waited "$listen")"
    done
    check_eq "wait-for reads * as FPM binds it, on a local address" "Timeout waiting for tcp://localhost:9000." "$(waited '*:9000')"

    check_eq "parse_json first value" "a" "$(parse_json '[{"n":"a"},{"n":"b"}]' 1 '.[].n')"
    check_eq "parse_json two values" "a b" "$(parse_json '[{"n":"a"},{"n":"b"}]' 2 '.[].n' | join_lines)"
    check_not "parse_json fails without a result" parse_json '[]' 1 '.[].n'

    check_eq "github_env outside Actions" "FOO='a b'" "$(GITHUB_ENV= github_env FOO a b)"
    GITHUB_ENV="$tmp/env" BUILD_ENV_FILE="$tmp/build" github_env FOO a b >/dev/null
    check_eq "github_env writes GITHUB_ENV" "FOO=a b" "$(cat "$tmp/env")"
    check_eq "github_env writes BUILD_ENV_FILE" "FOO=a b" "$(cat "$tmp/build")"

    mkdir "$tmp/d"; echo 1 > "$tmp/d/a"; echo 2 > "$tmp/d/.hidden"; echo 3 > "$tmp/d/n.md"
    check_eq "path_hash lists one file" "1" "$(path_hash "$tmp/d" | wc -l | tr -d ' ')"

    download_file() { echo "$1" > "$2"; }
    HELPER_CACHE_DIR="$tmp/hc" cache_file "http://x/y" y.txt
    check_eq "cache_file puts the file in the cache" "http://x/y" "$(cat "$tmp/hc/y.txt")"

    tag_missing() { ( dockerhub_api() { [ -n "$API_ANSWER" ] && echo "$API_ANSWER"; }; API_ANSWER="$1"; dockerhub_tag_missing library/php 8.6-zts ); }
    check "dockerhub_tag_missing: a 404 answer is missing" tag_missing '{"message":"httperror 404: tag '"'"'8.6-zts'"'"' not found"}'
    check_not "dockerhub_tag_missing: a tag with a digest is not missing" tag_missing '{"name":"8.5-zts","digest":"sha256:abc"}'
    check_not "dockerhub_tag_missing: a rate limit is not missing" tag_missing '{"message":"httperror 429: too many requests"}'
    check_not "dockerhub_tag_missing: no answer is not missing" tag_missing ''

    # docker-squash stub: prints its arguments and, with --parent, the stage on it
    squash_of() {
        bash -c 'source "$1/build/helpers.sh"; shift
            SQUASH_CMD=squash_stub
            squash_stub() { echo "args: $*"; [ "$5" != --parent ] || echo "FROM ${STUB_PARENT-$6} AS squashed-abc"; }
            squash_dockerfile "$@"' _ "$BASE_DIR" "$@" 2>/dev/null
    }

    check_eq "squash_dockerfile: passes the platform and the parent" "args: app -p --platform linux/arm/v7 --parent srv@sha256:f00" \
        "$(squash_of app srv@sha256:f00 linux/arm/v7 | head -1)"
    check_eq "squash_dockerfile: no parent, no --parent" "args: app -p --platform linux/amd64" "$(squash_of app '' linux/amd64)"
    check_not "squash_dockerfile: a squash that is not onto the parent fails" \
        env STUB_PARENT=scratch bash -c "$(declare -f squash_of); squash_of app srv linux/amd64"

    # Registry stub: an index with an arm/v7 and an arm64/v8 manifest, then the layers of each
    shared_of() {
        bash -c 'source "$1/build/helpers.sh"; shift
            image_manifest() {
                case "$1" in
                    srv:8.5|app:8.5@sha256:a) echo "{\"manifests\":[
                        {\"digest\":\"sha256:${1%%[:@]*}7\",\"platform\":{\"os\":\"linux\",\"architecture\":\"arm\",\"variant\":\"v7\"}},
                        {\"digest\":\"sha256:${1%%[:@]*}8\",\"platform\":{\"os\":\"linux\",\"architecture\":\"arm64\",\"variant\":\"v8\"}}]}" ;;
                    srv@sha256:srv7) echo "{\"layers\":[{\"digest\":\"a\"}]}" ;;
                    srv@sha256:srv8) echo "{\"layers\":[{\"digest\":\"b\"}]}" ;;
                    app@sha256:app7) echo "{\"layers\":[{\"digest\":\"a\"},{\"digest\":\"c\"}]}" ;;
                    app@sha256:app8) echo "{\"layers\":[{\"digest\":\"x\"},{\"digest\":\"c\"}]}" ;;
                esac
            }
            check_shared_layers "$@"' _ "$BASE_DIR" "$@" 2>/dev/null
    }
    check "check_shared_layers: the image starts with the parent blobs" shared_of srv:8.5 app:8.5@sha256:a linux/arm/v7
    check_not "check_shared_layers: other blobs fail" shared_of srv:8.5 app:8.5@sha256:a linux/arm64/v8
    check_not "check_shared_layers: a missing platform fails" shared_of srv:8.5 app:8.5@sha256:a linux/amd64

    # Like Docker 29.4: a platform that was not pulled has no layers
    parent_of() {
        bash -c 'source "$1/build/helpers.sh"
            docker() { case "$4:$7" in linux/arm/v7:srv) echo "[1]" ;; linux/arm/v7:app) echo "[1,2]" ;; *) echo null ;; esac; }
            check_parent_layers srv "$2" "$3"' _ "$BASE_DIR" "$@" 2>/dev/null
    }
    check "check_parent_layers: reads the layers of the job platform" parent_of app linux/arm/v7
    check_not "check_parent_layers: another image fails" parent_of srv2 linux/arm/v7
    check_not "check_parent_layers: a platform that was not pulled fails" parent_of app linux/arm64

    plan() { plan_matrix "$1" | jq -r "$2"; }
    check_eq "plan_matrix: amd64 on x64" "ubuntu-26.04||linux-amd64" "$(plan linux/amd64 '.[0] | "\(.runner)|\(.qemu)|\(.slug)"')"
    check_eq "plan_matrix: arm64 on arm" "ubuntu-26.04-arm|" "$(plan linux/amd64,linux/arm64/v8 '.[1] | "\(.runner)|\(.qemu)"')"
    check_eq "plan_matrix: arm/v7 under QEMU" "arm" "$(plan linux/arm/v7 '.[0].qemu')"
    check_eq "plan_matrix: ppc64le under QEMU" "ppc64le" "$(plan linux/ppc64le '.[0].qemu')"
    check_eq "plan_matrix: empty list" "[]" "$(plan_matrix '')"

    local app os version forced=""
    for app in base-os base-s6 cli fpm zts with-apache with-nginx with-f8p with-roadrunner app-laravel; do
        for os in "" alpine ubuntu; do
            for version in "" 8.4 8.6; do
                ! is_security_target "" "$app" "$os" "$version" || forced="$forced $app:$os:$version"
            done
        done
    done
    check_eq "security targets: an empty list forces nothing" "" "$forced"
    check "security targets: a listed image, empty os is debian" is_security_target "cli:debian:8.4" cli "" 8.4
    check "security targets: an entry with a key" is_security_target "a:b:c fpm:alpine:8.5=12ab" fpm alpine 8.5
    check "security targets: a base image has no version" is_security_target "base-os:ubuntu:-=12ab" base-os ubuntu ""
    check_not "security targets: another version" is_security_target "cli:debian:8.4" cli "" 8.5
    check_not "security targets: another os" is_security_target "cli:debian:8.4" cli alpine 8.4
    check_not "security targets: a longer app name" is_security_target "with-nginx:debian:8.4" nginx "" 8.4

    # A config.sh that builds fpm on two platforms, skips cli and fails on zts
    local stub="$tmp/plan-stub" out
    mkdir -p "$stub/build"
    cat >"$stub/build/config.sh" <<'STUB'
#!/usr/bin/env bash
case "$2" in zts) exit 1 ;; cli) skip=1 ;; *) skip=0 ;; esac
{
    echo "SKIP_BUILD=$skip"
    echo "BUILD_PLATFORM=linux/amd64,linux/arm64"
    echo "BUILD_FINGERPRINT=fp-$2-$1"
    echo "BUILD_NAME=shinsenter/php"
    echo "BUILD_TAG=shinsenter/php:$3-$2"
    echo "BUILD_README=$BASE_DIR/src/php/$2/README.md"
    echo "BUILD_DESC=a b"
    echo "UPDATE_README=$([ "$2" = cli ] && echo 1 || echo 0)"
} >>"$BUILD_ENV_FILE"
STUB
    chmod +x "$stub/build/config.sh"

    planned() { BASE_DIR="$stub" plan_images "$tmp/plan-$1" 8.5 "$2" "debian alpine" "$3" >/dev/null 2>&1; }
    rows() { BASE_DIR="$stub" plan_outputs "$tmp/plan-$1" | sed -n 's/^matrix=//p'; }

    planned all "cli fpm" ""
    check_eq "plan: rows only for the images that need a build" "fpm-alpine-8.5 fpm-debian-8.5" \
        "$(rows all | jq -r '[.[].id] | unique | join(" ")')"
    check_eq "plan: one row per platform" "4" "$(rows all | jq length)"
    check_eq "plan: each row knows its platforms" "2|linux-amd64 linux-arm64|fp-fpm-alpine" \
        "$(rows all | jq -r 'map(select(.id == "fpm-alpine-8.5"))[0] | "\(.expected)|\(.slugs)|\(.fingerprint)"')"

    out="$(BASE_DIR="$stub" plan_outputs "$tmp/plan-all")"
    check_eq "plan: the env of each image" "BUILD_TAG=shinsenter/php:8.5-fpm" \
        "$(sed -n 's/^envs=//p' <<<"$out" | jq -r '.["fpm-debian-8.5"]' | grep '^BUILD_TAG=')"
    check_eq "plan: a README record for the image that updates it" "shinsenter/php|src/php/cli/README.md|a b" \
        "$(cat "$tmp/plan-all"/readme/readme-* | sort -u | tr '\t' '|')"

    planned only "cli fpm" " cli "
    check_eq "plan: the apps filter" "skip=1" "$(BASE_DIR="$stub" plan_outputs "$tmp/plan-only" | sed -n 1p)"
    check_not "plan: a failed image fails the plan" planned failed "zts fpm" ""
    check_eq "plan: the other images still build" "4" "$(rows failed | jq length)"

    local data='# comment
apcu 8.4 8.5
sodium 7.1
redis 8.4 8.5 8.6
gd 8.4 8.5 8.6
mbstring 8.6'
    unsupported() { echo "$data" | parse_ipe_unsupported "$1" | join_lines; }
    check_eq "parse_ipe_unsupported 8.6" "apcu sodium" "$(unsupported 8.6)"
    check_eq "parse_ipe_unsupported 8.5" "sodium mbstring" "$(unsupported 8.5)"
    check_eq "parse_ipe_unsupported ignores -rc" "apcu sodium" "$(unsupported 8.6-rc)"
    check_eq "parse_ipe_unsupported unknown version" "" "$(unsupported 9.0)"
    check_eq "parse_ipe_unsupported empty input" "" "$(printf '' | parse_ipe_unsupported 8.6)"

    mkdir -p "$tmp/ipe"
    seed() { echo "$data" > "$tmp/ipe/ipe-supported-extensions"; }
    ipe() { (download_file() { return 1; }; HELPER_CACHE_DIR="$tmp/ipe" "$@" | join_lines); }
    seed
    check_eq "get_ipe_unsupported uses a fresh cache" "apcu sodium" "$(ipe get_ipe_unsupported 8.6)"
    check_eq "get_php_skip_modules keeps the modules of the image" "apcu sodium" "$(ipe get_php_skip_modules 8.6)"
    check_eq "get_php_skip_modules without a column" "" "$(ipe get_php_skip_modules 9.9)"
    touch -t 202001010000 "$tmp/ipe/ipe-supported-extensions"
    check_eq "get_ipe_unsupported ignores a cache older than 2 hours" "" "$(ipe get_ipe_unsupported 8.6)"
    check "a failed IPE list download is an error" bash -c '! "$@"' _ \
        bash -c 'source "$1/build/helpers.sh"; download_file() { return 1; }; HELPER_CACHE_DIR="$2" get_php_skip_modules 8.6' _ "$BASE_DIR" "$tmp/ipe"

    local filter
    filter="$(awk '/^# Skip the modules/{f=1} f{print} f&&/^fi$/{exit}' "$BASE_DIR/src/php/common/php/php-extensions.dockerfile")"
    check "skip filter block found" test -n "$filter"
    skipped() { # <skip list> <loaded modules>: the modules left after the filter
        bash -c 'loaded=" $2 "; php() { [[ "$loaded" == *" $3 "* ]]; }; modules=(apcu mbstring sodium gd); PHP_SKIP_MODULES="$1"; PHP_VERSION=8.6
'"$filter"'
echo "${modules[*]}"' _ "$1" "$2" 2>/dev/null | tail -1
    }
    check_eq "skip filter drops unsupported modules" "sodium gd" "$(skipped 'apcu mbstring sodium' 'sodium')"
    check_eq "skip filter keeps a module PHP has" "mbstring sodium gd" "$(skipped 'apcu mbstring sodium' 'mbstring sodium')"
    check_eq "skip filter without a list changes nothing" "apcu mbstring sodium gd" "$(skipped '' 'sodium')"

    cache_dockerhub_digest() { echo "$*"; }
    get_github_latest_tag() { :; }; cache_middleware_sources() { :; }; cache_apache_source() { :; }
    cache_nginx_source() { :; }; cache_s6_sources() { :; }; cache_wpcli_source() { :; }
    local lookups expected
    lookups="$(HELPER_CACHE_DIR="$tmp/run-inputs" cache_run_inputs 8.5 7.0 2>/dev/null)"
    for expected in "library/php 8.5-cli" "library/php 7.0-zts" "library/alpine latest" "library/ubuntu latest" \
        "dunglas/frankenphp 1-php8.5" "dunglas/frankenphp 1-php8.5-alpine"; do
        check "cache_run_inputs looks up '$expected'" grep -qxF "$expected" <<< "$lookups"
    done
    check_not "cache_run_inputs: no frankenphp image for PHP before 8.2" grep -qF "dunglas/frankenphp 1-php7.0" <<< "$lookups"
    unset -f cache_dockerhub_digest get_github_latest_tag cache_middleware_sources cache_apache_source \
        cache_nginx_source cache_s6_sources cache_wpcli_source
    source "$BASE_DIR/build/helpers.sh"

    fetch_with_cache() {
        echo '<h4>Mainline version</h4><a href="/download/nginx-1.31.8.tar.gz">x</a><h4>Stable version</h4><a href="/download/nginx-1.30.6.tar.gz">x</a><h4>Legacy versions</h4><a href="/download/nginx-1.28.3.tar.gz">'
    }
    check_eq "nginx mainline" "1.31.8" "$(resolve_nginx_version mainline)"
    check_eq "nginx stable" "1.30.6" "$(resolve_nginx_version stable)"
    check_eq "nginx '1.29.0' passes through" 1.29.0 "$(resolve_nginx_version 1.29.0)"
    fetch_with_cache() { echo '<h1>Apache HTTP Server 2.4.71</h1><a href="https://dlcdn.apache.org/httpd/httpd-2.4.71.tar.gz">x</a><a href="x/httpd-2.4.71.tar.bz2">'; }
    check_eq "apache stable" "2.4.71" "$(resolve_apache_version stable)"
    check_eq "apache '2.4.60' passes through" 2.4.60 "$(resolve_apache_version 2.4.60)"
    unset -f fetch_with_cache

    local cache_dir file
    cache_dir="$(mktemp -d)"
    HELPER_CACHE_DIR="$cache_dir"
    resolve_nginx_version() { echo 1.31.8; }
    resolve_apache_version() { echo 2.4.71; }
    get_github_latest_tag() { echo v3.2.1.0; }
    download_file() { echo "$1" >"$2"; }
    fetch_with_cache() { echo "bad  wp-cli.phar"; }

    cache_nginx_source 2>/dev/null; cache_apache_source 2>/dev/null; cache_s6_sources 2>/dev/null
    for file in nginx-1.31.8.tar.gz ngx_brotli.tar.gz httpd-2.4.71.tar.gz \
        s6-v3.2.1.0-s6-overlay-noarch.tar.xz s6-v3.2.1.0-syslogd-overlay-noarch.tar.xz \
        s6-v3.2.1.0-s6-overlay-x86_64.tar.xz s6-v3.2.1.0-s6-overlay-aarch64.tar.xz \
        s6-v3.2.1.0-s6-overlay-noarch.tar.xz.sha256 httpd-2.4.71.tar.gz.sha256; do
        check "cache: $file" [ -f "$cache_dir/$file" ]
    done
    cache_wpcli_source 2>/dev/null
    check_not "cache: wp-cli with a wrong checksum is removed" [ -f "$cache_dir/wp-cli.phar" ]
    download_file() { echo "phar" >"$2"; }
    fetch_with_cache() { echo "$(echo phar | shasum -a 512 | awk '{print $1}')  wp-cli.phar"; }
    cache_wpcli_source 2>/dev/null
    check "cache: wp-cli with a matching checksum is kept" [ -f "$cache_dir/wp-cli.phar" ]
    rm -rf "$cache_dir"
    unset -f fetch_with_cache download_file get_github_latest_tag resolve_nginx_version resolve_apache_version

    local stub="$tmp/stub" url
    source "$BASE_DIR/build/helpers.sh"
    url="http://stub.invalid/$RANDOM$$"
    mkdir "$stub"
    cat >"$stub/curl" <<'EOF'
#!/bin/bash
while [ "$#" -gt 0 ]; do [ "$1" = -o ] && out="$2"; shift; done
read -r status body <"$ANSWERS"
sed -i.bak 1d "$ANSWERS"
echo "$body" >"$out"
printf '%s' "$status"
[ "$status" != 000 ] || exit 7
EOF
    chmod +x "$stub/curl"
    fetch() { PATH="$stub:$PATH" ANSWERS="$tmp/answers" fetch_with_cache "$1" 2>/dev/null; }

    printf '429 slow down\n200 the page\n' >"$tmp/answers"
    check_not "fetch_with_cache: a 429 fails" fetch "$url"
    check_eq "fetch_with_cache: the next call asks again" "the page" "$(fetch "$url")"
    check_eq "fetch_with_cache: a 200 is cached" "the page" "$(fetch "$url")"

    echo '404 httperror 404: not found' >"$tmp/answers"
    check "fetch_with_cache: a 404 is an answer" fetch "$url/404"
    check "dockerhub_tag_missing reads the cached 404" \
        grep -q "httperror 404" <<< "$(fetch "$url/404")"
    printf '500 oops\n000\n' >"$tmp/answers"
    check_not "fetch_with_cache: a 500 fails" fetch "$url/500"
    check_not "fetch_with_cache: a curl failure fails" fetch "$url/000"
    check_eq "fetch_with_cache: neither is cached" "" \
        "$(grep -lxE 'oops' "$HELPER_CACHE_DIR"/*.cache 2>/dev/null)"
    unset -f fetch

    local server
    for server in nginx apache; do
        resolve() { bash -c 'source "$1/build/helpers.sh"; resolve_"$2"_version "$3"' _ "$BASE_DIR" "$server" "$1"; }
        check_not "versions: $server refuses os" resolve os
        check_not "versions: $server refuses an empty value" resolve ""
        check_eq "versions: $server keeps a number" "2.4.1" "$(resolve 2.4.1)"
    done
    unset -f resolve

    for server in nginx apache; do
        check "cache: a failed $server lookup does not stop the build" bash -ec '
            source "$1/build/helpers.sh"
            fetch_with_cache() { return 1; }
            cache_"$2"_source' _ "$BASE_DIR" "$server"
    done

    rm -rf "$tmp"
    finish
}

test_updates() {
    local tmp stub
    tmp="$(mktemp -d)"
    stub="$tmp/bin"
    mkdir -p "$stub"
    trap 'rm -rf "$tmp"' RETURN

    cat > "$stub/gh" <<'EOF'
#!/bin/sh
echo "$*" >> "$GH_LOG"
case "$*" in
    *"--limit 20"*)   echo "$GH_ACTIVE" ;;
    *"--limit 1 "*)   echo "$GH_LAST" ;;
    *"--limit 1000"*) printf '%s\n' $GH_IDS ;;
    *"--limit 100 "*) [ -z "$GH_RUNS" ] || printf '%s\n' "$GH_RUNS" ;;
esac
EOF
    chmod +x "$stub/gh"

    iso_ago() { local t=$(($(date +%s) - $1)); date -u -d "@$t" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -r "$t" +%Y-%m-%dT%H:%M:%SZ; }
    run_updates() {
        local active="$1" last="$2" ids="$3"
        shift 3
        : > "$tmp/log"
        PATH="$stub:$PATH" GH_LOG="$tmp/log" GH_ACTIVE="$active" GH_LAST="$last" GH_IDS="$ids" \
            bash -c 'source "$1"; shift; "$@"' _ "$BASE_DIR/build/check-updates.sh" "$@" >/dev/null 2>&1
        grep -E '^(workflow run|run delete)' "$tmp/log" | join_lines
    }

    check_eq "start: a running build is not started again" "" "$(run_updates 2 '' '' start_build "8.5")"
    check_eq "start: a build that failed an hour ago is not retried" "" "$(run_updates 0 "$(iso_ago 3600)" '' start_build "8.5")"
    check_eq "start: a build that failed 4 hours ago is started" \
        "workflow run build-all.yml --ref main -f php_versions=8.5 8.4" "$(run_updates 0 "$(iso_ago 14400)" '' start_build "8.5 8.4")"
    check_eq "start: no earlier failure starts the build" \
        "workflow run build-all.yml --ref main -f php_versions=8.5" "$(run_updates 0 '' '' start_build "8.5")"

    check_eq "cleanup: deletes each run" "run delete 11 run delete 12" "$(run_updates 0 '' '11 12' cleanup_runs 3)"
    check_eq "cleanup: a bad number deletes nothing" "" "$(run_updates 0 '' '11' cleanup_runs abc)"
    check_not "cleanup: a bad number fails" bash -c 'source "$1"; cleanup_runs abc' _ "$BASE_DIR/build/check-updates.sh"

    local start="workflow run build-all.yml --ref main -f"
    check_eq "start: an empty target list changes nothing" \
        "$start php_versions=8.5" "$(run_updates 0 '' '' start_build "8.5" "")"
    check_eq "start: targets add their version and are passed" \
        "$start php_versions=8.5 8.4 -f apps=cli:debian:8.4=ab fpm:debian:8.4=ab" \
        "$(run_updates 0 '' '' start_build "8.5" "cli:debian:8.4=ab fpm:debian:8.4=ab")"
    check_eq "start: base targets alone do not build every version" \
        "$start php_versions=8.6 -f apps=base-os:ubuntu:-=ab" \
        "$(run_updates 0 '' '' start_build "" "base-os:ubuntu:-=ab")"
    check_eq "start: each key comes first once, before the repeats" "x:a:1=cd y:a:1=ab z:a:1=cd w:a:1=ab" \
        "$(bash -c 'source "$1"; security_order "x:a:1=cd y:a:1=ab z:a:1=cd w:a:1=ab"' _ "$BASE_DIR/build/check-updates.sh")"
    check_eq "start: targets wait for a running build" "" "$(run_updates 1 '' '' start_build "" "cli:debian:8.4=ab")"

    # trivy_report <name> <family> <release> <eosl> [<package>:<status>:<severity>...]
    trivy_report() {
        local name="$1" family="$2" release="$3" eosl="$4" item pkg status severity vulns=""
        shift 4
        for item; do
            IFS=: read -r pkg status severity <<<"$item"
            vulns="$vulns${vulns:+,}{\"PkgName\":\"$pkg\",\"InstalledVersion\":\"1\",\"FixedVersion\":\"2\",\"Status\":\"$status\",\"Severity\":\"$severity\"}"
        done
        printf '{"Metadata":{"OS":{"Family":"%s","Name":"%s","EOSL":%s}},"Results":[{"Class":"os-pkgs","Vulnerabilities":[%s]}]}\n' \
            "$family" "$release" "$eosl" "$vulns" >"$tmp/cve/$name.json"
    }
    upgradable() { local name="$1"; shift; printf '%s\n' "$@" >"$tmp/cve/$name.upgradable"; }
    new_scan() { rm -rf "$tmp/cve"; mkdir -p "$tmp/cve"; }
    # cve_run <earlier runs>: the targets without their keys
    cve_run() {
        PATH="$stub:$PATH" GH_LOG="$tmp/log" GH_RUNS="$1" \
            bash -c 'source "$1"; cve_targets "$2"' _ "$BASE_DIR/build/check-updates.sh" "$tmp/cve" \
            2>"$tmp/notes" >"$tmp/targets"
        sed 's/=.*//' "$tmp/targets" | join_lines
    }
    local cli84="cli:debian:8.4 fpm:debian:8.4 zts:debian:8.4" keyed

    new_scan; trivy_report cli_debian_8.4 debian 13 false
    check_eq "cve: no vulnerability, no target" "" "$(cve_run '')"

    new_scan; trivy_report cli_debian_8.4 debian 13 false a:affected:CRITICAL b:fixed:MEDIUM
    upgradable cli_debian_8.4 a b
    check_eq "cve: only affected or MEDIUM, no target" "" "$(cve_run '')"

    new_scan; trivy_report cli_debian_8.4 debian 11 true a:fixed:CRITICAL
    upgradable cli_debian_8.4 a
    check_eq "cve: end of life distro, no target" "" "$(cve_run '')"

    new_scan; trivy_report cli_debian_8.4 debian 13 false a:fixed:HIGH
    upgradable cli_debian_8.4 other
    check_eq "cve: fix not installable, no target" "" "$(cve_run '')"

    upgradable cli_debian_8.4 a
    check_eq "cve: installable fix targets cli, fpm and zts" "$cli84" "$(cve_run '')"
    keyed="$(sed 's/.*=//' "$tmp/targets" | sort -u | join_lines)"
    check "cve: every target has an 8 character key" grep -qE '^cli:debian:8\.4=[0-9a-f]{8}$' "$tmp/targets"

    check_eq "cve: the same fix 2 days ago, no target" "" \
        "$(cve_run "$(iso_ago 172800) success Build all (security cli:debian:8.4=$keyed fpm:debian:8.4=$keyed)")"
    check_eq "cve: a run name cut inside a target still blocks its fix" "" \
        "$(cve_run "$(iso_ago 172800) success Build all (security cli:debian:8.4=$keyed fpm:deb")"
    check_eq "cve: a running build blocks its fix" "" \
        "$(cve_run "$(iso_ago 3600) running Build all (security $keyed)")"
    check_eq "cve: a failed or cancelled build is tried again" "$cli84" \
        "$(cve_run "$(iso_ago 3600) failure Build all (security $keyed)
$(iso_ago 7200) cancelled Build all (security $keyed)")"
    check_eq "cve: the same fix 2 days ago is still blocked" "" \
        "$(cve_run "$(iso_ago 172800) success Build all (security $keyed)")"
    check "cve: a blocked fix is reported" grep -q 'Still present after a security build' "$tmp/notes"
    check_eq "cve: the same fix 8 days ago is targeted" "$cli84" \
        "$(cve_run "$(iso_ago 691200) success Build all (security $keyed)")"
    check_eq "cve: an older fix does not block a new one" "$cli84" \
        "$(cve_run "$(iso_ago 3600) success Build all (security 00000000)")"

    new_scan; trivy_report cli_debian_8.6 debian 13 false a:fixed:HIGH; upgradable cli_debian_8.6 a
    check_eq "cve: PHP 8.6 has no zts build" "cli:debian:8.6 fpm:debian:8.6" "$(cve_run '')"

    new_scan
    trivy_report cli_debian_8.6 debian 13 false a:fixed:HIGH; upgradable cli_debian_8.6 other
    trivy_report cli_debian_8.5 debian 13 false
    trivy_report cli_debian_8.4 debian 12 false
    trivy_report with-nginx_debian_8.6 debian 13 false nginx:fixed:HIGH; upgradable with-nginx_debian_8.6 nginx
    check_eq "cve: a server finding covers that server on the same release" \
        "with-nginx:debian:8.5 with-nginx:debian:8.6" "$(cve_run '')"

    new_scan
    trivy_report cli_debian_8.4 debian 13 false a:fixed:HIGH; upgradable cli_debian_8.4 a
    trivy_report with-nginx_debian_8.4 debian 13 false a:fixed:HIGH; upgradable with-nginx_debian_8.4 a
    check_eq "cve: a server is not targeted for what cli already has" "$cli84" "$(cve_run '')"

    new_scan
    trivy_report base-os_debian_- debian 13 false a:fixed:HIGH; upgradable base-os_debian_- a
    trivy_report base-os_ubuntu_- ubuntu 26.04 false a:fixed:CRITICAL; upgradable base-os_ubuntu_- a
    trivy_report base-os_alpine_- alpine 3.24.0 false a:fixed:HIGH; upgradable base-os_alpine_- other
    check_eq "cve: base OS images are their own targets" "base-os:debian:- base-os:ubuntu:-" "$(cve_run '')"

    new_scan; echo 'not json' >"$tmp/cve/cli_debian_8.4.json"; upgradable cli_debian_8.4 a
    check_eq "cve: unreadable report, no target" "" "$(cve_run '')"
    check "cve: unreadable report is reported" grep -q 'Failed scan: cli:debian:8.4' "$tmp/notes"

    new_scan; trivy_report cli_debian_8.4 debian 13 false a:fixed:HIGH; upgradable cli_debian_8.4 a
    printf '#!/bin/sh\nexit 1\n' >"$tmp/nogh"; chmod +x "$tmp/nogh"
    check_eq "cve: earlier runs unknown, no target" "" \
        "$(mkdir -p "$tmp/broken" && cp "$tmp/nogh" "$tmp/broken/gh" && PATH="$tmp/broken:$PATH" \
            bash -c 'source "$1"; cve_targets "$2"' _ "$BASE_DIR/build/check-updates.sh" "$tmp/cve" 2>/dev/null | join_lines)"

    finish
}

test_rector() {
    cd "$BASE_DIR" || exit 1
    local dir="$BASE_DIR/src/utilities/rector/rootfs/usr/local/utils"
    local tmp stub project
    tmp="$(mktemp -d)"
    stub="$tmp/bin"
    project="$tmp/app"
    mkdir -p "$stub"
    trap 'rm -rf "$tmp"' RETURN

    cp "$BASE_DIR/src/php/common/os/rootfs/usr/local/utils/is-true" "$stub/is-true"
    cp "$BASE_DIR/src/php/common/os/rootfs/usr/local/utils/has-cmd" "$stub/has-cmd"
    cat > "$stub/rector-helper" <<'STUB'
#!/bin/sh
case "$1" in
    detect) echo "composer.json" ;;
    constraint) [ "${STUB_CONSTRAINT_RC:-1}" = 0 ] && echo "^8.4"; exit "${STUB_CONSTRAINT_RC:-1}" ;;
    bump) echo "{\"require\":{\"php\":\"^$3\"}}" > "$2"; echo "composer.json: require.php is now ^$3" ;;
    config) echo "<?php" > "$3" ;;
    files) [ -z "$STUB_FILES" ] || printf '%s\n' "$STUB_FILES" ;;
    source) [ -z "$STUB_SOURCE" ] && exit 2; echo "$STUB_SOURCE" ;;
    latest) echo "8.6" ;;
    summary) echo "  src/a.php   Stub" ;;
esac
STUB
    cat > "$stub/php" <<'STUB'
#!/bin/sh
case " $* " in
    *" --version "*) echo "Rector 9.9.9" ;;
    *" --dry-run "*) echo "dry run $*"; exit "${STUB_DRY_RC:-2}" ;;
    *) [ -z "$STUB_APPLY_RC" ] || exit "$STUB_APPLY_RC"
       echo "changed" > "$PWD/changed.php"; [ ! -f "$PWD/src/a.php" ] || echo upgraded > "$PWD/src/a.php" ;;
esac
STUB
    chmod +x "$stub"/*

    new_project() {
        rm -rf "$project"
        mkdir -p "$project"
        git -C "$project" init -q
        echo '{}' > "$project/composer.json"
        git -C "$project" add -A
        git -C "$project" -c user.name=t -c user.email=t@t commit -q -m init
    }

    run_rector() {
        rc=0
        out="$(env -i PATH="$stub:/usr/bin:/bin" HOME="$tmp" RECTOR_PROJECT_PATH="$project" "$@" \
            bash "$dir/rector-upgrade" 2>&1)" || rc=$?
    }

    local out rc
    new_project
    run_rector RECTOR_TARGET_PHP=
    check_eq "no target version stops with 1" 1 "$rc"
    run_rector RECTOR_TARGET_PHP=9.0
    check_eq "target above 8.6 stops with 1" 1 "$rc"
    check_eq "a stop leaves the branch alone" "" "$(git -C "$project" branch --list 'migration-to-*')"

    run_rector RECTOR_TARGET_PHP=8.4 STUB_CONSTRAINT_RC=0
    check_eq "project already at the target exits 0" 0 "$rc"
    check_eq "already at the target makes no branch" "" "$(git -C "$project" branch --list 'migration-to-*')"
    run_rector RECTOR_TARGET_PHP=8.4 STUB_CONSTRAINT_RC=0 RECTOR_FORCE=1
    check_eq "RECTOR_FORCE=1 skips the version check" 0 "$rc"
    check_eq "forced run makes the branch" "migration-to-php-8.4" "$(git -C "$project" branch --list 'migration-to-*' | tr -d ' *')"

    new_project
    run_rector RECTOR_TARGET_PHP=8.4
    check_eq "a clean run exits 0" 0 "$rc"
    check_eq "the run is on the new branch" "migration-to-php-8.4" "$(git -C "$project" branch --show-current)"
    check "the diff report is saved" test -f "$project/.rector-report/rector.diff"
    check "the JSON report is saved" test -f "$project/.rector-report/rector.json"
    check "the Rector version is saved" grep -q "9.9.9" "$project/.rector-report/rector-version.txt"
    check "Rector changes are applied" test -f "$project/changed.php"
    check_eq "git shows only the upgrade, not the reports" "$(printf ' M composer.json\n?? changed.php')" "$(git -C "$project" status --porcelain)"
    check "composer.json requires the target" grep -q '\^8.4' "$project/composer.json"
    check "nothing is committed" test "$(git -C "$project" rev-list --count HEAD)" = 1

    run_rector RECTOR_TARGET_PHP=8.4
    check_eq "an existing branch stops with 1" 1 "$rc"

    new_project
    run_rector RECTOR_TARGET_PHP=8.4 RECTOR_UPDATE_COMPOSER=0
    check_eq "RECTOR_UPDATE_COMPOSER=0 leaves composer.json" '{}' "$(cat "$project/composer.json")"

    new_project
    echo junk > "$project/.DS_Store"
    run_rector RECTOR_TARGET_PHP=8.4
    check_eq "an untracked .DS_Store does not count as dirty" 0 "$rc"

    new_project
    echo dirty > "$project/dirty.txt"
    run_rector RECTOR_TARGET_PHP=8.4
    check_eq "a dirty tree stops with 1" 1 "$rc"
    check_eq "a dirty tree makes no branch" "" "$(git -C "$project" branch --list 'migration-to-*')"
    run_rector RECTOR_TARGET_PHP=8.4 RECTOR_ALLOW_DIRTY=1 RECTOR_BRANCH=custom
    check_eq "RECTOR_ALLOW_DIRTY=1 runs on a dirty tree" 0 "$rc"
    check_eq "RECTOR_BRANCH names the branch" custom "$(git -C "$project" branch --show-current)"

    new_project
    mkdir -p "$project/src"
    echo orig > "$project/src/a.php"
    rm -rf "$project"/.git
    run_rector RECTOR_TARGET_PHP=8.4 STUB_FILES=src/a.php
    check_eq "no git repository still exits 0" 0 "$rc"
    check_eq "the file is changed in place" upgraded "$(cat "$project/src/a.php")"
    check_eq "the original is saved" orig "$(cat "$project/.rector-report/backup/files/src/a.php")"
    check "a restore script is saved" test -x "$project/.rector-report/backup/restore"
    check "composer.json requires the target" grep -q '\^8.4' "$project/composer.json"
    check_eq "the original composer.json is saved" '{}' "$(cat "$project/.rector-report/backup/files/composer.json")"
    sh "$project/.rector-report/backup/restore" >/dev/null
    check_eq "restore puts the original back" orig "$(cat "$project/src/a.php")"
    check_eq "restore puts composer.json back" '{}' "$(cat "$project/composer.json")"

    run_rector RECTOR_TARGET_PHP=8.4 STUB_FILES=src/a.php
    check_eq "keep leaves the saved original" orig "$(cat "$project/.rector-report/backup/files/src/a.php")"
    echo second > "$project/src/a.php"
    run_rector RECTOR_TARGET_PHP=8.4 STUB_FILES=src/a.php RECTOR_BACKUP_EXISTING=recreate
    check_eq "recreate saves the working folder again" second "$(cat "$project/.rector-report/backup/files/src/a.php")"
    run_rector RECTOR_TARGET_PHP=8.4 RECTOR_BACKUP_EXISTING=maybe
    check_eq "a wrong RECTOR_BACKUP_EXISTING stops with 1" 1 "$rc"

    echo orig > "$project/src/a.php"
    run_rector RECTOR_TARGET_PHP=8.4
    check_eq "no file list stops with 1" 1 "$rc"
    check_eq "no file list leaves the file alone" orig "$(cat "$project/src/a.php")"

    new_project
    run_rector RECTOR_TARGET_PHP=8.4
    check_not "without rector.php the config is generated" grep -q "Config: $project/rector.php" <<<"$out"
    new_project
    echo '<?php' > "$project/rector.php"
    git -C "$project" add -A
    git -C "$project" -c user.name=t -c user.email=t@t commit -q -m config
    run_rector RECTOR_TARGET_PHP=8.4
    check "rector.php of the project is used" grep -q "Config: $project/rector.php" <<<"$out"

    new_project
    run_rector RECTOR_TARGET_PHP=8.4 STUB_DRY_RC=1
    check_eq "a Rector failure in the dry run stops with 1" 1 "$rc"
    check_eq "a failed dry run makes no branch" "" "$(git -C "$project" branch --list 'migration-to-*')"

    new_project
    run_rector RECTOR_TARGET_PHP=8.4 RECTOR_MODE=preview
    check_eq "preview with changes exits 2" 2 "$rc"
    check_eq "preview makes no branch" "" "$(git -C "$project" branch --list 'migration-to-*')"
    check_eq "preview leaves the code alone" "?? .rector-report/" "$(git -C "$project" status --porcelain)"
    run_rector RECTOR_TARGET_PHP=8.4
    check_eq "apply after a preview is not stopped by the reports" 0 "$rc"

    new_project
    run_rector RECTOR_TARGET_PHP=8.4 RECTOR_MODE=preview STUB_DRY_RC=0 RECTOR_UPDATE_COMPOSER=0
    check_eq "preview without changes exits 0" 0 "$rc"
    run_rector RECTOR_TARGET_PHP=8.4 RECTOR_MODE=later
    check_eq "a wrong RECTOR_MODE stops with 1" 1 "$rc"
    run_rector RECTOR_TARGET_PHP=8.4 RECTOR_SOURCE_PHP=8.4
    check_eq "a source at the target exits 0" 0 "$rc"
    check_eq "a source at the target makes no branch" "" "$(git -C "$project" branch --list 'migration-to-*')"

    new_project
    local base
    base="$(git -C "$project" branch --show-current)"
    run_rector RECTOR_TARGET_PHP=8.4 STUB_APPLY_RC=1
    check_eq "a failed apply stops with 1" 1 "$rc"
    check_eq "a failed apply that changed nothing restores the branch" "$base:" \
        "$(git -C "$project" branch --show-current):$(git -C "$project" branch --list 'migration-to-*')"

    new_project
    run_rector
    check_eq "without a terminal nothing is asked" 1 "$rc"
    check_not "without a terminal nothing is written" test -e "$project/.rector-report"

    if command -v python3 >/dev/null 2>&1; then
        # Types one answer per prompt on a pseudo terminal
        cat > "$tmp/answer-prompts.py" <<'PY'
import os, pty, signal, sys, time
answers = sys.argv[1].split(",")
pid, fd = pty.fork()
if pid == 0:
    # A background job starts with SIGINT ignored, Ctrl-C must reach the script
    signal.signal(signal.SIGINT, signal.SIG_DFL)
    os.execvp(sys.argv[2], sys.argv[2:])
seen = b""
while True:
    try:
        chunk = os.read(fd, 1024)
    except OSError:
        break
    if not chunk:
        break
    seen += chunk
    os.write(1, chunk)
    if answers and seen.endswith(b": "):
        time.sleep(0.2)
        a = answers.pop(0)
        os.write(fd, b"\x03" if a == "INT" else a.encode() + b"\n")
        seen = b""
status = os.waitpid(pid, 0)[1]
sys.exit(os.waitstatus_to_exitcode(status) if status >= 0 else 1)
PY
        ask_rector() {
            local answers="$1"
            shift
            rc=0
            out="$(python3 "$tmp/answer-prompts.py" "$answers" env -i PATH="$stub:/usr/bin:/bin" HOME="$tmp" RECTOR_PROJECT_PATH="$project" "$@" \
                bash "$dir/rector-upgrade" 2>&1)" || rc=$?
        }
        new_project
        ask_rector ",,,n" STUB_SOURCE=7.4
        check_eq "Enter, then no: exit 2" 2 "$rc"
        check "the detected source is offered" grep -qF "PHP your code runs on now [7.4]" <<<"$out"
        check "the newest PHP is offered" grep -qF "PHP to upgrade to [8.6]" <<<"$out"
        check_eq "answering no changes nothing" "?? .rector-report/" "$(git -C "$project" status --porcelain)"
        ask_rector ",8.4,,y" STUB_SOURCE=7.4
        check_eq "preview then yes applies" "migration-to-php-8.4" "$(git -C "$project" branch --show-current)"
        new_project
        ask_rector ",7.4,8.4,2"
        check "without a version in composer.json the source is typed" grep -qF "does not say" <<<"$out"
        check_eq "apply now applies" "migration-to-php-8.4" "$(git -C "$project" branch --show-current)"
        for keys in INT ",INT" ",,INT" ",,,INT"; do
            new_project
            ask_rector "$keys" STUB_SOURCE=7.4
            check_eq "Ctrl-C at prompt '$keys' exits 130" 130 "$rc"
            check_eq "Ctrl-C at prompt '$keys' changes nothing" ":" \
                "$(git -C "$project" branch --list 'migration-to-*'):$(git -C "$project" diff --stat)"
        done
        new_project
        echo dirty > "$project/dirty.txt"
        ask_rector "," STUB_SOURCE=7.4
        check_not "a dirty tree stops before the first question" grep -qF "PHP your code" <<<"$out"
    else
        skip "rector: the prompts (no python3)"
    fi

    if command -v php >/dev/null 2>&1; then
        local helper="$dir/rector-helper" file="$tmp/composer.json"
        check "helper has valid PHP syntax" php -l "$helper"
        constraint() { echo "{\"require\":{\"php\":\"$1\"}}" > "$file"; php "$helper" constraint "$file" "$2" >/dev/null 2>&1; }
        local c rc_want
        for c in '^8.4:8.4:0' '>=8.5:8.4:0' '~8.4.0:8.4:0' '8.4.*:8.4:0' '^8.3:8.4:1' '^7.4 || ^8.0:8.4:1' '>=7.4 <8.0:8.4:1' '>=8.4 || ^8.5:8.4:0' '*:8.4:2' '<9.0:8.4:2'; do
            rc=0
            constraint "${c%%:*}" "$(echo "$c" | cut -d: -f2)" || rc=$?
            rc_want="${c##*:}"
            check_eq "constraint ${c%%:*} for target $(echo "$c" | cut -d: -f2)" "$rc_want" "$rc"
        done
        rc=0
        echo '{}' > "$file"
        php "$helper" constraint "$file" 8.4 >/dev/null 2>&1 || rc=$?
        check_eq "no require.php is unknown" 2 "$rc"
        rm -rf "$tmp/empty"
        mkdir -p "$tmp/empty"
        echo '{"file_diffs":[{"file":"/x/src/a.php"}]}' > "$tmp/r.json"
        check_eq "files lists the changed files relative to the project" "src/a.php" "$(php "$helper" files "$tmp/r.json" "$tmp/none" /x)"
        check_not "an empty folder is not a PHP project" php "$helper" detect "$tmp/empty"
        echo '<?php' > "$tmp/empty/a.php"
        check "a folder with a .php file is a PHP project" php "$helper" detect "$tmp/empty"
        check "the default config has valid PHP syntax" bash -c "php '$helper' config 8.4 '$tmp/c.php' '$tmp/empty' && php -l '$tmp/c.php'"
    else
        skip "rector: rector-helper (no php)"
    fi

    finish
}

# properties: rules that fixed bugs broke, checked on random inputs with stub commands (offline).
#   PROP_SEED=<n> repeats a failed run, PROP_RUNS=<n> sets the cases per property (default 40).
test_properties() {
    cd "$BASE_DIR" || exit 1
    local u=src/php/common/os/rootfs/usr/local/utils runs="${PROP_RUNS:-40}" i n
    local seed="${PROP_SEED:-$RANDOM}" tmp stubs log
    RANDOM=$seed
    echo "properties: seed $seed, $runs cases each"
    tmp="$(mktemp -d)"; stubs="$tmp/bin"; log="$tmp/log"; mkdir -p "$stubs"
    trap 'rm -rf "$tmp"' EXIT

    # SUPERVISOR_PHP_COMMAND words reach the command unchanged: no added or repeated argument (#324, #353)
    local block pool=(php artisan reverb:start --host=0.0.0.0 "a b" x=y 'tcp://r:6379?auth=t' -v) cmd want got
    block="$(sed -n '/^if \[ -n "\$SUPERVISOR_PHP_COMMAND" \]; then$/,/^fi$/p' src/php/common/os/docker-php-entrypoint)"
    check "entrypoint: the command block is found" test -n "$block"
    for ((i = 0; i < runs; i++)); do
        cmd=""; want=""
        for ((n = 0; n <= RANDOM % 5; n++)); do
            local w="${pool[RANDOM % ${#pool[@]}]}"
            want="$want$w"$'\n'
            case "$w" in *" "*) cmd="$cmd \"$w\"" ;; *) cmd="$cmd $w" ;; esac
        done
        got="$(debug-echo() { :; }; SUPERVISOR_PHP_COMMAND="$cmd"; eval "$block"; printf '%s\n' "$@")"
        check_eq "entrypoint: argv of '$cmd' (seed $seed)" "${want%$'\n'}" "$got"
    done

    # A service script waits for its own dependency, never another service's (#363, #230)
    local deps
    deps="$(awk '{
        if (match($0, /s6-service +[^ ]+ +longrun/)) {split(substr($0, RSTART, RLENGTH), a, " +"); cur=a[2]}
        if (match($0, /s6-service +[^ ]+ +depends/)) {split(substr($0, RSTART, RLENGTH), a, " +"); n++; if (a[2] != cur) print FILENAME": "a[2]" in the script of "cur}
    } END {if (!n) print "no depends line found"}' \
        src/php/*.dockerfile src/php/with-*/*.dockerfile)"
    check_eq "s6: service scripts depend on their own service" "" "$deps"

    # Apache and Nginx files that the hooks write sit in a directory the main config loads (#378)
    local dir dirs
    dirs="$(grep -rhoE '>>? */etc/apache2/[a-z-]+/' src/php/with-apache | sed -E 's#.*(/etc/apache2/[a-z-]+/)#\1#' | sort -u)"
    check "apache: hooks write to at least one config directory" test -n "$dirs"
    for dir in $dirs; do
        has "apache: $dir is loaded" src/php/with-apache/rootfs/etc/apache2/apache2.conf "IncludeOptional ${dir}"
    done

    # Image cleanup never deletes the time zone data that TZ needs (#394)
    check_not "cleanup: zoneinfo is not deleted" \
        grep -rhE '^[^#]*(rm|delete|unlink).*zoneinfo' src/php/common/os/rootfs/etc/hooks/cleanup
    check_not "dockerfiles: zoneinfo is not deleted" \
        grep -rhE '^[^#]*(rm|delete|unlink).*zoneinfo' src/php --include='*.dockerfile'

    # Stub commands for the scripts below
    printf '#!/bin/sh\nexit 1\n' >"$stubs/keep-owner"
    printf '#!/bin/sh\necho "install $*" >>"$LOG"\n' >"$stubs/install"
    printf '#!/bin/sh\necho "$*" >>"$LOG"\n' >"$stubs/debug-echo"
    printf '#!/bin/sh\nexit 1\n' >"$stubs/is-true"
    printf '#!/bin/sh\necho /var/www/html\n' >"$stubs/app-path"
    cp "$stubs/app-path" "$stubs/app-root"
    for n in groupadd useradd chown env-default; do printf '#!/bin/sh\nexit 0\n' >"$stubs/$n"; done
    printf '#!/bin/sh\necho "find $*" >>"$LOG"\n' >"$stubs/find"
    printf '#!/bin/sh\n[ "$G_FAIL" = 1 ] && exit 1\nexit 0\n' >"$stubs/groupmod"
    printf '#!/bin/sh\necho "usermod $*" >>"$LOG"\n' >"$stubs/usermod"
    # "id -u" is the caller (root), "id -u <user>" the account under test
    printf '#!/bin/sh\ncase "$1:$#" in -u:1) echo 0 ;; -u:*) echo "$S_UID" ;; -g:*) echo "$S_GID" ;; -Gn:*) echo www-data ;; esac\nexit 0\n' >"$stubs/id"
    printf '#!/bin/sh\necho "$2:x:$S_GID:"\n' >"$stubs/getent"
    chmod +x "$stubs"/*

    # web-mkdir creates only the directories that are missing (#380)
    local made missing d
    for ((i = 0; i < runs; i++)); do
        rm -rf "$tmp/w"; mkdir "$tmp/w"; : >"$log"; made=""; missing=""
        for ((n = 0; n < 4; n++)); do
            d="$tmp/w/d$n"
            if ((RANDOM % 2)); then mkdir "$d"; else missing="$missing $d"; fi
            made="$made $d"
        done
        # shellcheck disable=SC2086
        PATH="$stubs:$PATH" LOG="$log" APP_USER=u APP_GROUP=g bash "$u/web-mkdir" $made >/dev/null 2>&1
        got="$(grep -c '^install' "$log")"
        check_eq "web-mkdir: install runs once per missing directory (seed $seed)" "$(echo $missing | wc -w | tr -d ' ')" "$got"
    done

    # ownership reports a UID change only when the UID changed; a failed groupmod keeps the old GID (#364, #442)
    local s_uid s_gid n_uid n_gid changed
    for ((i = 0; i < runs; i++)); do
        s_uid=$((RANDOM % 2000 + 1)); s_gid=$((RANDOM % 2000 + 1))
        case $((RANDOM % 3)) in
            0) n_uid=$s_uid; n_gid=$((RANDOM % 2000 + 1)) ;;
            1) n_uid=$((RANDOM % 2000 + 1)); n_gid=$s_gid ;;
            *) n_uid=$((RANDOM % 2000 + 1)); n_gid=$((RANDOM % 2000 + 1)) ;;
        esac
        : >"$log"
        PATH="$stubs:$PATH" LOG="$log" S_UID=$s_uid S_GID=$s_gid bash "$u/ownership" g "$n_gid" u "$n_uid" >/dev/null 2>&1
        changed=0; grep -q 'Changed u UID' "$log" && changed=1
        check_eq "ownership: UID $s_uid to $n_uid, GID $s_gid to $n_gid (seed $seed)" "$((n_uid != s_uid))" "$changed"

        : >"$log"
        PATH="$stubs:$PATH" LOG="$log" S_UID=$s_uid S_GID=$s_gid G_FAIL=1 bash "$u/ownership" g "$n_gid" u "$n_uid" >/dev/null 2>&1
        if [ "$n_uid" -ne "$s_uid" ]; then
            check "ownership: failed groupmod keeps GID $s_gid for the user (seed $seed)" grep -q "usermod -u $n_uid -g $s_gid u" "$log"
        fi
    done

    # A UID or GID that is not a number stops the container, no ID that stays walks the disk
    local bad
    for bad in "g abc u 1:APP_GID must be a number, not abc." "g 1 u 1a:APP_UID must be a number, not 1a."; do
        : >"$log"
        PATH="$stubs:$PATH" LOG="$log" S_UID=1 S_GID=1 bash "$u/ownership" ${bad%%:*} >/dev/null 2>&1
        check_eq "ownership: ${bad#*:} (exit code)" "1" "$?"
        check "ownership: ${bad#*:}" grep -qxF -- "-c ${bad#*:}" "$log"
    done

    : >"$log"
    PATH="$stubs:$PATH" LOG="$log" S_UID=33 S_GID=33 bash "$u/ownership" g 33 u 0 >/dev/null 2>&1
    check_not "ownership: no files change when the IDs stay" grep -q '^find' "$log"

    # The cleanup hook removes a package group only when apt takes nothing else with it (#451)
    local safe extra pkgs
    safe="$(sed -n '/^safe() {/,/^}/p' src/php/common/os/rootfs/etc/hooks/cleanup/10-toolchain-leftovers)"
    printf '#!/bin/sh\nfor a; do case "$a" in -*|remove) ;; *) echo "Purg $a [1]" ;; esac; done\nfor e in $EXTRA; do echo "Purg $e [1]"; done\n' >"$stubs/apt-get"
    chmod +x "$stubs/apt-get"
    for ((i = 0; i < runs; i++)); do
        pkgs="p$RANDOM p$RANDOM"; extra=""
        ((RANDOM % 2)) && extra="e$RANDOM"
        got=0; (PATH="$stubs:$PATH"; LOG="$log"; export EXTRA="$extra"; eval "$safe"; safe $pkgs) >/dev/null 2>&1 || got=1
        check_eq "cleanup safe: '$pkgs' with extra '$extra' (seed $seed)" "$([ -n "$extra" ] && echo 1 || echo 0)" "$got"
    done

    finish
}

# Each test runs in its own subshell. A test may set any variable, so the
# status goes to a file opened here
if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    names="${*:-lint backports config ssh defaults fingerprint helpers updates rector download properties php}"
    for name in $names; do
        declare -F "test_$name" >/dev/null || { echo "$NAME: no test named $name" >&2; exit 2; }
    done

    run="$(mktemp -d)"
    trap 'rm -rf "$run"' EXIT
    # Offline: a test that reaches the network or Docker gets an error and fails
    mkdir "$run/offline"
    for cmd in curl wget docker gh; do
        printf '#!/bin/sh\necho "%s $*" >>"$OFFLINE_LOG"\nexit 1\n' "$cmd" >"$run/offline/$cmd"
    done
    chmod +x "$run/offline"/*

    started=$SECONDS
    for name in $names; do
        (
            export PATH="$run/offline:$PATH" OFFLINE_LOG="$run/$name.offline" HELPER_CACHE_DIR="$run/$name.cache"
            NAME="$name"
            "test_$name"
            echo "$? $((SECONDS - started))" >&3
        ) </dev/null >"$run/$name.log" 2>&1 3>"$run/$name.status" &
    done
    wait

    status=0 passed=0 failed=0 failures="" skips=""
    for name in $names; do
        read -r code took <"$run/$name.status" 2>/dev/null || code=1
        echo "== $name (${took:-?}s)"
        cat "$run/$name.log"
        if [ -s "$run/$name.offline" ]; then
            echo "FAIL: $name reached the network or Docker, stub the command in the test:"
            sort -u "$run/$name.offline" | head -n 5 | sed 's/^/    | /'
            code=1
        fi
        [ "$code" = 0 ] || { status=1; failures="$failures $name"; }
        read -r p f < <(sed -n "s/^$name: \([0-9]*\) passed, \([0-9]*\) failed$/\1 \2/p" "$run/$name.log")
        passed=$((passed + ${p:-0})) failed=$((failed + ${f:-0}))
        skips="$skips$(grep '^skip: ' "$run/$name.log")"$'\n'
    done

    echo "== $passed passed, $failed failed in $((SECONDS - started))s${failures:+, failed:$failures}"
    skips="$(printf '%s' "$skips" | sed '/^$/d')"
    if [ -n "$skips" ]; then
        echo "$(wc -l <<<"$skips" | tr -d ' ') parts skipped:"
        sed 's/^skip: /    /' <<<"$skips"
        if grep -q 'no php' <<<"$skips"; then
            echo "    Run them in an image, an older PHP shows more:"
            echo "    docker run --rm --network none -v \"\$PWD\":/repo:ro -w /repo --entrypoint /bin/bash shinsenter/php:8.1-fpm tests/run.sh php"
        fi
    fi
    exit $status
fi
