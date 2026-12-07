# ADR-004: Render image on ARM64, template in its own private repo

**Status:** proposed (pending the first local render) · **Date:** 2026-12-07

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
- To be confirmed by the first local render: Chrome headless shell and ffmpeg behave the same on Linux ARM64 as on macOS, and render time versus the Mac.
