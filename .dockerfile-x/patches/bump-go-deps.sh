#!/bin/sh
################################################################################
#     Part of shinsenter/php: https://code.shin.company/php
#     Copyright (c) Mai Nhut Tan <shin@shin.company>
#     SPDX-License-Identifier: GPL-3.0-or-later
#     If you reuse it, keep this notice and credit the project.
################################################################################

# Raises vulnerable Go modules listed in patches/go-deps.
# Run in a Go module root.
set -eu

GOFLAGS=-mod=mod
export GOFLAGS

while read -r dep; do
    case "$dep" in ''|'#'*) continue ;; esac
    if go list -m "${dep%@*}" >/dev/null 2>&1; then
        echo "bump $dep"
        go get "$dep"
    fi
done < "$(dirname "$0")/go-deps"

go mod tidy
[ ! -d vendor ] || go mod vendor
