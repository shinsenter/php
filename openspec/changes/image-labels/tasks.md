<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

# Tasks

- [ ] `meta.dockerfile` or the server and app dockerfiles: one `LABEL` per key.
- [ ] `docs/settings.md`: the table above as the contract. Keys are only added, never renamed.
- [ ] `tests/run.sh lint`: every `org.shinsenter.deploy.*` key in a dockerfile is in the table.
- [ ] After an approved build: `docker inspect` shows the keys, and each command runs.
