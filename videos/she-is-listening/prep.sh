#!/usr/bin/env bash
# Vertical (non-upscaled) gameplay clips public/g1.mp4, g2.mp4 — fallback for shots without an AI-upscaled version (dark/blurred ones).
set -euo pipefail; cd "$(dirname "$0")"
for i in 1 2; do
  ffmpeg -nostdin -loglevel error -y -i source/g$i.mp4 -an \
    -vf "crop=456:810:312:0,scale=1080:1920:flags=lanczos,fps=30,format=yuv420p" -c:v libx264 -preset veryfast -crf 18 -g 15 public/g$i.mp4
done
