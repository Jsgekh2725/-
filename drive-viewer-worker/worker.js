/**
 * عارض ملفات Google Drive — Cloudflare Worker
 * ------------------------------------------------------------
 * يعرض ملف Google Drive كاملاً داخل واجهة جميلة، وأي أحد يفتح
 * رابط الموقع يشاهد الملف مباشرة.
 *
 * طريقتان لتحديد الملف:
 *   1) الأسهل: ضع الرابط في DRIVE_LINK بالأسفل وانشر.
 *   2) اختياري: لوحة تحكم على /admin لتغيير الرابط بدون تعديل الكود.
 *      تحتاج: ربط KV باسم DRIVE_KV + متغير سري ADMIN_PASSWORD.
 *
 * مهم: يجب أن يكون الملف في Drive مشاركاً بخيار
 * "أي شخص لديه الرابط يمكنه العرض" (Anyone with the link → Viewer).
 */

// ← ضع رابط ملف Google Drive هنا
const DRIVE_LINK = "https://drive.google.com/drive/mobile/folders/1_0JcQYu3Dn92ZZv085zUBFhXqy4OE-fU?usp=sharing";

// اسم الموقع الذي يظهر أعلى الصفحة
const SITE_NAME = "عارض الملفات";

// ============================================================

const KV_KEY = "drive_url";

export default {
  async fetch(request, env, ctx) {
    const url = new URL(request.url);
    const path = url.pathname.replace(/\/+$/, "") || "/";

    try {
      if (path === "/admin") {
        if (request.method === "POST") return handleAdminPost(request, env);
        return handleAdminGet(env);
      }
      if (path === "/favicon.ico") return new Response(null, { status: 204 });
      if (path === "/") return handleHome(env, ctx);
      return htmlResponse(page("غير موجود", messageBox("الصفحة غير موجودة", `<a class="btn" href="/">العودة للرئيسية</a>`)), 404);
    } catch (err) {
      return htmlResponse(page("خطأ", messageBox("حدث خطأ غير متوقع", escapeHtml(String(err && err.message || err)))), 500);
    }
  },
};

/* ---------------- الصفحة الرئيسية ---------------- */

async function handleHome(env, ctx) {
  const link = await getCurrentLink(env);
  const info = parseDriveLink(link);

  if (!info) {
    return htmlResponse(page(SITE_NAME, messageBox(
      "لم يتم تحديد ملف بعد",
      `ضع رابط ملف Google Drive في المتغير <code>DRIVE_LINK</code> داخل الكود${hasAdmin(env) ? `، أو من <a href="/admin">لوحة التحكم</a>` : ""}.`
    )));
  }

  const title = (await fetchTitle(info, ctx)) || info.label;
  return htmlResponse(viewerPage(info, title));
}

/* ---------------- تحليل رابط Drive ---------------- */

/**
 * يحول أي رابط Google Drive / Docs / Sheets / Slides / Forms
 * إلى رابط عرض داخلي (embed) + رابط فتح + رابط تحميل.
 */
function parseDriveLink(raw) {
  if (!raw || typeof raw !== "string") return null;
  raw = raw.trim();

  let u;
  try {
    u = new URL(raw);
  } catch {
    // ربما أُدخل المعرّف (ID) فقط
    if (/^[\w-]{20,}$/.test(raw)) return fileInfo(raw);
    return null;
  }

  const host = u.hostname.replace(/^www\./, "");
  const p = u.pathname;
  let m;

  if (host === "docs.google.com") {
    // مستندات / جداول / عروض / نماذج — مع دعم /u/0/ و /d/e/ (المنشور)
    m = p.match(/\/(document|spreadsheets|presentation|forms|drawings)(?:\/u\/\d+)?\/d\/(e\/)?([\w-]+)/);
    if (m) {
      const [, kind, published, id] = m;
      const base = `https://docs.google.com/${kind}/d/${published ? "e/" : ""}${id}`;
      const types = {
        document: { label: "مستند Google", icon: "doc", embed: published ? `${base}/pub?embedded=true` : `${base}/preview`, download: published ? null : `${base}/export?format=pdf` },
        spreadsheets: { label: "جدول Google", icon: "sheet", embed: published ? `${base}/pubhtml?widget=true&headers=false` : `${base}/preview`, download: published ? null : `${base}/export?format=xlsx` },
        presentation: { label: "عرض Google", icon: "slides", embed: `${base}/embed?start=false&loop=false`, download: published ? null : `${base}/export/pptx` },
        forms: { label: "نموذج Google", icon: "form", embed: `${base}/viewform?embedded=true`, download: null },
        drawings: { label: "رسم Google", icon: "doc", embed: `${base}/preview`, download: published ? null : `${base}/export/png` },
      };
      const t = types[kind];
      return { id, kind, published: !!published, label: t.label, icon: t.icon, embed: t.embed, open: published ? raw : `${base}/edit`, download: t.download };
    }
  }

  if (host === "drive.google.com" || host === "drive.usercontent.google.com") {
    // مجلد
    m = p.match(/\/folders\/([\w-]+)/);
    if (m) return folderInfo(m[1]);

    // ملف: /file/d/ID/...
    m = p.match(/\/file(?:\/u\/\d+)?\/d\/([\w-]+)/);
    if (m) return fileInfo(m[1]);

    // open?id=ID  أو  uc?id=ID  أو  download?id=ID
    const qid = u.searchParams.get("id");
    if (qid) {
      if (/embeddedfolderview/.test(p)) return folderInfo(qid);
      return fileInfo(qid);
    }
  }

  return null;
}

