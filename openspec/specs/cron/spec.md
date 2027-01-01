<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Cron

## Purpose

Run-time contract of `ENABLE_CRONTAB=1`. Debian cron and BusyBox `crond` differ in environment, output and mail, and every job runs through `cron-shell` to hide that. Usage is in `docs/extending.md`.

## Requirements

### Requirement: Same jobs on Debian and Alpine

A job SHALL get the same `HOME` (`CRONTAB_HOME`, else `APP_PATH`), `SHELL` (`CRONTAB_SHELL`, default bash), `TZ` (`CRONTAB_TZ`) and working directory on both OS.
Job output SHALL go to the container log, never be dropped or mailed by the cron daemon.

#### Scenario: Job prints a line
- **WHEN** a job runs `echo hi` on Debian
- **THEN** `docker logs` shows `hi`, as on Alpine

### Requirement: Mail

With `CRONTAB_MAILTO` set, a job that prints output SHALL send one mail to that address, through the same SMTP settings as PHP `mail()`. `/usr/sbin/sendmail` SHALL be that wrapper, so other callers of the usual path use the same settings.

#### Scenario: Silent job
- **WHEN** `CRONTAB_MAILTO` is set and a job prints nothing
- **THEN** no mail is sent
