<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Testing

## Purpose

How the offline tests guard rules that fixed bugs broke.

## Requirements

### Requirement: Property tests

A fixed bug whose rule holds for a range of inputs SHALL be guarded in `test_properties` of `tests/run.sh`: the real script or a block cut from it runs on random inputs, with the system commands it calls replaced by stubs on `PATH`.
Each property names its issue, and a check SHALL fail when the code it cuts out or scans is no longer found.

#### Scenario: The script changes
- **WHEN** a property fails after a script change
- **THEN** a stub that no longer matches what the script calls is updated, the rule stays, and a broken rule is fixed in the script
