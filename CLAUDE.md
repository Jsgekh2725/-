# Project notes for Claude

## House style — follow it in EVERY video
Read `assets/style/STYLE.md` before editing or rendering any video. It describes the user's style
(vertical Arabic gaming shorts: red circle/arrow hook, one-word white captions at center,
2–3 s cuts, pop-in proof cards, hook callback + outro, loud mix with continuous music).
Be inspired by it — never copy the reference videos literally.

## Sound effects — use them in EVERY video
`assets/sfx/` holds SFX extracted from the user's reference videos (catalog + suggested levels in `assets/sfx/sfx.json`):
`card-pop` (every card/screenshot pop-in — the signature sound), `hook-alert` / `hook-sting-horror` (hook frame),
`transition-swoosh` (hook → story dissolve), `transition-fire-swipe` (section swipe), `outro-sting-horror` (hook callback + end card).
Meme SFX (from a clean pack the user sent): `meme-vine-boom` (big hit/reveal), `meme-taco-bell` (bong reveal), `meme-anime-wow` ("best"/impressive),
`meme-correct` (success/follow), `meme-kaching` (money), `meme-roblox` (oof/fail), `meme-akhh` (annoyed), `meme-violin-screech` (scary/hiding),
`meme-awkward` (fail/cringe), `meme-undertale-yellow` (something appears), `meme-tindeck` (comedic beat).
The user wants SFX **frequent and loud**: a sound on every card, icon, cut and keyword; meme hits about level with the voice, transitions ~3 dB under, icon pops ~7 dB under.
Pair big hits with a visual impact (shake / flash / zoom punch). See `videos/thanksgiving-hotel/build.sh` for a worked timeline.
Place them with `bash video-tools/add-sfx.sh in.mp4 out.mp4 name@seconds[@volume[@max_duration]] ...`, then add music, then loudnorm to -11 LUFS.

## Default background music — use it in EVERY video you edit or render
- File: `assets/music/background-music.m4a` (AAC stereo 44.1 kHz, 63.6 s, ≈ -15.6 LUFS), supplied by the user.
- Every video produced for this user (FFmpeg, Auto-Editor, Remotion, HyperFrames, …) gets this music unless they say otherwise for that video.
- Quick way on a finished video: `bash video-tools/add-music.sh in.mp4 out.mp4 [music_volume]`
  — loops/trims to the video length, 1 s fade-in / 2 s fade-out; mixed under existing voice at 0.25 volume, full level if the video is silent.
- Remotion: copy the file into `public/` and use `<Audio src={staticFile("background-music.m4a")} loop />`.
- HyperFrames: copy the file next to `index.html` and add it as the composition's audio track.

## Quality + TikTok export — do this for EVERY video
- AI-upscale the gameplay shots the edit uses: `python3 video-tools/sr/upscale_shots.py <project>` (Real-ESRGAN general-x4v3 on CPU, ~4 s/frame → public/sr/), and small cards with `video-tools/sr/upscale_image.py`.
- The user wants **high frame rate**: compose at **FPS = 60** (animations in Main.tsx are frame-rate independent via `useFrame30`), upscale with `upscale_shots.py <project> 456:810:312:0 1296x2304 60` — slow shots get motion-interpolated (minterpolate), shots marked `nointerp: true` (fast camera turns, jump scares) get repeated frames to avoid smearing.
- Fewer icons: only where they add meaning (≈5 per video), not on every keyword.
- Emojis must be **Apple (iPhone) emojis**: take them from the `emoji-datasource-apple` npm package (64 px) and AI-upscale x4 with `realesr-animevideov3` (see videos/pirates-map/public/icons/apple-*.png). Custom icons only when no emoji fits.
- Always use an even crop width/height for upscale_shots (odd crops skew frames; the script now rounds them).
- Render Remotion with `--image-format=png --crf=10 --color-space=bt709` (default JPEG-80 frames lose quality).
- Final encode (see `videos/feed-the-lizard/build.sh`): H.264 High@4.2, yuv420p **TV range**, BT.709 tags, 60 fps CFR (GOP 120) — 30 fps/GOP 60 only if the user asks, crf 15 / maxrate 20M, AAC 48 kHz 256k, `-movflags +faststart`, `-tag:v avc1`. Never ship yuvj420p/full-range.

## Video tools
See `video-tools/README.md`. Install with `bash video-tools/setup.sh`, check with `bash video-tools/verify.sh`.
