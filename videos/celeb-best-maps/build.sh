#!/usr/bin/env bash
# Render (1080x1920, 60 fps), then voice -> SFX -> music -> final TikTok encode (20 Mbps CBR-ish, -11 LUFS).
set -euo pipefail; cd "$(dirname "$0")"; T=../../video-tools
[ -f public/r1.mp4 ] || bash prep.sh
[ -d node_modules ] || npm install --no-audit --no-fund -q
# AI upscale (+ motion interpolation to 60 fps) of the visible gameplay shots; cached in public/sr — delete it after changing SHOTS
[ -f public/sr/shots.json ] || python3 $T/sr/upscale_shots.py "$PWD" 456:810:312:0 1296x2304 60
python3 -c "import json;d=json.load(open('public/sr/shots.json'));open('src/sr.ts','w').write('export const SR: Record<number, string> = '+json.dumps({int(k):v['file'] for k,v in d.items()})+';\\n')"
npx remotion render src/index.ts Main out/video_silent.mp4 --muted --concurrency=3 --image-format=png --crf=10 --x264-preset=fast --color-space=bt709 \
  --browser-executable=/opt/pw-browsers/chromium_headless_shell-1243/chrome-headless-shell-linux64/chrome-headless-shell
ffmpeg -nostdin -loglevel error -y -i out/video_silent.mp4 -i public/speech_cut.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 256k -af "volume=0.5,apad" -shortest out/step1_voice.mp4
# SFX — each one tied to something on screen. name@seconds@volume[@max_duration]; voice is at 0.5.
SFX=(
  meme-vine-boom@0@0.3 hook-alert@0@0.22                     # hook: "سألت المشاهير!!" + red circle
  transition-swoosh@0.98@0.23                                # hook → presenter
  card-pop@1.77@0.24                                         # celebrity avatars pop in
  card-pop@6.24@0.25 meme-undertale-yellow@6.26@0.26         # followers card
  transition-fire-swipe@11.73@0.38                           # "ويلا نبدأ"
  meme-vine-boom@14.33@0.3 card-pop@14.33@0.22               # MSH reveal
  card-pop@16.87@0.24                                        # MSH chat
  hook-alert@20.74@0.22                                      # circle: تاجر التمور
  transition-fire-swipe@21.8@0.38                            # "ويلا نجربه"
  card-pop@27.66@0.2                                         # Saudi flag
  card-pop@30.93@0.25 meme-correct@31.0@0.36                 # 9/10
  transition-swoosh@31.95@0.23                               # → presenter
  meme-vine-boom@33.97@0.3 card-pop@33.97@0.22               # Ranio reveal
  card-pop@35.94@0.24                                        # Ranio chat
  hook-alert@39.81@0.22                                      # circle: Teddy
  transition-fire-swipe@40.67@0.38                           # "ويلا نجربه"
  meme-violin-screech@45.01@0.42@1.2                         # "ومرعب" 😱
  card-pop@47.69@0.25 meme-correct@47.76@0.36                # 8/10
  transition-swoosh@48.85@0.23                               # → presenter
  meme-vine-boom@50.92@0.3 card-pop@50.92@0.22               # Ray reveal
  card-pop@52.99@0.24                                        # Ray chat
  hook-alert@56.42@0.22                                      # circle: Time Bomb
  transition-fire-swipe@58.32@0.38                           # "ويلا نجربه"
  meme-vine-boom@61.5@0.34                                   # bomb explodes on screen
  card-pop@63.86@0.25 meme-correct@63.93@0.36 meme-anime-wow@64.0@0.28  # 10/10
  transition-swoosh@64.85@0.23                               # → presenter
  meme-vine-boom@67.02@0.3 card-pop@67.02@0.22               # Hltita reveal
  card-pop@68.61@0.24                                        # Hltita chat
  hook-alert@72.04@0.22                                      # circle: ألقِ الطعام للضبان
  transition-fire-swipe@73.89@0.38                           # "ويلا نجربه"
  card-pop@76.86@0.2                                         # 🥵 "صعب"
  card-pop@83.84@0.25 meme-correct@83.91@0.36 meme-anime-wow@83.98@0.28  # 10/10
  meme-taco-bell@84.93@0.3 card-pop@84.93@0.22               # final scoreboard
  card-pop@86.92@0.22 meme-correct@87.28@0.34                # ❤️ + follow
  card-pop@88.25@0.2                                         # 👋
)
bash $T/add-sfx.sh out/step1_voice.mp4 out/step2_sfx.mp4 "${SFX[@]}"
bash $T/add-music.sh out/step2_sfx.mp4 out/step3_music.mp4 0.11
# Final encode: 1080x1920 60 fps CFR, H.264 High@4.2, 20 Mbps (CBR-like VBV), yuv420p TV range BT.709, 2 s GOP, AAC 48 kHz, faststart
ffmpeg -nostdin -loglevel error -y -i out/step3_music.mp4 \
  -vf "scale=1080:1920:flags=lanczos:in_range=auto:out_range=tv:out_color_matrix=bt709,format=yuv420p" \
  -c:v libx264 -preset slow -b:v 20M -minrate 20M -maxrate 20M -bufsize 20M -x264-params nal-hrd=cbr:force-cfr=1 \
  -profile:v high -level:v 4.2 -r 60 -g 120 -keyint_min 60 \
  -colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv -tag:v avc1 \
  -af "loudnorm=I=-10.4:TP=-1:LRA=7" -ar 48000 -ac 2 -c:a aac -b:a 256k -movflags +faststart out/celeb-best-maps.mp4
echo out/celeb-best-maps.mp4
