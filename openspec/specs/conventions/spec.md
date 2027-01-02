<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Conventions

## Purpose

Writing rules that the code cannot show.

## Requirements

### Requirement: Comments and formatting

Files SHALL match their neighbours: 4 spaces in Dockerfiles and shell, 2 in YAML, one command per `RUN` line chained with `&&`.
Default is no comment. Write one only for what the code cannot show (a trap, a limit, a why), short, plain English, wrapped near 80 columns at sense breaks, never inside a word, command or URL. Section labels only in long files, no final period. Always kept: author and license headers, shebangs, directives, printed usage lines, examples in shipped config.

#### Scenario: Comment-only change
- **WHEN** only comments are edited
- **THEN** `grep -v '^ *#'` of the file is unchanged

### Requirement: Writing style

Docs and comments SHALL read as written by a person: plain and direct.
Markdown: full sentences end with a period; headings, labels, fragments, the slogan and README line 3 do not; a table cell only when it holds more than one sentence.

### Requirement: Published docs

Line 3 of each image `README.md` in `src/` SHALL be the one-line description (`build/config.sh` publishes it to Docker Hub), with absolute links. Every image doc SHALL be listed in `llms.txt`. Each image README SHALL have a "Related images" block near its end, of at most five links, built from `build/related.txt`; `tests/run.sh lint` fails on a difference.

### Requirement: KNOWN_ISSUES.md

A fixed GitHub issue SHALL be recorded in the same change, under the release that ships it (or `Open`): link, symptom, cause, fix, one or two sentences each. The cause comes from the issue, or is "not recorded". No commit hashes: squash merge changes them.

### Requirement: Changes

A change to behavior or contract (variable, endpoint, path, fingerprint, backport rule) SHALL start as `openspec/changes/<id>/proposal.md` (plus `design.md`, `tasks.md` when needed). When it ships, fold its rules into `openspec/specs/` and delete the folder in the same change; git keeps the history. A bug fix that keeps behavior needs no folder.
Specs hold only rules that matter for behavior and cannot be read from the code.

### Requirement: Release notes

A release SHALL have a short `CHANGELOG.md` entry (only what differs from the previous version) and a GitHub body: `## What's Changed` (`* <title> by @<author> in <PR url>`), `## Highlights` (the changelog lines), `**Full Changelog:** <compare URL>`. Save it as a draft on `main` and publish after the images are built.
An older release body changes only when the user asks; keep the old one in `_OUTPUTS/`.