function fileInfo(id) {
  return {
    id,
    kind: "file",
    label: "ملف Google Drive",
    icon: "file",
    embed: `https://drive.google.com/file/d/${id}/preview`,
    open: `https://drive.google.com/file/d/${id}/view`,
    download: `https://drive.google.com/uc?export=download&id=${id}`,
  };
}

function folderInfo(id) {
  return {
    id,
    kind: "folder",
    label: "مجلد Google Drive",
    icon: "folder",
    embed: `https://drive.google.com/embeddedfolderview?id=${id}#grid`,
    open: `https://drive.google.com/drive/folders/${id}`,
    download: null,
  };
}

/* ---------------- جلب اسم الملف ---------------- */

async function fetchTitle(info, ctx) {
  const target = info.kind === "file" ? info.open
    : info.kind === "folder" ? info.open
    : info.published ? null
    : info.open;
  if (!target) return null;

  const cache = typeof caches !== "undefined" ? caches.default : null;
  const cacheKey = new Request(`https://title-cache.internal/${info.kind}/${info.id}`);

  try {
    if (cache) {
      const hit = await cache.match(cacheKey);
      if (hit) return (await hit.text()) || null;
    }

    const res = await fetch(target, {
      headers: { "User-Agent": "Mozilla/5.0 (compatible; DriveViewerWorker/1.0)", "Accept-Language": "ar,en;q=0.8" },
      redirect: "follow",
    });
    let title = null;
    if (res.ok) {
      const html = await res.text();
      const og = html.match(/<meta[^>]+property="og:title"[^>]+content="([^"]*)"/i);
      const t = html.match(/<title>([^<]*)<\/title>/i);
      title = decodeEntities((og && og[1]) || (t && t[1]) || "")
        .replace(/\s*[-–]\s*Google\s+(Drive|Docs|Sheets|Slides|Forms|Drawings|Документы|Таблицы).*$/i, "")
        .trim();
      if (!title || /^(Google Drive|Sign in|تسجيل الدخول|Meet Google Drive)/i.test(title)) title = null;
    }

    if (cache && ctx) {
      ctx.waitUntil(cache.put(cacheKey, new Response(title || "", {
        headers: { "Cache-Control": "public, max-age=600" },
      })));
    }
    return title;
  } catch {
    return null;
  }
}

/* ---------------- لوحة التحكم (اختيارية) ---------------- */

function hasAdmin(env) {
  return !!(env && env.DRIVE_KV && env.ADMIN_PASSWORD);
}

async function getCurrentLink(env) {
  if (env && env.DRIVE_KV) {
    const saved = await env.DRIVE_KV.get(KV_KEY);
    if (saved) return saved;
  }
  if (env && env.DRIVE_LINK) return env.DRIVE_LINK; // متغير بيئة اختياري
  return DRIVE_LINK.includes("PUT_FILE_ID_HERE") ? "" : DRIVE_LINK;
}

