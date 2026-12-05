#!/usr/bin/env bash
# Vertical (non-upscaled) gameplay clips public/r1..r5.mp4 — fallback for shots without an AI-upscaled version.
set -euo pipefail; cd "$(dirname "$0")"
for i in 1 2 3 4 5 6 7; do
  ffmpeg -nostdin -loglevel error -y -i source/r$i.mp4 -an \
    -vf "crop=456:810:312:0,scale=1080:1920:flags=lanczos,fps=30,format=yuv420p" -c:v libx264 -preset veryfast -crf 18 -g 15 public/r$i.mp4
done
