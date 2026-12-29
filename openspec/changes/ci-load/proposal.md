<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################

# Lighter `build-all` runs

## Evidence (`gh`, shinsenter/php)

| Run | Jobs listed | Ran | Builds | Prepare | Readme | Build minutes | Wall |
|---|---|---|---|---|---|---|---|
| 51769076870 (full) | 1547 | 1075 | 620 | 380 | 72 | 897 | 59 min |
| 51728866971 (partial list: 709) | 709 | 552 | 390 | 148 | 12 | 2120 | 2 h 49 |
| 52479038831 (nothing to build) | 233 | 81 | 0 | 76 | 2 | 0 | 2 min |

- Peak parallel jobs is 20 in every run: the account limit. In the heavy runs half the jobs waited 4 to 9 minutes, 10% over 21 to 54.
- `linux/arm/v7` (QEMU) took 990 of 2120 build minutes (47%) in the heavy run.
- The one failure in these runs: `502 Bad Gateway` from Docker Hub while pulling `docker/buildkit-syft-scanner`.
- No registry 429 or 503 was found in the logs sampled (about 60 of 620 jobs). The reported 429/503 and the slow run page are probably the GitHub page rendering 1000+ jobs; not verified.
- Risk, not observed: `download-digests` calls the Actions API from every build job (`GITHUB_TOKEN`: 1000 requests an hour) and hides errors. A refused call would look like "digest not ready" and the tags would never be published. All 218 images of run 51769076870 did publish.

## Options, by gain over risk

| # | Change | Gain | Risk | Publish behaviour |
|---|---|---|---|---|
| 1 | Pull helper images from mirrors: `buildkit`, syft scanner, `registry:2`, `busybox` and binfmt from `mirror.gcr.io` (`public.ecr.aws` fails anonymous pulls with `Data limit exceeded`) | removes the failure seen | low | none |
| 2 | Retry the push steps once, and `imagetools create` / `cosign sign` three times with backoff | fewer red runs | low | none |
| 3 | `download-digests`: print the API error and retry; fail the job on 403/429 | no silent unpublished tags | low | a throttled run turns red instead of green |
| 4 | One README job at the end instead of 72 | about 70 fewer jobs, fewer Docker Hub API calls | low | README updates after the builds |
| 5 | One plan job per PHP version that runs `config.sh` for all images and emits only real builds | 380 prepare and 472 skipped jobs go: about 1547 to under 700 | medium to high: parent/child order | none if tags and fingerprints stay equal |
| 6 | Full runs dispatched as one run per version group | each page a few hundred jobs | medium: a concurrency group keeps only one pending run, the rest are cancelled; base images must finish first | tags appear run by run |
| 7 | Stop `arm/v7` for some images | up to 47% of heavy build time | breaking for users | owner decision, not proposed |

`max-parallel` would not help: the limit is already 20.

## Implement

1, 2, 3, 4 now. Then measure one full run (jobs, wall time, failures) before deciding on 5. Not 6 or 7.
