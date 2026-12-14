# syntax=docker/dockerfile:1
#
# Render image for the video pipeline (ADR-004).
# The Remotion template lives in its own private repo and comes in as the
# named build context "app"; this repo only holds how it is packaged and run.
#
#   docker build --platform linux/arm64 --provenance=false --sbom=false \
#     --build-context app=<path to the template repo> -t render:local render/
#
# Or simply `make image`, which also pushes to ECR and checks the result.
# --provenance=false matters: with attestations Docker pushes an index, and in
# B3 the immutable ECR tag ended up on the 1.5 KB provenance manifest instead
# of the image.
#
# Only code and small brand assets are copied: takes, voice-overs and renders
# never enter the image (they come from and go to S3 on every run).
FROM node:24-bookworm-slim

# Chrome headless shell libraries (Remotion on Linux), ffmpeg for audio
# mastering, AWS CLI to move takes and renders in and out of S3.
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates ffmpeg awscli \
      libnss3 libdbus-1-3 libatk1.0-0 libatk-bridge2.0-0 libcups2 libdrm2 libgbm1 \
      libasound2 libxcomposite1 libxdamage1 libxfixes3 libxrandr2 libxkbcommon0 \
      libpango-1.0-0 libcairo2 fonts-noto-color-emoji \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Dependencies first, so code changes don't reinstall node_modules
COPY --from=app package.json package-lock.json ./
RUN npm ci --no-audit --no-fund

COPY --from=app tsconfig.json remotion.config.ts ./
COPY --from=app src ./src
COPY --from=app scripts ./scripts
COPY --from=app public/brand ./public/brand
COPY --from=app public/audio ./public/audio

# Download Chrome headless shell at build time, not on every render
RUN npx remotion browser ensure

COPY entrypoint.sh /usr/local/bin/render-reel
ENTRYPOINT ["render-reel"]
