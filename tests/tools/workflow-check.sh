#!/usr/bin/env bash
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
# actionlint and zizmor on the workflows, needs Docker

BASE_DIR="$(git rev-parse --show-toplevel)"
status=0

echo "== actionlint"
docker run --rm -v "$BASE_DIR":/repo:ro -w /repo rhysd/actionlint:latest -color || status=1

echo "== zizmor"
docker run --rm -v "$BASE_DIR":/repo:ro -w /repo ghcr.io/zizmorcore/zizmor:latest --no-progress --min-severity medium .github || status=1

exit $status
