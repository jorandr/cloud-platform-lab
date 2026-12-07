#!/usr/bin/env bash
# Renders one reel:  render-reel <carpeta>
#
# Cloud (UPLOADS_BUCKET / RENDERS_BUCKET set, credentials from the ECS task role):
#   s3://$UPLOADS_BUCKET/<carpeta>/  →  render  →  s3://$RENDERS_BUCKET/<carpeta>.mp4
# Local (no buckets): mount the takes at /app/public/reels/<carpeta> and an
#   output folder at /app/Renders.
set -euo pipefail

carpeta="${1:?Uso: render-reel <carpeta>}"
cd /app
inicio=$(date +%s)

if [[ -n "${UPLOADS_BUCKET:-}" ]]; then
  echo "render-reel: bajando s3://${UPLOADS_BUCKET}/${carpeta}/"
  aws s3 sync "s3://${UPLOADS_BUCKET}/${carpeta}/" "public/reels/${carpeta}/" --only-show-errors
fi

node --disable-warning=MODULE_TYPELESS_PACKAGE_JSON scripts/reel/render.mts "$carpeta"

if [[ -n "${RENDERS_BUCKET:-}" ]]; then
  aws s3 cp "Renders/${carpeta}.mp4" "s3://${RENDERS_BUCKET}/${carpeta}.mp4" --only-show-errors
  echo "render-reel: subido a s3://${RENDERS_BUCKET}/${carpeta}.mp4"
fi

echo "render-reel: ${carpeta} listo en $(( $(date +%s) - inicio )) s"
