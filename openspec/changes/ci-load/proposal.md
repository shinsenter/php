<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# One plan job per PHP version

## Why

A full `build-all` run listed 1547 jobs, 472 of them skipped and 380 only preparing (run 51769076870). The account runs 20 jobs at once, so `max-parallel` would not help.

Done already: mirrored helper images, push retries, digest errors fail the job, one README job.

## What changes

One job per PHP version runs `config.sh` for all its images and emits only real builds (about 1547 jobs to under 700). Risk medium to high: parent and child order. Tags and fingerprints must stay equal.

Measure a full run first (jobs, wall time, failures). Rejected: one run per version group (a concurrency group keeps one pending run and cancels the rest). Owner decision only: dropping `arm/v7` (47% of heavy build minutes, breaking).
