"""
استوديو الصوت والصورة
- فصل صوت المغني عن الموسيقى (Demucs)
- إزالة خلفية الصور (rembg)
- تحميل فيديوهات يوتيوب وتيك توك (yt-dlp)

التشغيل:  python app.py   ثم افتح  http://localhost:5000
"""

import os
import re
import shutil
import subprocess
import sys
import threading
import time
import traceback
import uuid
from pathlib import Path
from urllib.parse import quote

from flask import Flask, jsonify, request, send_from_directory, abort

BASE_DIR = Path(__file__).resolve().parent
WORK_DIR = BASE_DIR / "work"          # ملفات مؤقتة أثناء المعالجة
OUT_DIR = BASE_DIR / "outputs"        # النتائج الجاهزة للتحميل
for d in (WORK_DIR, OUT_DIR):
    d.mkdir(exist_ok=True)

MAX_UPLOAD_MB = int(os.environ.get("MAX_UPLOAD_MB", "500"))
KEEP_FILES_HOURS = float(os.environ.get("KEEP_FILES_HOURS", "6"))
DEMUCS_MODEL = os.environ.get("DEMUCS_MODEL", "htdemucs")
REMBG_MODEL = os.environ.get("REMBG_MODEL", "isnet-general-use")

VIDEO_EXT = {".mp4", ".mov", ".mkv", ".webm", ".avi", ".m4v", ".3gp"}
AUDIO_EXT = {".mp3", ".wav", ".m4a", ".aac", ".flac", ".ogg", ".opus"}
IMAGE_EXT = {".png", ".jpg", ".jpeg", ".webp", ".bmp"}
ALLOWED_HOSTS = re.compile(
    r"^https?://([a-z0-9-]+\.)*(youtube\.com|youtu\.be|tiktok\.com)(/|$)", re.I
)

app = Flask(__name__, static_folder=None)
app.config["MAX_CONTENT_LENGTH"] = MAX_UPLOAD_MB * 1024 * 1024


# ----------------------------------------------------------------- المهام
JOBS: dict[str, dict] = {}
JOBS_LOCK = threading.Lock()
# نموذج Demucs ثقيل على المعالج، فنشغّل مهمة فصل وحدة بكل مرة
SEPARATION_LOCK = threading.Lock()


def new_job(kind: str) -> str:
    job_id = uuid.uuid4().hex[:12]
    with JOBS_LOCK:
        JOBS[job_id] = {
            "id": job_id, "kind": kind, "status": "queued",
            "progress": 0, "message": "في الانتظار…", "result": None,
            "error": None, "created": time.time(),
        }
    return job_id


def update_job(job_id: str, **fields):
    with JOBS_LOCK:
        if job_id in JOBS:
            JOBS[job_id].update(fields)


def run_job(job_id: str, fn, *args):
    def target():
        update_job(job_id, status="running")
        try:
            result = fn(job_id, *args)
            update_job(job_id, status="done", progress=100,
                       message="تم ✅", result=result)
        except Exception as exc:  # نعرض الخطأ للمستخدم بدل ما يعلق
            traceback.print_exc()
            update_job(job_id, status="error", error=friendly_error(exc),
                       message="صار خطأ")
    threading.Thread(target=target, daemon=True).start()


def friendly_error(exc: Exception) -> str:
    text = str(exc) or exc.__class__.__name__
    if isinstance(exc, ModuleNotFoundError):
        return (f"المكتبة {exc.name} مو مثبتة. شغّل: "
                "pip install -r requirements.txt")
    if "ffmpeg" in text.lower() and "not found" in text.lower():
        return "برنامج ffmpeg مو مثبت على جهازك (شوف ملف README)."
    return text[:500]


# --------------------------------------------------------------- أدوات
def check_ffmpeg():
    if not shutil.which("ffmpeg"):
        raise RuntimeError("ffmpeg not found — ثبّت ffmpeg وأعد تشغيل الموقع")


