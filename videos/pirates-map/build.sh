#!/usr/bin/env bash
# Render (1080x1920, 60 fps), then voice -> SFX -> music -> final TikTok encode (5 Mbps 2-pass, -11 LUFS).
set -euo pipefail; cd "$(dirname "$0")"; T=../../video-tools
[ -f public/g1.mp4 ] || bash prep.sh
[ -d node_modules ] || npm install --no-audit --no-fund -q
[ -f public/sr/shots.json ] || python3 $T/sr/upscale_shots.py "$PWD" 406:720:437:0 1296x2304 60
python3 -c "import json;d=json.load(open('public/sr/shots.json'));open('src/sr.ts','w').write('export const SR: Record<number, string> = '+json.dumps({int(k):v['file'] for k,v in d.items()})+';\\n')"
npx remotion render src/index.ts Main out/video_silent.mp4 --muted --concurrency=3 --image-format=png --crf=10 --x264-preset=fast --color-space=bt709 \
  --browser-executable=/opt/pw-browsers/chromium_headless_shell-1243/chrome-headless-shell-linux64/chrome-headless-shell
ffmpeg -nostdin -loglevel error -y -i out/video_silent.mp4 -i public/speech_cut.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 256k -af "volume=0.5,apad" -shortest out/step1_voice.mp4
# SFX — each one tied to something on screen. name@seconds@volume[@max_duration]; voice is at 0.5.
SFX=(
  meme-vine-boom@0@0.3 hook-alert@0@0.22               # hook: map card + red circle on the treasure
  transition-swoosh@0.98@0.23                          # hook → presenter
  transition-swoosh@3.25@0.23 card-pop@3.54@0.22       # → sailing, 🏴‍☠️ "One Piece"
  meme-kaching@5.1@0.6                                 # "كنز" — treasure room
  transition-swoosh@6.25@0.23 card-pop@7.62@0.22       # → island, 🏝️
  transition-swoosh@9.85@0.23                          # → storm
  card-pop@12.26@0.22                                  # 🌪️ "وأعاصير"
  transition-swoosh@13.35@0.23 meme-undertale-yellow@13.9@0.26  # "تطلع لك أشياء" — hidden chest found
  card-pop@17.38@0.22 meme-tindeck@17.38@0.4           # 🤐 "ما ودي أحرق عليكم"
  meme-taco-bell@18.46@0.33 card-pop@18.46@0.25        # map card
  hook-alert@18.68@0.22                                # circle on the map name
  card-pop@20.05@0.25 meme-undertale-yellow@20.07@0.26 # followers card
  transition-swoosh@23.35@0.23                         # → presenter
  card-pop@23.82@0.24 meme-correct@24.07@0.36          # ❤️ + follow
  card-pop@24.77@0.22                                  # 👋
)
bash $T/add-sfx.sh out/step1_voice.mp4 out/step2_sfx.mp4 "${SFX[@]}"
bash $T/add-music.sh out/step2_sfx.mp4 out/step3_music.mp4 0.11
# Final encode: 1080x1920 60 fps CFR, H.264 High@4.2, 5 Mbps 2-pass (best quality at that size), BT.709 TV range, faststart
VF="scale=1080:1920:flags=lanczos:in_range=auto:out_range=tv:out_color_matrix=bt709,format=yuv420p"
X="-c:v libx264 -preset slower -tune animation -b:v 5M -maxrate 7.5M -bufsize 10M -profile:v high -level:v 4.2 -r 60 -g 120 -keyint_min 60 -colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv -tag:v avc1"
ffmpeg -nostdin -loglevel error -y -i out/step3_music.mp4 -vf "$VF" $X -pass 1 -passlogfile out/x264 -an -f mp4 /dev/null
ffmpeg -nostdin -loglevel error -y -i out/step3_music.mp4 -vf "$VF" $X -pass 2 -passlogfile out/x264 \
  -af "loudnorm=I=-10.4:TP=-1:LRA=7" -ar 48000 -ac 2 -c:a aac -b:a 192k -movflags +faststart out/pirates-map.mp4
echo out/pirates-map.mp4
