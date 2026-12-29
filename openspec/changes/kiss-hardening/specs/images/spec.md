## ADDED Requirements

### Requirement: No systemd in Debian images

Debian images SHALL NOT install `systemd` to satisfy the `sysusers` dependency of `cron`.

#### Scenario: Debian release where cron accepts a standalone provider
- **WHEN** an image with cron is built on it
- **THEN** `systemd-standalone-sysusers` is installed and `systemd` is not

### Requirement: Usage docs can be found from the image

Each PHP and application image SHALL carry the label `org.shinsenter.image.llms` with the raw URL of `llms.txt`, and SHALL name that URL in the startup greeting when it keeps the default `welcome.txt`.
`llms.txt` SHALL link the Markdown doc of every published image.

#### Scenario: Inspect a pulled image
- **WHEN** `docker inspect` reads its labels
- **THEN** the URL is there without running a container

### Requirement: Downloads are checked

s6-overlay and Apache archives SHALL be compared with the published SHA-256. A mismatch SHALL fail the build; a missing checksum SHALL only warn.

#### Scenario: Swapped archive
- **WHEN** the archive does not match its checksum
- **THEN** the image build fails

### Requirement: Base fingerprints skip unused fragments

A base Dockerfile SHALL NOT hash a `common/*.dockerfile` it does not include. One that includes none SHALL hash them all.

#### Scenario: Change a server-only fragment
- **WHEN** `common/os-s6-overlay.dockerfile` changes
- **THEN** server and `base-os` images rebuild, `shinsenter/php` does not
