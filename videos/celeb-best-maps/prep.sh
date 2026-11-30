#!/usr/bin/env bash
# Vertical (non-upscaled) clips in public/: gameplay r1..r7 (fallback for dark shots) + a quick presenter placeholder.
set -euo pipefail; cd "$(dirname "$0")"
for i in 1 2 3 4 5 6 7; do
  ffmpeg -nostdin -loglevel error -y -i source/r$i.mp4 -an \
    -vf "crop=456:810:312:0,scale=1080:1920:flags=lanczos,fps=30,format=yuv420p" -c:v libx264 -preset veryfast -crf 18 -g 15 public/r$i.mp4
done
[ -f public/presenter_60.mp4 ] || ffmpeg -nostdin -loglevel error -y -ss 1 -t 12.15 -i source/main.mp4 -an \
  -vf "crop=280:498:400:0,scale=1296:2304:flags=lanczos,fps=60,format=yuv420p" -c:v libx264 -preset veryfast -crf 16 public/presenter_60.mp4