def ffmpeg(*args):
    check_ffmpeg()
    proc = subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", *args],
                          capture_output=True, text=True)
    if proc.returncode != 0:
        raise RuntimeError("ffmpeg: " + (proc.stderr.strip()[-400:] or "فشل التحويل"))


def has_video_stream(path: Path) -> bool:
    if not shutil.which("ffprobe"):
        return path.suffix.lower() in VIDEO_EXT
    proc = subprocess.run(
        ["ffprobe", "-v", "error", "-select_streams", "v:0",
         "-show_entries", "stream=codec_type", "-of", "csv=p=0", str(path)],
        capture_output=True, text=True)
    return "video" in proc.stdout


def safe_stem(name: str) -> str:
    stem = Path(name).stem
    stem = re.sub(r"[^\w؀-ۿ\- ]+", "", stem).strip().replace(" ", "_")
    return (stem or "file")[:60]


def save_upload(field: str, allowed: set) -> Path:
    f = request.files.get(field)
    if not f or not f.filename:
        abort(400, "ما وصلني أي ملف")
    ext = Path(f.filename).suffix.lower()
    if ext not in allowed:
        abort(400, f"نوع الملف {ext or '؟'} غير مدعوم")
    path = WORK_DIR / f"{uuid.uuid4().hex[:8]}_{safe_stem(f.filename)}{ext}"
    f.save(path)
    return path


def out_file(path: Path) -> dict:
    return {"name": path.name, "url": f"/files/{quote(path.name)}",
            "size": path.stat().st_size}


# ------------------------------------------------- 1) فصل صوت المغني
_demucs_model = None


def load_demucs():
    global _demucs_model
    if _demucs_model is None:
        from demucs.pretrained import get_model
        _demucs_model = get_model(DEMUCS_MODEL)
        _demucs_model.eval()
    return _demucs_model


def separate_vocals(job_id: str, src: Path, stem: str, keep_source: bool):
    import numpy as np
    import soundfile as sf
    import torch
    from demucs.apply import apply_model

    tag = uuid.uuid4().hex[:6]
    wav_in = WORK_DIR / f"{tag}_in.wav"
    try:
        update_job(job_id, progress=5, message="أستخرج الصوت من الملف…")
        ffmpeg("-i", str(src), "-vn", "-ac", "2", "-ar", "44100",
               "-c:a", "pcm_f32le", str(wav_in))

        update_job(job_id, progress=12, message="أحمّل نموذج الذكاء الاصطناعي…")
        with SEPARATION_LOCK:
            model = load_demucs()
            data, sr = sf.read(str(wav_in), dtype="float32", always_2d=True)
            wav = torch.from_numpy(data.T.copy())          # (2, samples)
            ref = wav.mean(0)
            mean, std = ref.mean(), ref.std() + 1e-8
            wav = (wav - mean) / std

            update_job(job_id, progress=20,
                       message="أفصل صوت المغني عن الموسيقى… (ياخذ وقت حسب طول الأغنية)")
            device = "cuda" if torch.cuda.is_available() else "cpu"
            with torch.no_grad():
                sources = apply_model(model, wav[None], device=device,
                                      split=True, overlap=0.25, progress=False,
                                      num_workers=0)[0]
            sources = sources * std + mean
            vocals = sources[model.sources.index("vocals")]
            music = sources.sum(0) - vocals

        update_job(job_id, progress=85, message="أجهّز الملفات…")
        vocals_wav = WORK_DIR / f"{tag}_vocals.wav"
        music_wav = WORK_DIR / f"{tag}_music.wav"
        sf.write(str(vocals_wav), np.clip(vocals.T.numpy(), -1, 1), sr)
        sf.write(str(music_wav), np.clip(music.T.numpy(), -1, 1), sr)

        vocals_mp3 = OUT_DIR / f"{stem}_صوت_فقط_{tag}.mp3"
        music_mp3 = OUT_DIR / f"{stem}_موسيقى_فقط_{tag}.mp3"
        ffmpeg("-i", str(vocals_wav), "-c:a", "libmp3lame", "-b:a", "256k", str(vocals_mp3))
        ffmpeg("-i", str(music_wav), "-c:a", "libmp3lame", "-b:a", "256k", str(music_mp3))
        result = {"vocals": out_file(vocals_mp3), "music": out_file(music_mp3),
                  "video": None}

        if has_video_stream(src):
            update_job(job_id, progress=93, message="أركّب الصوت على الفيديو…")
            video_out = OUT_DIR / f"{stem}_بدون_موسيقى_{tag}.mp4"
            try:   # نحاول ننسخ الفيديو بدون إعادة ترميز (أسرع)
                ffmpeg("-i", str(src), "-i", str(vocals_wav), "-map", "0:v:0",
                       "-map", "1:a:0", "-c:v", "copy", "-c:a", "aac", "-b:a", "192k",
                       "-shortest", "-movflags", "+faststart", str(video_out))
            except RuntimeError:
                ffmpeg("-i", str(src), "-i", str(vocals_wav), "-map", "0:v:0",
                       "-map", "1:a:0", "-c:v", "libx264", "-preset", "veryfast",
                       "-crf", "20", "-c:a", "aac", "-b:a", "192k", "-shortest",
                       "-movflags", "+faststart", str(video_out))
            result["video"] = out_file(video_out)
        return result
    finally:
        for p in WORK_DIR.glob(f"{tag}_*"):
            p.unlink(missing_ok=True)
        if not keep_source:
            src.unlink(missing_ok=True)


