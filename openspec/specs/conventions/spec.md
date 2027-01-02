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

Writing and change rules, beyond those in `AGENTS.md`.

## Requirements

### Requirement: Comments

Section labels have no final period. Author and license headers, shebangs, directives, printed usage lines and examples in shipped config are always kept.

#### Scenario: Comment-only change
- **WHEN** only comments are edited
- **THEN** `grep -v '^ *#'` of the file is unchanged

### Requirement: Published docs

Line 3 of each image `README.md` in `src/` SHALL be the one-line description that `build/config.sh` publishes to Docker Hub: `<emoji> (PHP) <caption>.`, under 90 characters. Links in these READMEs SHALL be absolute, and web server and app READMEs SHALL link back to `shinsenter/php`.
Docker Hub shows every source newline as a line break, so a paragraph and a group of badges SHALL each be one source line.
Every image doc SHALL be listed in `llms.txt`. Each image README SHALL have a "Related images" block near its end, of at most five links, built from `build/related.txt`.

### Requirement: KNOWN_ISSUES.md

An entry goes under the release that ships the fix (or `Open`): link, symptom, cause, fix, one or two sentences each. The cause comes from the issue, or is "not recorded". No commit hashes: squash merge changes them.

### Requirement: Changes

A change to behavior or contract (variable, endpoint, path, fingerprint, backport rule) SHALL start as `openspec/changes/<id>/proposal.md` (plus `design.md`, `tasks.md` when needed). When it ships, fold its rules into `openspec/specs/` and delete the folder in the same change; git keeps the history. A bug fix that keeps behavior needs no folder.

### Requirement: Release notes

A release SHALL have a short `CHANGELOG.md` entry (only what differs from the previous version) and a GitHub body: `## What's Changed` (`* <title> by @<author> in <PR url>`), `## Highlights` (the changelog lines), `**Full Changelog:** <compare URL>`. Save it as a draft on `main` and publish after the images are built.
An older release body changes only when the user asks; keep the old one in `_OUTPUTS/`.