async function handleAdminGet(env, notice = "", isError = false) {
  if (!hasAdmin(env)) {
    return htmlResponse(page("لوحة التحكم", messageBox(
      "لوحة التحكم غير مفعّلة",
      `لتفعيلها: اربط KV Namespace باسم <code>DRIVE_KV</code> وأضف متغيراً سرياً باسم <code>ADMIN_PASSWORD</code> في إعدادات الـ Worker.<br><br>
       أو ببساطة غيّر قيمة <code>DRIVE_LINK</code> داخل الكود.`
    )), 200);
  }
  const current = await getCurrentLink(env);
  const body = `
    <div class="card form-card">
      <h1>لوحة التحكم</h1>
      <p class="muted">ضع رابط ملف أو مجلد Google Drive وسيظهر لكل زوار الموقع.</p>
      ${notice ? `<div class="notice ${isError ? "err" : "ok"}">${notice}</div>` : ""}
      <form method="POST" action="/admin">
        <label>رابط Google Drive</label>
        <input type="url" name="link" dir="ltr" required placeholder="https://drive.google.com/file/d/.../view" value="${escapeHtml(current)}">
        <label>كلمة المرور</label>
        <input type="password" name="password" dir="ltr" required autocomplete="current-password">
        <button class="btn primary" type="submit">حفظ ونشر</button>
      </form>
      <p class="muted small">تأكد أن الملف مشارك بخيار: <b>أي شخص لديه الرابط ← عارض</b>.</p>
      <a class="btn ghost" href="/">عرض الموقع ←</a>
    </div>`;
  return htmlResponse(page("لوحة التحكم", body));
}

async function handleAdminPost(request, env) {
  if (!hasAdmin(env)) return handleAdminGet(env);

  const form = await request.formData();
  const password = String(form.get("password") || "");
  const link = String(form.get("link") || "").trim();

  if (!(await safeEqual(password, env.ADMIN_PASSWORD))) {
    return handleAdminGet(env, "كلمة المرور غير صحيحة.", true);
  }
  if (!parseDriveLink(link)) {
    return handleAdminGet(env, "الرابط غير صالح. استخدم رابط ملف أو مجلد من Google Drive / Docs / Sheets / Slides.", true);
  }
  await env.DRIVE_KV.put(KV_KEY, link);
  return handleAdminGet(env, `تم الحفظ ✓ — <a href="/">شاهد الموقع</a>`);
}

async function safeEqual(a, b) {
  const enc = new TextEncoder();
  const [ha, hb] = await Promise.all([
    crypto.subtle.digest("SHA-256", enc.encode(a)),
    crypto.subtle.digest("SHA-256", enc.encode(String(b))),
  ]);
  const x = new Uint8Array(ha), y = new Uint8Array(hb);
  let diff = 0;
  for (let i = 0; i < x.length; i++) diff |= x[i] ^ y[i];
  return diff === 0;
}

/* ---------------- الواجهة ---------------- */

const ICONS = {
  file: `<path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><path d="M14 2v6h6"/>`,
  doc: `<path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><path d="M14 2v6h6M8 13h8M8 17h8M8 9h2"/>`,
  sheet: `<rect x="3" y="3" width="18" height="18" rx="2"/><path d="M3 9h18M3 15h18M9 3v18"/>`,
  slides: `<rect x="2" y="4" width="20" height="14" rx="2"/><path d="M8 22h8M12 18v4"/>`,
  form: `<rect x="4" y="3" width="16" height="18" rx="2"/><path d="M8 8h8M8 12h8M8 16h5"/>`,
  folder: `<path d="M22 19a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h5l2 3h9a2 2 0 0 1 2 2z"/>`,
  download: `<path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><path d="M7 10l5 5 5-5M12 15V3"/>`,
  external: `<path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/><path d="M15 3h6v6M10 14L21 3"/>`,
  expand: `<path d="M8 3H5a2 2 0 0 0-2 2v3M21 8V5a2 2 0 0 0-2-2h-3M3 16v3a2 2 0 0 0 2 2h3M16 21h3a2 2 0 0 0 2-2v-3"/>`,
  share: `<circle cx="18" cy="5" r="3"/><circle cx="6" cy="12" r="3"/><circle cx="18" cy="19" r="3"/><path d="M8.6 13.5l6.8 4M15.4 6.5l-6.8 4"/>`,
};

function icon(name, size = 18) {
  return `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${ICONS[name] || ICONS.file}</svg>`;
}

