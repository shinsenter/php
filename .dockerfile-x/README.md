# Dockerfile-x

Build files for the `shinsenter/dockerfile-x` image, a copy of [devthefuture/dockerfile-x](https://codeberg.org/devthefuture/dockerfile-x). The copy keeps the builds of the other images in this project from failing when the upstream image changes. See the upstream README for the syntax (`INCLUDE`, relative `FROM`).

The image is one layer on `scratch`: static binaries (frontend, `oras`, CLI) and CA certificates, running as UID 1000. It has no shell or package manager, so you cannot `FROM` it to add tools.

## Usage

```Dockerfile
# syntax = shinsenter/dockerfile-x
FROM debian:latest
INCLUDE ./common-instructions.dockerfile
```

`git+` remote includes do not work, because the image has no `git`.

## Layout

| Path | Purpose |
|---|---|
| `upstream/` | Git submodule, pinned to upstream commit `9593d71` (after tag `v1.6.0`) |
| `build.dockerfile` | Builds the frontend, `oras` and the CLI |
| `patches/go-deps`, `patches/yarn-deps` | Go and Node modules raised before building (security fixes) |
| `patches/bump-*.sh` | Apply those lists; a module a tree does not use is skipped |
| `patches/proxy_containers.go` | Methods the raised `buildkit` needs and `upstream/` lacks |
| `build.sh` | Builds and pushes `linux/amd64` and `linux/arm64/v8`, then joins them into the tags |

## Update

1. Move the submodule: `git -C .dockerfile-x/upstream checkout <tag>`, then update `org.opencontainers.image.version` in `build.dockerfile`.
2. For a new `oras`, set `ORAS_VERSION` and `ORAS_COMMIT` (`git ls-remote --tags`, the `^{}` line).
3. Run `.dockerfile-x/build.sh` (ask first), then `docker scout cves shinsenter/dockerfile-x:latest`.
4. Raise `patches/go-deps` or `patches/yarn-deps` to the fix version Scout reports. Do not pin a version no report has shown.

Never edit files inside `upstream/`.

## Known residual risk

- The CLI is packed by `@yao-pkg/pkg` with Node 26, not by the end-of-life `pkg` that upstream uses.
