<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# KISS hardening: smaller, safer, fewer rebuilds

## Why

The images already work and are squashed. What is left is a small set of real waste:

- Debian images ship `systemd` (about 20 MB installed) only because `cron` accepts it as its `sysusers` provider.
- A change to a fragment that PHP images do not include still rebuilds every PHP image, then every server and app.
- s6-overlay and Apache archives are built into the images without a checksum check.
- Someone who only pulls an image has no machine-readable pointer to the usage docs.

## Scope

In: the four items above. No new image, tag, variable, port, path or extension. No behavior change at run time.
Out: everything under "Rejected / needs owner decision" in `design.md`.

## Impact

Every image is rebuilt once, because the build files change. Ship all tasks together so this happens only once.
