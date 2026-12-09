# ADR-004: Render image on ARM64, template in its own private repo

**Status:** accepted · **Date:** 2026-12-07 · **Validated:** 2026-12-09

## Context

The render step of the video pipeline is a Remotion project: a template (`ReelMarca`), brand assets, and a script that renders with headless Chrome and masters the audio with ffmpeg (-14 LUFS). Each reel's inputs are large: one reel folder is ~465 MB, mostly the camera take.

Two questions: where the template's code lives, and which CPU architecture the image targets.

## Decision

**Two repositories.** The template stays in its own **private** repo (it is a business asset: brand, scripts, voice-over texts). This public repo holds only how it is packaged and run: `render/Dockerfile`, `render/entrypoint.sh` and the infrastructure. The Dockerfile pulls the template in as a named build context (`--build-context app=…`) and copies only code and small brand assets. There is one copy of the template, so every render uses the latest version.

**Media never enters git or the image.** Takes go to the uploads bucket; the container downloads one reel folder, renders it and uploads the MP4 to the renders bucket.

**ARM64 (Graviton).** The image is built for `linux/arm64`: it builds natively on an Apple Silicon Mac, and Fargate on ARM costs about 20 % less than x86 for the same vCPU and memory.

## Consequences

- Building the image needs both repos checked out. CI will need read access to the private template repo (a deploy key or a GitHub App token) when `image.yml` arrives.
- No `--shm-size` locally, because Fargate does not support changing `/dev/shm`. The local test runs under the same constraint as the cloud.
- The image is 2.39 GB (Node, Chrome headless shell, ffmpeg, AWS CLI, node_modules). In ECR that is ~0.24 $/month and adds pull time to every Fargate start; slimming it (multi-stage build, pruning dev dependencies) is a candidate for a later week.

## Validation (2026-12-09)

First render inside the container, on the Mac (Docker with 10 CPUs, 8 GB, no `--shm-size`), reel `facturas` (26 s of video):

| Measure | Result |
| --- | --- |
| Total time, `docker run` start to finish | **65 s** |
| Output | 9.2 MB MP4 |
| Audio mastering | -13.9 LUFS integrated, -2.5 dBFS peak (target -14 LUFS / -1.5 dBTP) |

Chrome headless shell and ffmpeg work on Linux ARM64 without changes to the template. Fargate will have 4 vCPU instead of 10, so expect a longer render there; B4 measures it.
