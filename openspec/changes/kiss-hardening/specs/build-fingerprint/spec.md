## ADDED Requirements

### Requirement: Narrow context hash

An image that is not a server SHALL leave out of its fingerprint each `common/*.dockerfile` it does not `INCLUDE`.

#### Scenario: Change the shutdown delay fragment
- **WHEN** `common/web-shutdown-delay.dockerfile` changes
- **THEN** server images get a new fingerprint and PHP images keep theirs

### Requirement: Verified archives

The s6-overlay and Apache archives SHALL match their published SHA-256 before they are unpacked.

#### Scenario: Checksum mismatch
- **WHEN** an archive does not match
- **THEN** the build fails