function viewerPage(info, title) {
  const safeTitle = escapeHtml(title);
  const body = `
  <header class="topbar">
    <div class="file-meta">
      <span class="file-icon">${icon(info.icon, 22)}</span>
      <div class="file-text">
        <h1 title="${safeTitle}">${safeTitle}</h1>
        <span class="muted small">${escapeHtml(info.label)}</span>
      </div>
    </div>
    <nav class="actions">
      <button class="btn ghost" id="shareBtn" type="button" title="نسخ رابط الموقع">${icon("share")}<span>مشاركة</span></button>
      <button class="btn ghost" id="fsBtn" type="button" title="ملء الشاشة">${icon("expand")}<span>ملء الشاشة</span></button>
      <a class="btn ghost" href="${escapeHtml(info.open)}" target="_blank" rel="noopener" title="فتح في Google">${icon("external")}<span>فتح</span></a>
      ${info.download ? `<a class="btn primary" href="${escapeHtml(info.download)}" target="_blank" rel="noopener" title="تحميل">${icon("download")}<span>تحميل</span></a>` : ""}
    </nav>
  </header>

  <main class="viewer" id="viewer">
    <div class="loader" id="loader"><div class="spinner"></div><p>جاري تحميل الملف…</p></div>
    <iframe id="frame" src="${escapeHtml(info.embed)}" title="${safeTitle}"
      allow="autoplay; fullscreen" allowfullscreen
      referrerpolicy="no-referrer-when-downgrade"></iframe>
  </main>

  <div class="toast" id="toast"></div>

  <script>
    (function () {
      var frame = document.getElementById("frame");
      var loader = document.getElementById("loader");
      var viewer = document.getElementById("viewer");
      var toast = document.getElementById("toast");
      function hide() { loader.classList.add("hidden"); }
      frame.addEventListener("load", hide);
      setTimeout(hide, 8000);

      function showToast(msg) {
        toast.textContent = msg; toast.classList.add("show");
        clearTimeout(showToast.t); showToast.t = setTimeout(function () { toast.classList.remove("show"); }, 2200);
      }

      document.getElementById("fsBtn").addEventListener("click", function () {
        if (document.fullscreenElement) return document.exitFullscreen();
        var el = viewer;
        (el.requestFullscreen || el.webkitRequestFullscreen || function(){}).call(el);
      });

      document.getElementById("shareBtn").addEventListener("click", function () {
        var link = location.origin + "/";
        if (navigator.share) {
          navigator.share({ title: document.title, url: link }).catch(function () {});
        } else if (navigator.clipboard) {
          navigator.clipboard.writeText(link).then(function () { showToast("تم نسخ رابط الموقع ✓"); });
        } else {
          prompt("انسخ الرابط:", link);
        }
      });
    })();
  </script>`;
  return page(title + " | " + SITE_NAME, body, "viewer-page");
}

function messageBox(heading, text) {
  return `<div class="card center"><h1>${heading}</h1><p class="muted">${text}</p></div>`;
}

function page(title, body, bodyClass = "plain-page") {
  return `<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${escapeHtml(title)}</title>
<meta name="robots" content="noindex">
<link rel="icon" href="data:image/svg+xml,${encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#6ea8ff" stroke-width="2"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><path d="M14 2v6h6"/></svg>`)}">
<style>${CSS}</style>
</head>
<body class="${bodyClass}">
${body}
</body>
</html>`;
}

const CSS = `
:root{
  --bg:#0f1420; --panel:#171e2e; --panel-2:#1f2840; --border:#2a3550;
  --text:#e8edf7; --muted:#93a0bb; --accent:#4f8cff; --accent-2:#3a74e6;
  --ok:#2fbf71; --err:#ff5c6c; --radius:14px;
  font-family: "Segoe UI", Tahoma, "Noto Sans Arabic", system-ui, sans-serif;
}
*{box-sizing:border-box;margin:0;padding:0}
html,body{height:100%}
body{background:var(--bg);color:var(--text);line-height:1.6}
a{color:var(--accent)}
code{background:var(--panel-2);padding:2px 6px;border-radius:6px;font-size:.9em;direction:ltr;display:inline-block}
.muted{color:var(--muted)} .small{font-size:.85rem}

