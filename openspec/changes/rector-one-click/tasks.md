<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

# Tasks

- [x] `rector-upgrade`: git and report files owned by the project owner. Check with a project owned by another uid in a volume.
- [x] `rector-upgrade`: `RECTOR_MODE` and `--preview` / `--apply`. Preview stops after the two reports, before the branch, backup and apply. Exit 2 when files or `composer.json` would change.
- [x] `rector-upgrade`: on a Rector failure, restore the branch when nothing changed and exit 1.
- [x] `rector-upgrade`: print the summary from `rector.json`.
- [x] `rector-upgrade`: move the branch creation after the dry run, then add the questions, `RECTOR_SOURCE_PHP` and the Ctrl-C trap.
- [x] `rector-helper config`: `RECTOR_SETS`. An unknown name is an error.
- [x] `src/utilities/rector/README.md`: the variables, exit codes and the `composer install` note.
- [x] `tests/run.sh rector`: cases for preview, failed run, `RECTOR_SETS` and no terminal.
- [x] Overlay of the local image, then upgrade a sample with git, without git, in preview and by answering the questions.