@app.post("/api/vocals")
def api_vocals():
    existing = request.form.get("source")
    if existing:   # فيديو سبق تحميله من رابط
        src = (OUT_DIR / Path(existing).name)
        if not src.is_file():
            abort(404, "الملف غير موجود، حمّله من جديد")
        keep, stem = True, safe_stem(src.name.rsplit("_", 1)[0])
    else:
        src = save_upload("file", VIDEO_EXT | AUDIO_EXT)
        keep, stem = False, safe_stem(src.name.split("_", 1)[-1])
    job_id = new_job("vocals")
    run_job(job_id, separate_vocals, src, stem, keep)
    return jsonify({"job": job_id})


# ------------------------------------------------- 2) إزالة الخلفية
_rembg_session = None


def rembg_session():
    global _rembg_session
    if _rembg_session is None:
        from rembg import new_session
        try:
            _rembg_session = new_session(REMBG_MODEL)
        except Exception:
            _rembg_session = new_session("u2net")
    return _rembg_session


@app.post("/api/remove-bg")
def api_remove_bg():
    src = save_upload("file", IMAGE_EXT)
    try:
        from PIL import Image, ImageOps
        from rembg import remove
        img = ImageOps.exif_transpose(Image.open(src)).convert("RGBA")
        cut = remove(img, session=rembg_session(), post_process_mask=True)
        out = OUT_DIR / f"{safe_stem(src.name.split('_', 1)[-1])}_بدون_خلفية_{uuid.uuid4().hex[:6]}.png"
        cut.save(out, "PNG", optimize=True)
        return jsonify(out_file(out))
    except Exception as exc:
        traceback.print_exc()
        return jsonify({"error": friendly_error(exc)}), 500
    finally:
        src.unlink(missing_ok=True)


