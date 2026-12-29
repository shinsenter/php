#!/usr/bin/env bash
# maintained: rebuilt when any input changes.
# outdated: only when its official PHP image changes
#
#

MAINTAINED_PHP_VERSIONS=(8.6 8.5 8.4 8.3 8.2)
OUTDATED_PHP_VERSIONS=(8.1 8.0 7.4 7.3 7.2 7.1 7.0 5.6)
ALL_PHP_VERSIONS=("${MAINTAINED_PHP_VERSIONS[@]}" "${OUTDATED_PHP_VERSIONS[@]}")

is_outdated_php() {
    local item
    for item in "${OUTDATED_PHP_VERSIONS[@]}"; do
        [ "$item" = "$1" ] && return 0
    done
    return 1
}

# Alpine images exist only from PHP 7.1
has_alpine_php() {
    ! verlt "$1" "7.1"
}

select_php_versions() {
    local requested="${1//,/ }" item version found
    local selected=()

    if [ -z "${requested// /}" ]; then
        selected=("${ALL_PHP_VERSIONS[@]}")
    else
        for item in $requested; do
            found=
            for version in "${ALL_PHP_VERSIONS[@]}"; do
                if [ "$version" = "$item" ] || [ "${version%-rc}" = "$item" ]; then
                    selected+=("$version")
                    found=1
                fi
            done
            if [ -z "$found" ]; then
                echo "Unknown PHP version: $item" >&2
                return 1
            fi
        done
    fi

    for version in "${OUTDATED_PHP_VERSIONS[@]}" "${MAINTAINED_PHP_VERSIONS[@]}"; do
        for item in "${selected[@]}"; do
            if [ "$item" = "$version" ]; then
                echo "$version"
                break
            fi
        done
    done
}
