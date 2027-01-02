#!/usr/bin/env bash
################################################################################
#     Part of shinsenter/php: https://code.shin.company/php
#     Copyright (c) Mai Nhut Tan <shin@shin.company>
#     SPDX-License-Identifier: GPL-3.0-or-later
#     If you reuse it, keep this notice and credit the project.
################################################################################

# actionlint and zizmor on the workflows, needs Docker

BASE_DIR="$(git rev-parse --show-toplevel)"
status=0

echo "== actionlint"
docker run --rm -v "$BASE_DIR":/repo:ro -w /repo rhysd/actionlint:latest -color || status=1

echo "== zizmor"
docker run --rm -v "$BASE_DIR":/repo:ro -w /repo ghcr.io/zizmorcore/zizmor:latest --no-progress --min-severity medium .github || status=1

exit $status
