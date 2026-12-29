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
The default SHALL be no comment. A comment is allowed only for what the code cannot show (a trap, a limit, a non-obvious why): as short as possible, plain English. Wrap it at about 80 columns at sense breaks (after punctuation where possible), never inside a word, a command or a URL. Section labels only where a long file needs them, without a final period. Kept regardless: author and license headers, shebangs, directives, usage lines a script prints, and examples in shipped config files.

#### Scenario: Comment-only change
- **WHEN** only comments are edited
- **THEN** `grep -v '^ *#'` of the file is unchanged

### Requirement: Writing style

Docs and comments SHALL read as written by a person: plain and direct, no filler, hype or leftover agent notes.
In Markdown, full sentences SHALL end with a period. Headings, labels, fragments, the slogan and README line 3 SHALL NOT. A table cell ends with a period only when it holds more than one sentence.

#### Scenario: New README
- **WHEN** a README is written
- **THEN** line 3 is one line without a final period

### Requirement: KNOWN_ISSUES.md

A fixed GitHub issue SHALL be recorded in the same change, under the release that ships it (or `Open`): link, symptom, cause, fix, one or two sentences each.
The cause comes from the issue and its comments, or is "not recorded". No commit hashes, because squash merge changes them.

#### Scenario: Fix a bug from an issue
- **WHEN** the fix is made
- **THEN** its entry is in the same change

### Requirement: Spec changes

A change to behavior or contract (env var, endpoint, fingerprint, backport rule) SHALL start as `openspec/changes/<id>/` with `proposal.md`, `design.md`, `tasks.md` and delta files `specs/<capability>/spec.md`, and be folded into `openspec/specs/` after merge.
Specs hold only rules that matter for behavior and cannot be read from the code.

#### Scenario: Bug fix that keeps behavior
- **WHEN** no contract changes
- **THEN** no change folder is needed

### Requirement: Published docs

Line 3 of each image doc in `src/` (`README.md` in the image folder) SHALL be the one-line description, because `build/config.sh` publishes it to Docker Hub. Links there are absolute.
Every published image doc SHALL be listed in `llms.txt`.

#### Scenario: Add a web app
- **WHEN** `src/webapps/<name>/` is added
- **THEN** its `README.md` has the description on line 3 and a line in `llms.txt`

### Requirement: Release notes

A release SHALL have a short `CHANGELOG.md` entry (only what differs from the previous version, about seven lines) and a GitHub release body in the same shape.

#### Scenario: Prepare a release
- **WHEN** a version is prepared
- **THEN** the body is `## What's Changed` (`* <title> by @<author> in <PR url>` from git history), `## Highlights` (the changelog lines), `**Full Changelog:** <compare URL>`, saved as a draft on `main` and published after the images are built
- **AND** an older release body changes only when the user asks, with the old one kept in `_OUTPUTS/`
