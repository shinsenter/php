# build

Host-side scripts that decide what to build, plan it, slim the images and watch for updates. The Dockerfiles are in `src/`.

## Files

| File | What it does |
|---|---|
| `config.sh` | Turns `<os> <app> <php-version> [server]` into the build variables: tags, platforms, context, parent image and fingerprint |
| `versions.sh` | PHP version lists, maintained and outdated |
| `helpers.sh` | Shared shell functions: lookups, downloads, squash, build plan, hashes |
| `check-updates.sh` | Finds stale images and CVE fixes, starts builds and deletes old runs for the Watch updates workflow |
| `scan-images.sh` | Scans a list of images with Trivy and one shared database. It only reports |
| `related.txt` | "Related images" links of the Docker Hub pages, checked by `tests/run.sh lint` |
| `docker-squash/` | Submodule of [docker-squash](https://github.com/shinsenter/docker-squash), which slims the images |
| `.secrets.example` | Template for `.secrets`, which git ignores |

## How a build fits together

1. `config.sh` reads `versions.sh` and `helpers.sh`, then works out the variables for one image. It marks the image to skip when the published one has the same fingerprint, unless the build is forced.
2. In CI, `build-all.yml` picks the PHP versions and apps. The plan jobs run `config.sh` for each image through `plan_images` in `helpers.sh`.
3. The build jobs build each platform and squash it. A server or app keeps the layers of its parent and adds one on top.
4. The images are published, and `build-all.yml` runs `scan-images.sh` once for the whole run.

The rules for the fingerprint and the workflows are in the [build-fingerprint spec](../openspec/specs/build-fingerprint/spec.md).

## Try it locally

Print the variables of an image without building it. This looks up Docker Hub and GitHub.

```bash
GITHUB_ENV= build/config.sh '' with-nginx 8.4
```

Build it with Docker:

```bash
git submodule update --init build/docker-squash
tests/build-test.sh '' with-nginx 8.4
```

An empty `<os>` is Debian. See [Build and test](../AGENTS.md#build-and-test) for the options.
