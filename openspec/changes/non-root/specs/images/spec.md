<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

## ADDED Requirements

### Requirement: Non-root containers

Images SHALL start as any UID that belongs to group 0, and SHALL behave as before when started as root.

#### Scenario: Unknown UID

- **WHEN** a web image starts with `--user 123456:0`
- **THEN** it serves requests on 80, 443 and the health port

#### Scenario: No group 0

- **WHEN** a container starts as a UID without group 0
- **THEN** it stops with a message that says how to add the group

### Requirement: No privilege escalation helper

No setuid program added by the project SHALL let a non-root user become root.

#### Scenario: su-exec

- **WHEN** `www-data` asks `su-exec` for another user
- **THEN** the command fails