/* صفحة العرض */
.viewer-page{display:flex;flex-direction:column;height:100vh;height:100dvh;overflow:hidden}
.topbar{display:flex;align-items:center;justify-content:space-between;gap:12px;flex-wrap:wrap;
  padding:10px 16px;background:var(--panel);border-bottom:1px solid var(--border);flex-shrink:0}
.file-meta{display:flex;align-items:center;gap:12px;min-width:0;flex:1}
.file-icon{display:grid;place-items:center;width:42px;height:42px;border-radius:12px;
  background:linear-gradient(135deg,var(--accent),#7b5cff);color:#fff;flex-shrink:0}
.file-text{min-width:0}
.file-text h1{font-size:1.05rem;font-weight:700;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.actions{display:flex;gap:8px;flex-wrap:wrap}
.btn{display:inline-flex;align-items:center;gap:6px;padding:8px 14px;border-radius:10px;border:1px solid var(--border);
  background:var(--panel-2);color:var(--text);font:inherit;font-size:.9rem;cursor:pointer;text-decoration:none;
  transition:background .15s,transform .1s,border-color .15s}
.btn:hover{border-color:var(--accent)} .btn:active{transform:scale(.97)}
.btn.primary{background:var(--accent);border-color:var(--accent);color:#fff}
.btn.primary:hover{background:var(--accent-2)}
.btn.ghost{background:transparent}

.viewer{position:relative;flex:1;background:#0b0f18}
.viewer iframe{position:absolute;inset:0;width:100%;height:100%;border:0;background:#fff}
.viewer:fullscreen iframe{background:#fff}
.loader{position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:14px;
  background:var(--bg);color:var(--muted);z-index:2;transition:opacity .3s}
.loader.hidden{opacity:0;pointer-events:none}
.spinner{width:44px;height:44px;border-radius:50%;border:4px solid var(--border);border-top-color:var(--accent);animation:spin .8s linear infinite}
@keyframes spin{to{transform:rotate(360deg)}}

.toast{position:fixed;bottom:24px;left:50%;transform:translate(-50%,20px);background:var(--panel-2);border:1px solid var(--border);
  padding:10px 18px;border-radius:10px;opacity:0;transition:.25s;pointer-events:none;z-index:10}
.toast.show{opacity:1;transform:translate(-50%,0)}

/* الصفحات العادية */
.plain-page{display:grid;place-items:center;min-height:100vh;padding:20px}
.card{background:var(--panel);border:1px solid var(--border);border-radius:var(--radius);padding:28px;width:100%;max-width:520px;
  box-shadow:0 20px 50px rgba(0,0,0,.35)}
.card.center{text-align:center}
.card h1{font-size:1.4rem;margin-bottom:10px}
.form-card form{display:flex;flex-direction:column;gap:8px;margin:18px 0}
.form-card label{font-size:.9rem;color:var(--muted);margin-top:6px}
.form-card input{padding:11px 12px;border-radius:10px;border:1px solid var(--border);background:var(--bg);color:var(--text);font:inherit}
.form-card input:focus{outline:2px solid var(--accent);border-color:transparent}
.form-card .btn.primary{justify-content:center;margin-top:10px;padding:11px}
.notice{padding:10px 12px;border-radius:10px;margin-top:12px;font-size:.92rem}
.notice.ok{background:rgba(47,191,113,.12);border:1px solid var(--ok)}
.notice.err{background:rgba(255,92,108,.12);border:1px solid var(--err)}

@media (max-width:640px){
  .actions .btn span{display:none}
  .actions .btn{padding:9px}
  .topbar{padding:8px 10px}
  .file-icon{width:36px;height:36px}
}
`;

/* ---------------- أدوات مساعدة ---------------- */

function htmlResponse(html, status = 200) {
  return new Response(html, {
    status,
    headers: {
      "Content-Type": "text/html; charset=utf-8",
      "Cache-Control": "no-store",
      "X-Content-Type-Options": "nosniff",
      "Referrer-Policy": "strict-origin-when-cross-origin",
    },
  });
}

function escapeHtml(s) {
  return String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
}

function decodeEntities(s) {
  return String(s)
    .replace(/&#(\d+);/g, (_, n) => String.fromCodePoint(+n))
    .replace(/&#x([0-9a-f]+);/gi, (_, n) => String.fromCodePoint(parseInt(n, 16)))
    .replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, "'")
    .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&amp;/g, "&");
}
