#!/usr/bin/env bash
# Render (1080x1920, 60 fps), then voice -> SFX -> music -> final encode (5 Mbps 2-pass, -11 LUFS).
set -euo pipefail; cd "$(dirname "$0")"; T=../../video-tools
[ -f public/r1.mp4 ] || bash prep.sh
[ -d node_modules ] || npm install --no-audit --no-fund -q
[ -f public/sr/shots.json ] || python3 $T/sr/upscale_shots.py "$PWD" 456:810:312:0 1296x2304 60
python3 -c "import json;d=json.load(open('public/sr/shots.json'));open('src/sr.ts','w').write('export const SR: Record<number, string> = '+json.dumps({int(k):v['file'] for k,v in d.items()})+';\\n')"
npx remotion render src/index.ts Main out/video_silent.mp4 --muted --concurrency=3 --image-format=png --crf=10 --x264-preset=fast --color-space=bt709 \
  --browser-executable=/opt/pw-browsers/chromium_headless_shell-1243/chrome-headless-shell-linux64/chrome-headless-shell
ffmpeg -nostdin -loglevel error -y -i out/video_silent.mp4 -i public/speech_cut.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 256k -af "volume=0.5,apad" -shortest out/step1_voice.mp4
# SFX — each tied to something on screen. name@seconds@volume[@max_duration]; voice is at 0.5.
SFX=(
  meme-vine-boom@0@0.3 hook-alert@0@0.22                       # hook: "الجزء الثاني!!" + circle on 115.5K
  transition-swoosh@0.98@0.23                                  # → presenter
  card-pop@2.19@0.24                                           # 5 avatars pop in
  card-pop@4.91@0.25 meme-undertale-yellow@4.93@0.26           # followers card
  transition-fire-swipe@10.18@0.38                             # "ويلا نبدأ"
  meme-vine-boom@13.19@0.3 card-pop@13.19@0.22                 # A18 reveal
  hook-alert@18.99@0.22 card-pop@18.99@0.22                  # map name + map page: دمية واقعية للغاية
  transition-fire-swipe@20.11@0.38                             # "ويلا نجربه"
  meme-akhh@23.61@0.3 card-pop@23.61@0.18                      # 😡 "معصّب"
  meme-vine-boom@26.86@0.32                                    # "تصفقهم" slap
  card-pop@29.76@0.25 meme-correct@29.83@0.36 meme-anime-wow@29.9@0.26   # 10/10
  transition-swoosh@30.82@0.23                                 # → presenter
  meme-vine-boom@32.14@0.3 card-pop@32.14@0.22                 # Badraizer reveal
  hook-alert@37.35@0.22 card-pop@37.35@0.22                  # map name + map page: كرة القدم الممنوعة
  transition-fire-swipe@38.83@0.38                             # → gameplay
  card-pop@40.27@0.2                                           # ⚽
  card-pop@45.67@0.25 meme-correct@45.74@0.36                  # 8/10
  transition-swoosh@46.36@0.23                                 # → presenter
  meme-vine-boom@49.49@0.3 card-pop@49.49@0.22                 # Cedric reveal
  hook-alert@54.52@0.22 card-pop@54.52@0.22                  # map name + map page: كرة شفرة
  transition-fire-swipe@55.05@0.38                             # "ويلا نجربه"
  card-pop@58.39@0.2                                           # 🥵 "تعرّق"
  card-pop@62.03@0.25 meme-correct@62.1@0.36                   # 9/10
  transition-swoosh@62.96@0.23                                 # → presenter
  meme-vine-boom@64.39@0.3 card-pop@64.39@0.22                 # Astro reveal
  hook-alert@69.31@0.22 card-pop@69.31@0.22                  # map name + map page: برج صغير ولكن صعب
  transition-fire-swipe@70.65@0.38                             # "ويلا نجربه"
  meme-roblox@74.97@0.3 card-pop@74.97@0.18                    # 💀 "ما قدرت أتعدى المرحلة الأولى"
  card-pop@79.6@0.25 meme-correct@79.67@0.36 meme-anime-wow@79.74@0.26   # 10/10
  transition-swoosh@80.6@0.23                                  # → presenter
  meme-vine-boom@83.24@0.3 card-pop@83.24@0.22                 # Veyron reveal
  hook-alert@87.3@0.22 card-pop@87.3@0.22                    # map name + map page: أنجو بأفكارك
  transition-fire-swipe@88.35@0.38                             # "ويلا نجربه"
  meme-undertale-yellow@92.29@0.26                             # "تنين" typed — the word appears
  card-pop@93.11@0.22                                          # "Became a dragon!"
  meme-vine-boom@93.79@0.32                                    # the dragon appears (shake + flash)
  card-pop@95.46@0.25 meme-correct@95.53@0.36 meme-anime-wow@95.6@0.26   # 10/10
  meme-taco-bell@96.57@0.3 card-pop@96.57@0.22                 # final scoreboard
  card-pop@98.23@0.22 meme-correct@98.47@0.34                  # ❤️ + follow
  card-pop@101.06@0.2                                          # 👋
)
bash $T/add-sfx.sh out/step1_voice.mp4 out/step2_sfx.mp4 "${SFX[@]}"
bash $T/add-music.sh out/step2_sfx.mp4 out/step3_music.mp4 0.11
VF="scale=1080:1920:flags=lanczos:in_range=auto:out_range=tv:out_color_matrix=bt709,format=yuv420p"
TAGS="-profile:v high -level:v 4.2 -r 60 -g 120 -keyint_min 60 -colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv -tag:v avc1"
AF="loudnorm=I=-10.4:TP=-1:LRA=7"
# 5 Mbps 2-pass (user asked for 5 Mbps so it saves on the phone)
X="-c:v libx264 -preset slower -tune animation -b:v 5M -maxrate 7.5M -bufsize 10M $TAGS"
ffmpeg -nostdin -loglevel error -y -i out/step3_music.mp4 -vf "$VF" $X -pass 1 -passlogfile out/x264 -an -f mp4 /dev/null
ffmpeg -nostdin -loglevel error -y -i out/step3_music.mp4 -vf "$VF" $X -pass 2 -passlogfile out/x264 \
  -af "$AF" -ar 48000 -ac 2 -c:a aac -b:a 192k -movflags +faststart out/celeb-best-maps-2.mp4
echo out/celeb-best-maps-2.mp4