# ------------------------------------------------- 3) تحميل من رابط
def download_link(job_id: str, url: str, mode: str):
    from yt_dlp import YoutubeDL

    def hook(d):
        if d.get("status") == "downloading":
            total = d.get("total_bytes") or d.get("total_bytes_estimate") or 0
            done = d.get("downloaded_bytes") or 0
            pct = int(done * 90 / total) if total else 10
            update_job(job_id, progress=max(3, min(pct, 90)),
                       message=f"أحمّل… {done / 1048576:.1f} MB")
        elif d.get("status") == "finished":
            update_job(job_id, progress=92, message="أدمج الصوت والصورة…")

    tag = uuid.uuid4().hex[:6]
    opts = {
        "outtmpl": str(OUT_DIR / f"%(title).60B_{tag}.%(ext)s"),
        "restrictfilenames": False,
        "noplaylist": True,
        "quiet": True,
        "no_warnings": True,
        "progress_hooks": [hook],
        "windowsfilenames": True,
    }
    if mode == "audio":
        opts.update({
            "format": "bestaudio/best",
            "postprocessors": [{"key": "FFmpegExtractAudio",
                                "preferredcodec": "mp3", "preferredquality": "256"}],
        })
    else:
        # أفضل جودة بصيغة MP4 تشتغل على الجوال والكمبيوتر
        opts.update({
            "format": "bv*[ext=mp4][vcodec^=avc]+ba[ext=m4a]/bv*[ext=mp4]+ba[ext=m4a]/b[ext=mp4]/bv*+ba/b",
            "merge_output_format": "mp4",
        })

    update_job(job_id, progress=2, message="أقرأ معلومات الرابط…")
    with YoutubeDL(opts) as ydl:
        info = ydl.extract_info(url, download=True)
    if info.get("_type") == "playlist" and info.get("entries"):
        info = info["entries"][0]
    path = None
    for d in info.get("requested_downloads") or []:
        if d.get("filepath"):
            path = Path(d["filepath"])
    if not path or not path.exists():
        matches = sorted(OUT_DIR.glob(f"*_{tag}.*"))
        if not matches:
            raise RuntimeError("ما قدرت ألقى الملف بعد التحميل")
        path = matches[-1]
    result = out_file(path)
    result.update({"title": info.get("title"), "thumbnail": info.get("thumbnail"),
                   "duration": info.get("duration"), "mode": mode,
                   "uploader": info.get("uploader")})
    return result


@app.post("/api/download")
def api_download():
    data = request.get_json(silent=True) or request.form
    url = (data.get("url") or "").strip()
    mode = data.get("mode", "video")
    if not ALLOWED_HOSTS.match(url):
        abort(400, "الرابط لازم يكون من يوتيوب أو تيك توك")
    job_id = new_job("download")
    run_job(job_id, download_link, url, "audio" if mode == "audio" else "video")
    return jsonify({"job": job_id})


# ------------------------------------------------- عام
@app.get("/api/jobs/<job_id>")
def api_job(job_id):
    with JOBS_LOCK:
        job = JOBS.get(job_id)
        if not job:
            abort(404, "المهمة غير موجودة")
        return jsonify(dict(job))


@app.get("/files/<path:name>")
def files(name):
    download = request.args.get("dl") == "1"
    return send_from_directory(OUT_DIR, Path(name).name, as_attachment=download)


@app.get("/")
def index():
    return send_from_directory(BASE_DIR, "index.html")


@app.errorhandler(400)
@app.errorhandler(404)
@app.errorhandler(413)
def handle_error(err):
    msg = getattr(err, "description", str(err))
    if getattr(err, "code", None) == 413:
        msg = f"الملف أكبر من الحد المسموح ({MAX_UPLOAD_MB}MB)"
    return jsonify({"error": msg}), getattr(err, "code", 400)


def cleanup_loop():
    """يحذف الملفات القديمة كل نص ساعة عشان ما يمتلي الجهاز"""
    while True:
        cutoff = time.time() - KEEP_FILES_HOURS * 3600
        for folder in (OUT_DIR, WORK_DIR):
            for p in folder.iterdir():
                try:
                    if p.is_file() and p.stat().st_mtime < cutoff:
                        p.unlink()
                except OSError:
                    pass
        with JOBS_LOCK:
            for jid in [j for j, v in JOBS.items() if v["created"] < cutoff]:
                JOBS.pop(jid, None)
        time.sleep(1800)


if __name__ == "__main__":
    threading.Thread(target=cleanup_loop, daemon=True).start()
    port = int(os.environ.get("PORT", "5000"))
    host = os.environ.get("HOST", "127.0.0.1")
    print(f"\n  🎵 الموقع شغال:  http://localhost:{port}\n")
    app.run(host=host, port=port, threaded=True, debug=False)
