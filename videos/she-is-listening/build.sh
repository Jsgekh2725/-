#!/usr/bin/env bash
# Render (60 fps), then add voice -> SFX -> music -> final TikTok encode (-11 LUFS).
set -euo pipefail; cd "$(dirname "$0")"; T=../../video-tools
[ -f public/g2.mp4 ] || bash prep.sh
[ -d node_modules ] || npm install --no-audit --no-fund -q
# AI upscale (+ motion interpolation to 60 fps) of the gameplay shots; cached in public/sr — delete it after changing SHOTS
[ -f public/sr/shots.json ] || python3 $T/sr/upscale_shots.py "$PWD" 456:810:312:0 1296x2304 60
python3 -c "import json;d=json.load(open('public/sr/shots.json'));open('src/sr.ts','w').write('export const SR: Record<number, string> = '+json.dumps({int(k):v['file'] for k,v in d.items()})+';\\n')"
npx remotion render src/index.ts Main out/video_silent.mp4 --muted --concurrency=3 --image-format=png --crf=10 --x264-preset=fast --color-space=bt709 \
  --browser-executable=/opt/pw-browsers/chromium_headless_shell-1243/chrome-headless-shell-linux64/chrome-headless-shell
ffmpeg -nostdin -loglevel error -y -i out/video_silent.mp4 -i public/speech_cut.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 256k -af "volume=0.5,apad" -shortest out/step1_voice.mp4
# SFX timeline: name@seconds@volume[@max_duration]. Voice is at 0.5: meme hits ≈ voice level, transitions ~3 dB under, pops ~7 dB under.
SFX=(
  meme-vine-boom@0@0.3 hook-sting-horror@0@0.35 card-pop@0.03@0.25   # hook: map card + red circle on the mother
  transition-swoosh@0.9@0.23                                          # hook → "في هذا الماب"
  transition-swoosh@3.9@0.23                                          # map card → gameplay
  transition-swoosh@5.15@0.23 meme-undertale-yellow@5.29@0.24         # kitchen — "أكل"
  transition-swoosh@7.2@0.23 card-pop@7.59@0.22                       # stairs — 🤫 "لا تصحّون"
  meme-violin-screech@9.8@0.5@1.3 meme-vine-boom@10.15@0.35           # "هذا اللي يصير" — father jump scare
  outro-sting-horror@10.9@0.28                                        # mother at the top of the stairs
  transition-swoosh@11.95@0.23 meme-tindeck@12.4@0.4 card-pop@12.4@0.2  # 🤐 "ما ودي أحرق عليكم"
  meme-taco-bell@13.1@0.33 card-pop@13.1@0.25                         # map card
  hook-alert@13.45@0.22                                               # circle on the map name
  transition-fire-swipe@14.93@0.38                                    # → followers
  card-pop@15.2@0.25 meme-undertale-yellow@15.22@0.28                 # followers card
  transition-swoosh@19.0@0.23 card-pop@19.35@0.24 meme-correct@19.57@0.38  # like & follow
  card-pop@20.31@0.22                                                 # 👋
  transition-swoosh@20.9@0.23                                         # → mother in the hallway
  meme-violin-screech@21.35@0.45@1.05 meme-vine-boom@21.35@0.3 hook-alert@21.35@0.2  # end circle on the mother
)
bash $T/add-sfx.sh out/step1_voice.mp4 out/step2_sfx.mp4 "${SFX[@]}"
bash $T/add-music.sh out/step2_sfx.mp4 out/step3_music.mp4 0.11
# Final encode for TikTok: 1080x1920 60 fps CFR, H.264 High@4.2, yuv420p TV range, BT.709 tagged, 2 s GOP, AAC 48 kHz, faststart
ffmpeg -nostdin -loglevel error -y -i out/step3_music.mp4 \
  -vf "scale=1080:1920:flags=lanczos:in_range=auto:out_range=tv:out_color_matrix=bt709,format=yuv420p" \
  -c:v libx264 -preset slow -crf 15 -maxrate 25M -bufsize 50M -profile:v high -level:v 4.2 -r 60 -g 120 -keyint_min 60 \
  -colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv -tag:v avc1 \
  -af "loudnorm=I=-10.4:TP=-1:LRA=7" -ar 48000 -ac 2 -c:a aac -b:a 256k -movflags +faststart out/she-is-listening.mp4
echo out/she-is-listening.mp4
