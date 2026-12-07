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
 * إذا كان الرابط لمجلد: يعرض الموقع كل الفيديوهات داخله كقائمة تشغيل
 * (مع المجلدات الفرعية) وتقدر تشغّل أي فيديو مباشرة.
 * المشغل يدعم تعزيز الصوت حتى 400% (الفيديو يمر عبر الـ Worker)،
 * والموقع لا يعرض أبداً صفحة تسجيل دخول Google للزوار.
 *
 * (اختياري) بدل Drive: ارفع الفيديوهات في GitHub Release وضع عنوانه في
 * GITHUB_RELEASE — عندها يشغّلها الموقع بدون أي علاقة بـ Google.
 * (اختياري) لقراءة أدق للمجلد أضف متغيراً سرياً GOOGLE_API_KEY بمفتاح Drive API.
 *
 * مهم: يجب أن يكون الملف في Drive مشاركاً بخيار
 * "أي شخص لديه الرابط يمكنه العرض" (Anyone with the link → Viewer).
 */

// ← ضع رابط ملف Google Drive هنا
const DRIVE_LINK = "https://drive.google.com/drive/mobile/folders/1_0JcQYu3Dn92ZZv085zUBFhXqy4OE-fU?usp=sharing";

// اسم الموقع الذي يظهر أعلى الصفحة
const SITE_NAME = "عارض الملفات";

// (اختياري) فيديوهات من GitHub Release بدل Drive، مثال:
// "jsgekh2725/-/videos"  أو  "https://github.com/jsgekh2725/-/releases/tag/videos"
// اتركه فارغاً لاستخدام رابط Drive بالأعلى.
const GITHUB_RELEASE = "";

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
      const vm = path.match(/^\/v\/([\w-]{10,})$/);
      if (vm) return handleVideoProxy(request, env, ctx, vm[1]);
      const rm = path.match(/^\/r\/(.+)$/);
      if (rm) return handleReleaseProxy(request, env, ctx, safeDecode(rm[1]));
      if (path === "/") return handleHome(env, ctx);
      return htmlResponse(page("غير موجود", messageBox("الصفحة غير موجودة", `<a class="btn" href="/">العودة للرئيسية</a>`)), 404);
    } catch (err) {
      return htmlResponse(page("خطأ", messageBox("حدث خطأ غير متوقع", escapeHtml(String(err && err.message || err)))), 500);
    }
  },
};

/* ---------------- الصفحة الرئيسية ---------------- */

async function handleHome(env, ctx) {
  // فيديوهات من GitHub Release (بدون Google نهائياً)
  const release = getReleaseConfig(env);
  if (release) {
    let data = null;
    try { data = await getReleaseVideos(release, env, ctx); } catch { data = null; }
    if (data && data.count) return htmlResponse(videoPage(data));
    return htmlResponse(page(SITE_NAME, messageBox(
      "لا توجد فيديوهات بعد",
      `لم أجد فيديوهات في الإصدار <code>${escapeHtml(release.tag)}</code> على GitHub.<br>تأكد أن الإصدار منشور (Published) وأن الفيديوهات مرفوعة فيه.`
    )));
  }

  const link = await getCurrentLink(env);
  const info = parseDriveLink(link);

  if (!info) {
    return htmlResponse(page(SITE_NAME, messageBox(
      "لم يتم تحديد ملف بعد",
      `ضع رابط ملف Google Drive في المتغير <code>DRIVE_LINK</code> داخل الكود${hasAdmin(env) ? `، أو من <a href="/admin">لوحة التحكم</a>` : ""}.`
    )));
  }

  // مجلد: نجلب الفيديوهات ونعرضها كقائمة تشغيل — بدون أي إطار من Google
  if (info.kind === "folder") {
    let data = null, reason = "";
    try {
      data = await getFolderVideos(info.id, env, ctx);
    } catch (e) {
      reason = String((e && e.message) || "");
    }
    if (data && data.count) return htmlResponse(videoPage(data));
    return htmlResponse(page(SITE_NAME, folderProblemBox(info, data ? "empty" : reason)), 200);
  }

  const title = (await fetchTitle(info, ctx)) || info.label;
  return htmlResponse(viewerPage(info, title));
}

/** صفحة توضّح المشكلة بدل عرض صفحة تسجيل الدخول من Google */
function folderProblemBox(info, reason) {
  if (reason === "empty") {
    return messageBox("لا توجد فيديوهات في المجلد", "المجلد مقروء لكن ما فيه فيديوهات. ارفع الفيديوهات داخله ثم حدّث الصفحة بعد 5 دقائق.");
  }
  const steps = `
    <ol class="steps">
      <li>افتح المجلد في Google Drive من حسابك.</li>
      <li>اضغط <b>مشاركة</b> ← تحت "الوصول العام" اختر <b>أي شخص لديه الرابط</b>.</li>
      <li>تأكد أن الصلاحية <b>عارض</b> واضغط <b>تم</b>.</li>
      <li>انتظر دقيقة ثم حدّث هذه الصفحة.</li>
    </ol>
    <a class="btn ghost" href="${escapeHtml(info.open)}" target="_blank" rel="noopener">فتح المجلد في Google Drive</a>`;
  if (reason === "not_public") {
    return messageBox("المجلد غير مشارك للعامة", `Google يطلب تسجيل الدخول لأن المجلد خاص. لازم صاحب المجلد يفتح المشاركة:${steps}`);
  }
  return messageBox("تعذّر قراءة المجلد", `ما قدر الموقع يقرأ المجلد من Google Drive. غالباً السبب أن المجلد غير مشارك للعامة:${steps}`);
}

/* ---------------- قراءة محتويات المجلد ---------------- */

const VIDEO_EXT = /\.(mp4|m4v|mkv|mov|webm|avi|wmv|flv|3gp|3g2|mpe?g|ts|mts|m2ts|ogv)$/i;
const UA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36";
const MAX_SUBFOLDERS = 20; // أقصى عدد مجلدات فرعية تتم قراءتها
const MAX_DEPTH = 2;       // عمق المجلدات الفرعية

/** يجلب كل الفيديوهات داخل المجلد (ومجلداته الفرعية) مع تخزين مؤقت 5 دقائق */
async function getFolderVideos(folderId, env, ctx) {
  const cache = typeof caches !== "undefined" ? caches.default : null;
  const cacheKey = new Request(`https://folder-cache.internal/v3/${folderId}`);
  if (cache) {
    const hit = await cache.match(cacheKey);
    if (hit) return hit.json();
  }

  const root = await listFolder(folderId, env);
  const sections = [];
  let budget = MAX_SUBFOLDERS;

  async function walk(listing, name, depth) {
    const files = listing.entries.filter((e) => !e.isFolder);
    if (files.length) sections.push({ name, files });
    if (depth >= MAX_DEPTH) return;
    for (const f of listing.entries.filter((e) => e.isFolder)) {
      if (budget-- <= 0) break;
      try {
        const sub = await listFolder(f.id, env);
        await walk(sub, name ? `${name} / ${f.name}` : f.name, depth + 1);
      } catch { /* تجاهل المجلد الذي لا يمكن قراءته */ }
    }
  }
  await walk(root, "", 0);

  // نعرض الفيديوهات فقط، وإن لم نتعرف على أي فيديو نعرض كل الملفات
  const anyVideo = sections.some((s) => s.files.some((f) => f.isVideo));
  const collator = new Intl.Collator("ar", { numeric: true, sensitivity: "base" });
  const clean = sections
    .map((s) => ({
      name: s.name,
      files: (anyVideo ? s.files.filter((f) => f.isVideo) : s.files)
        .sort((a, b) => collator.compare(a.name, b.name))
        .map((f) => ({
          id: f.id,
          name: f.name,
          src: `/v/${f.id}`,
          thumb: `https://drive.google.com/thumbnail?id=${f.id}&sz=w320`,
          download: `/v/${f.id}?dl=1`,
          open: `https://drive.google.com/file/d/${f.id}/view`,
        })),
    }))
    .filter((s) => s.files.length);

  const data = {
    key: folderId,
    title: root.title || "",
    open: `https://drive.google.com/drive/folders/${folderId}`,
    openLabel: "المجلد",
    sections: clean,
    count: clean.reduce((n, s) => n + s.files.length, 0),
  };

  if (cache && ctx && data.count) {
    ctx.waitUntil(cache.put(cacheKey, new Response(JSON.stringify(data), {
      headers: { "Content-Type": "application/json", "Cache-Control": "public, max-age=300" },
    })));
  }
  return data;
}

/** يقرأ محتوى مجلد واحد: عبر Drive API إن وُجد مفتاح، وإلا من صفحة العرض العامة */
async function listFolder(folderId, env) {
  if (env && env.GOOGLE_API_KEY) return listFolderApi(folderId, env.GOOGLE_API_KEY);

  const res = await fetch(`https://drive.google.com/embeddedfolderview?id=${encodeURIComponent(folderId)}`, {
    headers: { "User-Agent": UA, "Accept-Language": "ar,en;q=0.8" },
    redirect: "follow",
  });
  const html = res.ok ? await res.text() : "";
  // المجلد الخاص يحوّل إلى صفحة تسجيل الدخول
  if (/accounts\.google\.com|ServiceLogin/i.test(res.url || "") ||
      (!/flip-entries|flip-entry/.test(html) && /accounts\.google\.com|ServiceLogin/i.test(html))) {
    throw new Error("not_public");
  }
  if (!res.ok) throw new Error("folder fetch failed: " + res.status);

  const t = html.match(/<title>([^<]*)<\/title>/i);
  const title = t ? decodeEntities(t[1]).replace(/\s*[-–]\s*Google\s+Drive.*$/i, "").trim() : "";

  const marks = [];
  const re = /id="entry-([\w-]+)"/g;
  let m;
  while ((m = re.exec(html))) marks.push({ id: m[1], i: m.index });

  const seen = new Set();
  const entries = [];
  marks.forEach((mk, k) => {
    if (seen.has(mk.id)) return;
    seen.add(mk.id);
    const chunk = html.slice(mk.i, k + 1 < marks.length ? marks[k + 1].i : mk.i + 5000);
    const nameM = chunk.match(/class="flip-entry-title"[^>]*>([^<]*)</);
    const hrefM = chunk.match(/href="([^"]+)"/);
    const href = hrefM ? decodeEntities(hrefM[1]) : "";
    const mime = (chunk.match(/\/type\/([\w.+-]+\/[\w.+-]+)/) || [])[1] || "";
    const name = nameM ? decodeEntities(nameM[1]).trim() : "";
    const isFolder = /\/folders\//.test(href) || /google-apps\.folder/.test(mime);
    entries.push({
      id: mk.id,
      name: name || mk.id,
      isFolder,
      isVideo: !isFolder && (/^video\//i.test(mime) || VIDEO_EXT.test(name)),
    });
  });

  return { title, entries };
}

async function listFolderApi(folderId, key) {
  const base = "https://www.googleapis.com/drive/v3/files";
  const common = `key=${encodeURIComponent(key)}&supportsAllDrives=true`;
  const meta = await fetch(`${base}/${encodeURIComponent(folderId)}?fields=name&${common}`).then((r) => (r.ok ? r.json() : {}));

  const entries = [];
  let pageToken = "";
  do {
    const q = encodeURIComponent(`'${folderId}' in parents and trashed = false`);
    const url = `${base}?q=${q}&fields=nextPageToken,files(id,name,mimeType)&pageSize=1000&includeItemsFromAllDrives=true&${common}${pageToken ? `&pageToken=${pageToken}` : ""}`;
    const res = await fetch(url);
    if (!res.ok) throw new Error("Drive API error: " + res.status);
    const j = await res.json();
    for (const f of j.files || []) {
      const isFolder = f.mimeType === "application/vnd.google-apps.folder";
      entries.push({ id: f.id, name: f.name, isFolder, isVideo: !isFolder && (/^video\//.test(f.mimeType) || VIDEO_EXT.test(f.name)) });
    }
    pageToken = j.nextPageToken || "";
  } while (pageToken);

  return { title: meta.name || "", entries };
}

/* ---------------- تمرير الفيديو (لتعزيز الصوت) ---------------- */

const VIDEO_MIME = {
  mp4: "video/mp4", m4v: "video/mp4", mov: "video/mp4", webm: "video/webm",
  mkv: "video/webm", ogv: "video/ogg", "3gp": "video/3gpp", ts: "video/mp2t",
};

/** يسمح فقط بفيديوهات المجلد/الملف المحدد في الموقع (ليس بروكسي مفتوحاً) */
async function findAllowedFile(id, env, ctx) {
  const info = parseDriveLink(await getCurrentLink(env));
  if (!info) return null;
  if (info.kind === "file") return info.id === id ? { id, name: "" } : null;
  if (info.kind !== "folder") return null;
  const data = await getFolderVideos(info.id, env, ctx);
  for (const s of data.sections) for (const f of s.files) if (f.id === id) return f;
  return null;
}

async function handleVideoProxy(request, env, ctx, id) {
  if (request.method !== "GET" && request.method !== "HEAD") return new Response(null, { status: 405 });
  let file = null;
  try { file = await findAllowedFile(id, env, ctx); } catch { file = null; }
  if (!file) return new Response("Not found", { status: 404 });
  return streamUpstream(
    request,
    `https://drive.usercontent.google.com/download?id=${encodeURIComponent(id)}&export=download&confirm=t`,
    file.name
  );
}

async function handleReleaseProxy(request, env, ctx, name) {
  if (request.method !== "GET" && request.method !== "HEAD") return new Response(null, { status: 405 });
  const release = getReleaseConfig(env);
  if (!release) return new Response("Not found", { status: 404 });
  let file = null;
  try {
    const data = await getReleaseVideos(release, env, ctx);
    for (const s of data.sections) for (const f of s.files) if (f.id === name) file = f;
  } catch { file = null; }
  if (!file) return new Response("Not found", { status: 404 });
  return streamUpstream(request, file.url, file.id);
}

/** يمرّر الفيديو مع دعم التقديم (Range) ويحدد سبب الفشل بدون صفحات Google */
async function streamUpstream(request, upstreamUrl, fileName) {
  const headers = new Headers({ "User-Agent": UA });
  const range = request.headers.get("Range");
  if (range) headers.set("Range", range);

  const upstream = await fetch(upstreamUrl, { method: request.method, headers, redirect: "follow" });
  const ct = upstream.headers.get("Content-Type") || "";

  if (!upstream.ok || ct.includes("text/html")) {
    let reason = "unavailable";
    const text = ct.includes("text/html") && request.method === "GET" ? await upstream.text() : "";
    if (/accounts\.google\.com|ServiceLogin/i.test(upstream.url + text) || upstream.status === 401 || upstream.status === 403) reason = "not_public";
    if (/quota|too many users|exceeded/i.test(text) || upstream.status === 429) reason = "quota";
    if (upstream.status === 404) reason = "not_found";
    return new Response("Video unavailable: " + reason, {
      status: 502,
      headers: { "X-Reason": reason, "Cache-Control": "no-store", "Content-Type": "text/plain; charset=utf-8" },
    });
  }

  const out = new Headers();
  for (const h of ["Content-Length", "Content-Range", "Last-Modified", "ETag"]) {
    const v = upstream.headers.get(h);
    if (v) out.set(h, v);
  }
  const ext = ((fileName || "").match(/\.([a-z0-9]+)$/i) || [])[1];
  out.set("Content-Type", (ext && VIDEO_MIME[ext.toLowerCase()]) || (ct.startsWith("video/") ? ct : "video/mp4"));
  out.set("Accept-Ranges", "bytes");
  const wantsDownload = new URL(request.url).searchParams.has("dl");
  out.set("Content-Disposition", wantsDownload
    ? `attachment; filename*=UTF-8''${encodeURIComponent(fileName || "video.mp4")}`
    : "inline");
  out.set("Cache-Control", "private, max-age=3600");
  out.set("X-Content-Type-Options", "nosniff");
  return new Response(upstream.body, { status: upstream.status, headers: out });
}

/* ---------------- فيديوهات GitHub Release ---------------- */

function getReleaseConfig(env) {
  const raw = String((env && env.GITHUB_RELEASE) || GITHUB_RELEASE || "").trim();
  if (!raw) return null;
  const m = raw.match(/^(?:https?:\/\/github\.com\/)?([\w.-]+)\/([\w.-]+)\/(?:releases\/tag\/)?([^/\s?#]+)\/?$/);
  return m ? { owner: m[1], repo: m[2], tag: safeDecode(m[3]) } : null;
}

/** قائمة فيديوهات الإصدار (مع تخزين مؤقت 10 دقائق ونسخة احتياطية أسبوع) */
async function getReleaseVideos(rel, env, ctx) {
  const cache = typeof caches !== "undefined" ? caches.default : null;
  const base = `https://release-cache.internal/v1/${rel.owner}/${rel.repo}/${encodeURIComponent(rel.tag)}`;
  const freshKey = new Request(base), staleKey = new Request(base + "/stale");
  if (cache) {
    const hit = await cache.match(freshKey);
    if (hit) return hit.json();
  }

  let rel_;
  try {
    rel_ = await fetchReleaseAssets(rel, env);
  } catch (e) {
    if (cache) {
      const stale = await cache.match(staleKey);
      if (stale) return stale.json();
    }
    throw e;
  }

  // أسماء الفيديوهات بالعربي من videos.json إن وُجد
  let manifest = [];
  const man = rel_.assets.find((a) => a.name.toLowerCase() === "videos.json");
  if (man) {
    try {
      const r = await fetch(man.url, { headers: { "User-Agent": UA }, redirect: "follow" });
      if (r.ok) manifest = await r.json();
    } catch { manifest = []; }
  }
  const meta = {};
  (Array.isArray(manifest) ? manifest : []).forEach((m, i) => { if (m && m.file) meta[m.file] = { ...m, order: i }; });

  const collator = new Intl.Collator("ar", { numeric: true, sensitivity: "base" });
  const videos = rel_.assets
    .filter((a) => VIDEO_EXT.test(a.name))
    .map((a) => {
      const m = meta[a.name] || {};
      return {
        id: a.name,
        name: m.title || a.label || a.name,
        section: m.section || "",
        order: m.order ?? Infinity,
        url: a.url,
      };
    })
    .sort((a, b) => (a.order - b.order) || collator.compare(a.id, b.id));

  const sections = [];
  for (const v of videos) {
    let s = sections.find((x) => x.name === v.section);
    if (!s) sections.push((s = { name: v.section, files: [] }));
    const src = "/r/" + encodeURIComponent(v.id);
    s.files.push({ id: v.id, name: v.name, url: v.url, src, thumb: "", download: src + "?dl=1", open: "" });
  }

  const data = {
    key: `${rel.owner}/${rel.repo}/${rel.tag}`,
    title: rel_.title || SITE_NAME,
    open: "",
    openLabel: "",
    sections,
    count: videos.length,
  };

  if (cache && ctx && data.count) {
    const body = JSON.stringify(data);
    ctx.waitUntil(Promise.all([
      cache.put(freshKey, new Response(body, { headers: { "Content-Type": "application/json", "Cache-Control": "public, max-age=600" } })),
      cache.put(staleKey, new Response(body, { headers: { "Content-Type": "application/json", "Cache-Control": "public, max-age=604800" } })),
    ]));
  }
  return data;
}

async function fetchReleaseAssets(rel, env) {
  const h = { "User-Agent": "drive-viewer-worker", Accept: "application/vnd.github+json" };
  if (env && env.GITHUB_TOKEN) h.Authorization = "Bearer " + env.GITHUB_TOKEN;
  const api = await fetch(`https://api.github.com/repos/${rel.owner}/${rel.repo}/releases/tags/${encodeURIComponent(rel.tag)}`, { headers: h });
  if (api.ok) {
    const j = await api.json();
    return {
      title: j.name || "",
      assets: (j.assets || []).map((a) => ({ name: a.name, label: a.label || "", url: a.browser_download_url })),
    };
  }
  // احتياط إذا تجاوزنا حد GitHub API: نقرأ صفحة الملفات العامة
  const page_ = await fetch(`https://github.com/${rel.owner}/${rel.repo}/releases/expanded_assets/${encodeURIComponent(rel.tag)}`, {
    headers: { "User-Agent": UA },
  });
  if (!page_.ok) throw new Error(`release not found (${api.status}/${page_.status})`);
  const html = await page_.text();
  const assets = [];
  const re = /href="(\/[^"]+\/releases\/download\/[^"]+)"/g;
  let m;
  while ((m = re.exec(html))) {
    const href = decodeEntities(m[1]);
    const name = safeDecode(href.split("/").pop());
    if (!assets.some((a) => a.name === name)) assets.push({ name, label: "", url: "https://github.com" + href });
  }
  return { title: "", assets };
}

function safeDecode(s) {
  try { return decodeURIComponent(s); } catch { return s; }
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
  shrink: `<path d="M4 14h6v6M20 10h-6V4M14 10l7-7M3 21l7-7"/>`,
  close: `<path d="M18 6L6 18M6 6l12 12"/>`,
  volume: `<polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><path d="M15.5 8.5a5 5 0 0 1 0 7M19 5a10 10 0 0 1 0 14"/>`,
  alert: `<circle cx="12" cy="12" r="10"/><path d="M12 7v6M12 17h.01"/>`,
  play: `<polygon points="6 4 20 12 6 20 6 4"/>`,
  arrowR: `<path d="M5 12h14M13 6l6 6-6 6"/>`,
  arrowL: `<path d="M19 12H5M11 6l-6 6 6 6"/>`,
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

/* ---------------- صفحة الفيديوهات ---------------- */

function videoPage(data) {
  const title = data.title || SITE_NAME;
  const safeTitle = escapeHtml(title);
  const clientSections = data.sections.map((s) => ({
    name: s.name,
    files: s.files.map((f) => ({ id: f.id, name: f.name, src: f.src, thumb: f.thumb || "", download: f.download || "", open: f.open || "" })),
  }));
  const json = JSON.stringify({ key: data.key || "", sections: clientSections })
    .replace(/</g, "\\u003c").replace(/\u2028/g, "\\u2028").replace(/\u2029/g, "\\u2029");

  const body = `
  <header class="topbar">
    <div class="file-meta">
      <span class="file-icon">${icon("play", 22)}</span>
      <div class="file-text">
        <h1 title="${safeTitle}">${safeTitle}</h1>
        <span class="muted small">${data.count} فيديو</span>
      </div>
    </div>
    <nav class="actions">
      <button class="btn ghost" id="shareBtn" type="button" title="نسخ رابط الفيديو الحالي">${icon("share")}<span>مشاركة</span></button>
      ${data.open ? `<a class="btn ghost" href="${escapeHtml(data.open)}" target="_blank" rel="noopener" title="فتح المصدر">${icon("external")}<span>${escapeHtml(data.openLabel || "المصدر")}</span></a>` : ""}
    </nav>
  </header>

  <div class="vlayout">
    <section class="player-col">
      <div class="player" id="player">
        <div class="loader" id="loader"><div class="spinner"></div><p>جاري تحميل الفيديو…</p></div>
        <video id="vplayer" controls playsinline preload="metadata" controlsList="nodownload nofullscreen"></video>
        <div class="perr" id="perr">
          ${icon("alert", 36)}
          <p id="perrMsg"></p>
          <div class="perr-actions">
            <button class="btn primary" id="perrRetry" type="button">إعادة المحاولة</button>
            <a class="btn ghost" id="perrOpen" target="_blank" rel="noopener">فتح في Google Drive</a>
          </div>
        </div>
        <div class="fs-boost">${icon("volume")}<input type="range" class="boost-range" min="100" max="400" step="10" value="100" aria-label="تعزيز الصوت"><span class="boost-val">100%</span></div>
        <button class="fs-close" id="fsClose" type="button" title="تصغير الشاشة">${icon("close", 22)}</button>
      </div>
      <div class="now">
        <div class="now-text">
          <span class="muted small" id="vindex"></span>
          <h2 id="vtitle"></h2>
        </div>
        <div class="now-actions">
          <button class="btn" id="prevBtn" type="button">${icon("arrowR")}<span>السابق</span></button>
          <button class="btn primary" id="nextBtn" type="button"><span>التالي</span>${icon("arrowL")}</button>
          <button class="btn" id="fsBtn" type="button" title="تكبير الشاشة (F)">${icon("expand")}<span>تكبير</span></button>
          <a class="btn ghost" id="dlBtn" title="تحميل">${icon("download")}<span>تحميل</span></a>
        </div>
      </div>
      <div class="boost-row" id="boostRow">
        <span class="boost-label">${icon("volume")}<span>تعزيز الصوت</span></span>
        <input type="range" class="boost-range" min="100" max="400" step="10" value="100" aria-label="تعزيز الصوت">
        <span class="boost-val">100%</span>
      </div>
    </section>

    <aside class="playlist">
      <div class="pl-head">
        <input id="search" type="search" placeholder="ابحث عن فيديو…" autocomplete="off">
      </div>
      <div class="pl-list" id="list"></div>
    </aside>
  </div>

  <div class="toast" id="toast"></div>

  <script>
  (function () {
    var DATA = ${json};
    var items = [];
    DATA.sections.forEach(function (s) {
      s.files.forEach(function (f) {
        items.push({ id: f.id, name: f.name, section: s.name, src: f.src, thumb: f.thumb, download: f.download, open: f.open });
      });
    });

    var loader = document.getElementById("loader");
    var list = document.getElementById("list");
    var vtitle = document.getElementById("vtitle");
    var vindex = document.getElementById("vindex");
    var dlBtn = document.getElementById("dlBtn");
    var search = document.getElementById("search");
    var toast = document.getElementById("toast");
    var video = document.getElementById("vplayer");
    var player = document.getElementById("player");
    var perr = document.getElementById("perr");
    var perrMsg = document.getElementById("perrMsg");
    var perrOpen = document.getElementById("perrOpen");
    var watchedKey = "watched_" + DATA.key;
    var watched = {};
    try { watched = JSON.parse(localStorage.getItem(watchedKey) || "{}"); } catch (e) {}
    var current = -1;
    var buttons = [];
    var loadTimer = null;

    function prettyName(n) { return n.replace(/\\.[a-z0-9]{2,5}$/i, ""); }

    function showToast(msg) {
      toast.textContent = msg; toast.classList.add("show");
      clearTimeout(showToast.t); showToast.t = setTimeout(function () { toast.classList.remove("show"); }, 2200);
    }

    // بناء القائمة
    var multi = DATA.sections.length > 1;
    var lastSection = null;
    items.forEach(function (it, i) {
      if (multi && it.section !== lastSection) {
        lastSection = it.section;
        var h = document.createElement("div");
        h.className = "pl-section";
        h.textContent = it.section || "الرئيسية";
        list.appendChild(h);
      }
      var b = document.createElement("button");
      b.type = "button";
      b.className = "pl-item";

      var th = document.createElement("div");
      th.className = "pl-thumb";
      if (it.thumb) {
        var img = document.createElement("img");
        img.loading = "lazy";
        img.alt = "";
        img.referrerPolicy = "no-referrer";
        img.src = it.thumb;
        img.onerror = function () { img.remove(); };
        th.appendChild(img);
      }
      var num = document.createElement("span");
      num.className = "pl-num";
      num.textContent = i + 1;
      th.appendChild(num);

      var tx = document.createElement("div");
      tx.className = "pl-text";
      var nm = document.createElement("span");
      nm.className = "pl-name";
      nm.textContent = prettyName(it.name);
      var st = document.createElement("span");
      st.className = "pl-status";
      tx.appendChild(nm);
      tx.appendChild(st);

      b.appendChild(th);
      b.appendChild(tx);
      b.addEventListener("click", function () { play(i, true, true); });
      list.appendChild(b);
      buttons.push(b);
      it.el = b; it.status = st;
      refreshStatus(i);
    });

    function refreshStatus(i) {
      var it = items[i];
      var w = !!watched[it.id];
      it.el.classList.toggle("watched", w);
      it.status.textContent = i === current ? "▶ يعرض الآن" : (w ? "✓ تمت المشاهدة" : "");
    }

    // ===== رسائل الخطأ (بدل صفحة تسجيل الدخول) =====
    var MSG = {
      not_public: "هذا الفيديو غير مشارك للعامة في Google Drive. صاحب المجلد لازم يختار «أي شخص لديه الرابط ← عارض».",
      quota: "Google Drive أوقف تحميل هذا الفيديو مؤقتاً بسبب كثرة المشاهدات. جرّب بعد عدة ساعات.",
      not_found: "الفيديو غير موجود — ربما حُذف أو تغيّر مكانه.",
      unsupported: "صيغة هذا الفيديو لا يشغّلها المتصفح. الأفضل تحويله إلى MP4.",
      network: "تعذّر تحميل الفيديو. تأكد من الاتصال واضغط «إعادة المحاولة».",
    };

    function hideError() { perr.classList.remove("show"); }
    function showError(key, it) {
      clearTimeout(loadTimer);
      loader.classList.add("hidden");
      perrMsg.textContent = MSG[key] || MSG.network;
      if (it && it.open) { perrOpen.href = it.open; perrOpen.style.display = ""; }
      else perrOpen.style.display = "none";
      perr.classList.add("show");
    }
    function diagnose(it, code) {
      if (items[current] !== it) return;
      fetch(it.src, { headers: { Range: "bytes=0-0" } }).then(function (r) {
        if (items[current] !== it) return;
        var reason = r.headers.get("X-Reason");
        if (r.ok) reason = code === 2 ? "network" : "unsupported";
        showError(reason || "network", it);
      }).catch(function () { showError("network", it); });
    }

    function loadVideo(it, autoplay) {
      clearTimeout(loadTimer);
      hideError();
      loader.classList.remove("hidden");
      video.src = it.src;
      video.load();
      if (autoplay) { ensureAudio(); var pr = video.play(); if (pr && pr.catch) pr.catch(function () {}); }
      loadTimer = setTimeout(function () { if (video.readyState < 1) diagnose(it, 0); }, 30000);
    }

    video.addEventListener("error", function () {
      if (!video.getAttribute("src")) return;
      clearTimeout(loadTimer);
      diagnose(items[current], video.error ? video.error.code : 0);
    });
    video.addEventListener("loadedmetadata", function () {
      clearTimeout(loadTimer);
      if (video.videoWidth === 0 && video.videoHeight === 0) return showError("unsupported", items[current]);
      loader.classList.add("hidden");
    });
    video.addEventListener("loadeddata", function () { loader.classList.add("hidden"); });
    video.addEventListener("ended", function () { if (current < items.length - 1) play(current + 1, false, true); });
    document.getElementById("perrRetry").addEventListener("click", function () { loadVideo(items[current], true); });

    // ===== تعزيز الصوت (Web Audio) =====
    var ranges = Array.prototype.slice.call(document.querySelectorAll(".boost-range"));
    var vals = Array.prototype.slice.call(document.querySelectorAll(".boost-val"));
    var boost = 1;
    try { boost = Math.min(4, Math.max(1, parseFloat(localStorage.getItem("boost") || "1") || 1)); } catch (e) {}
    var actx = null, gainNode = null;

    function ensureAudio() {
      var AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return;
      if (!actx) {
        try {
          actx = new AC();
          var src = actx.createMediaElementSource(video);
          gainNode = actx.createGain();
          var limiter = actx.createDynamicsCompressor(); // يقلل التشويش عند الرفع العالي
          limiter.threshold.value = -3;
          limiter.knee.value = 6;
          limiter.ratio.value = 12;
          limiter.attack.value = 0.003;
          limiter.release.value = 0.25;
          src.connect(gainNode);
          gainNode.connect(limiter);
          limiter.connect(actx.destination);
          gainNode.gain.value = boost;
        } catch (e) { actx = null; gainNode = null; return; }
      }
      if (actx.state === "suspended") actx.resume();
    }

    function applyBoost() {
      var pct = Math.round(boost * 100);
      ranges.forEach(function (r) { r.value = pct; });
      vals.forEach(function (v) { v.textContent = pct + "%"; v.classList.toggle("hot", pct > 100); });
      if (gainNode) gainNode.gain.setTargetAtTime(boost, actx.currentTime, 0.05);
    }
    function setBoost(pct) {
      boost = Math.min(400, Math.max(100, pct)) / 100;
      try { localStorage.setItem("boost", String(boost)); } catch (e) {}
      ensureAudio();
      applyBoost();
    }
    ranges.forEach(function (r) {
      r.addEventListener("input", function () { setBoost(parseInt(r.value, 10)); });
    });
    video.addEventListener("play", ensureAudio);
    document.addEventListener("click", function () { if (actx && actx.state === "suspended") actx.resume(); });
    applyBoost();

    function play(i, scroll, autoplay) {
      if (i < 0 || i >= items.length) return;
      var prev = current;
      current = i;
      var it = items[i];
      loadVideo(it, !!autoplay);
      vtitle.textContent = prettyName(it.name);
      vindex.textContent = "فيديو " + (i + 1) + " من " + items.length + (it.section ? " — " + it.section : "");
      if (it.download) { dlBtn.href = it.download; dlBtn.style.display = ""; } else dlBtn.style.display = "none";
      document.title = prettyName(it.name) + " | " + ${JSON.stringify(title).replace(/</g, "\\u003c")};
      buttons.forEach(function (b) { b.classList.remove("active"); });
      it.el.classList.add("active");
      watched[it.id] = 1;
      try { localStorage.setItem(watchedKey, JSON.stringify(watched)); } catch (e) {}
      if (prev >= 0) refreshStatus(prev);
      refreshStatus(i);
      document.getElementById("prevBtn").disabled = i === 0;
      document.getElementById("nextBtn").disabled = i === items.length - 1;
      var h = "#v=" + encodeURIComponent(it.id);
      if (location.hash !== h) history.replaceState(null, "", h);
      if (scroll) {
        if (window.innerWidth <= 900) player.scrollIntoView({ behavior: "smooth", block: "start" });
      } else {
        it.el.scrollIntoView({ block: "nearest" });
      }
    }

    document.getElementById("prevBtn").addEventListener("click", function () { play(current - 1, true, true); });
    document.getElementById("nextBtn").addEventListener("click", function () { play(current + 1, true, true); });

    search.addEventListener("input", function () {
      var q = search.value.trim().toLowerCase();
      items.forEach(function (it) {
        it.el.style.display = !q || it.name.toLowerCase().indexOf(q) !== -1 ? "" : "none";
      });
      list.querySelectorAll(".pl-section").forEach(function (h) { h.style.display = q ? "none" : ""; });
    });

    document.getElementById("shareBtn").addEventListener("click", function () {
      var link = location.href;
      if (navigator.share) {
        navigator.share({ title: document.title, url: link }).catch(function () {});
      } else if (navigator.clipboard) {
        navigator.clipboard.writeText(link).then(function () { showToast("تم نسخ رابط الفيديو ✓"); });
      } else {
        prompt("انسخ الرابط:", link);
      }
    });

    // ===== تكبير الشاشة =====
    var fsBtn = document.getElementById("fsBtn");
    var ICON_EXPAND = ${JSON.stringify(icon("expand"))};
    var ICON_SHRINK = ${JSON.stringify(icon("shrink"))};
    var nativeFs = !!(document.fullscreenEnabled || document.webkitFullscreenEnabled);

    function isFs() {
      return !!(document.fullscreenElement || document.webkitFullscreenElement) || player.classList.contains("pseudo-fs");
    }
    function updateFsBtn() {
      var on = isFs();
      fsBtn.innerHTML = (on ? ICON_SHRINK : ICON_EXPAND) + "<span>" + (on ? "تصغير" : "تكبير") + "</span>";
      fsBtn.title = on ? "تصغير الشاشة (Esc)" : "تكبير الشاشة (F)";
    }
    function enterFs() {
      if (nativeFs) {
        var req = player.requestFullscreen || player.webkitRequestFullscreen;
        Promise.resolve(req.call(player)).then(function () {
          // على الجوال: تدوير الشاشة بالعرض إن أمكن
          if (screen.orientation && screen.orientation.lock && window.innerWidth < 900) {
            screen.orientation.lock("landscape").catch(function () {});
          }
        }).catch(function () { pseudoFs(true); });
      } else {
        pseudoFs(true); // آيفون: تكبير داخل الصفحة
      }
    }
    function exitFs() {
      if (player.classList.contains("pseudo-fs")) return pseudoFs(false);
      if (screen.orientation && screen.orientation.unlock) { try { screen.orientation.unlock(); } catch (e) {} }
      var ex = document.exitFullscreen || document.webkitExitFullscreen;
      if (ex) ex.call(document);
    }
    function pseudoFs(on) {
      player.classList.toggle("pseudo-fs", on);
      document.body.classList.toggle("no-scroll", on);
      updateFsBtn();
    }
    function toggleFs() { isFs() ? exitFs() : enterFs(); }

    fsBtn.addEventListener("click", toggleFs);
    document.getElementById("fsClose").addEventListener("click", exitFs);
    video.addEventListener("dblclick", toggleFs);
    document.addEventListener("fullscreenchange", updateFsBtn);
    document.addEventListener("webkitfullscreenchange", updateFsBtn);

    document.addEventListener("keydown", function (e) {
      if (e.target === search) return;
      if (e.key === "f" || e.key === "F" || e.key === "ب") { e.preventDefault(); toggleFs(); return; }
      if (e.key === "Escape" && player.classList.contains("pseudo-fs")) { pseudoFs(false); return; }
      if (e.target === video) return; // الأسهم داخل المشغل للتقديم والتأخير
      if (e.key === "+" || e.key === "=") { setBoost(Math.round(boost * 100) + 10); showToast("تعزيز الصوت: " + Math.round(boost * 100) + "%"); return; }
      if (e.key === "-" || e.key === "_") { setBoost(Math.round(boost * 100) - 10); showToast("تعزيز الصوت: " + Math.round(boost * 100) + "%"); return; }
      if (e.key === "ArrowLeft") play(current + 1, false, true);   // الاتجاه عربي: اليسار = التالي
      if (e.key === "ArrowRight") play(current - 1, false, true);
    });

    // البداية: الفيديو الموجود في الرابط أو أول فيديو
    var start = 0;
    var mh = location.hash.match(/v=([^&]+)/);
    if (mh) {
      var want = decodeURIComponent(mh[1]);
      for (var k = 0; k < items.length; k++) if (items[k].id === want) { start = k; break; }
    }
    play(start, false);
  })();
  </script>`;
  return page(title + " | " + SITE_NAME, body, "video-page");
}

function messageBox(heading, text) {
  return `<div class="card center"><h1>${heading}</h1><div class="muted">${text}</div></div>`;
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


/* صفحة الفيديوهات */
.video-page{min-height:100vh}
.video-page .topbar{position:sticky;top:0;z-index:5}
.vlayout{display:grid;grid-template-columns:minmax(0,1fr) 380px;gap:18px;padding:18px;max-width:1600px;margin:0 auto}
.player{position:relative;width:100%;aspect-ratio:16/9;background:#000;border-radius:var(--radius);overflow:hidden;
  border:1px solid var(--border);box-shadow:0 20px 50px rgba(0,0,0,.35);scroll-margin-top:80px}
.player iframe{position:absolute;inset:0;width:100%;height:100%;border:0}
.player .loader{background:#000}
.player video{position:absolute;inset:0;width:100%;height:100%;background:#000}
.perr{position:absolute;inset:0;z-index:2;display:none;flex-direction:column;align-items:center;justify-content:center;gap:14px;
  padding:24px;text-align:center;background:rgba(10,13,22,.94);color:var(--text)}
.perr.show{display:flex}
.perr svg{color:#ffb547}
.perr p{max-width:520px;line-height:1.8}
.perr-actions{display:flex;gap:8px;flex-wrap:wrap;justify-content:center}
.steps{text-align:right;margin:14px 0 18px;padding-right:22px;line-height:2}
.boost-row{display:flex;align-items:center;gap:12px;flex-wrap:wrap;margin-top:12px;padding:10px 14px;
  background:var(--panel);border:1px solid var(--border);border-radius:12px}
.boost-label{display:inline-flex;align-items:center;gap:6px;font-weight:700;font-size:.92rem}
.boost-row input[type=range]{flex:1;min-width:140px;accent-color:var(--accent);cursor:pointer}
.boost-val{min-width:52px;text-align:center;font-weight:700;font-variant-numeric:tabular-nums}
.boost-val.hot{color:#ffb547}
.fs-boost{display:none;position:absolute;top:12px;right:12px;z-index:3;align-items:center;gap:8px;padding:6px 12px;
  border-radius:999px;background:rgba(0,0,0,.6);color:#fff;border:1px solid rgba(255,255,255,.25);opacity:.45;transition:opacity .2s}
.fs-boost:hover,.fs-boost:focus-within{opacity:1}
.fs-boost input{width:130px;accent-color:var(--accent)}
.player:fullscreen .fs-boost,.player:-webkit-full-screen .fs-boost,.player.pseudo-fs .fs-boost{display:flex}
.player:fullscreen{aspect-ratio:auto;width:100%;height:100%;border:0;border-radius:0}
.player:-webkit-full-screen{aspect-ratio:auto;width:100%;height:100%;border:0;border-radius:0}
.player.pseudo-fs{position:fixed;inset:0;z-index:100;width:100vw;height:100vh;height:100dvh;aspect-ratio:auto;border:0;border-radius:0}
.no-scroll{overflow:hidden}
.fs-close{display:none;position:absolute;top:12px;left:12px;z-index:3;width:42px;height:42px;border-radius:50%;
  border:1px solid rgba(255,255,255,.25);background:rgba(0,0,0,.6);color:#fff;cursor:pointer;place-items:center}
.fs-close:hover{background:rgba(0,0,0,.85)}
.player:fullscreen .fs-close,.player:-webkit-full-screen .fs-close,.player.pseudo-fs .fs-close{display:grid}
.now{display:flex;align-items:center;justify-content:space-between;gap:12px;flex-wrap:wrap;margin-top:14px}
.now-text{min-width:0;flex:1}
.now h2{font-size:1.15rem;font-weight:700;word-break:break-word}
.now-actions{display:flex;gap:8px;flex-wrap:wrap}
.btn:disabled{opacity:.4;cursor:not-allowed}
.playlist{background:var(--panel);border:1px solid var(--border);border-radius:var(--radius);display:flex;flex-direction:column;
  position:sticky;top:90px;max-height:calc(100vh - 110px);overflow:hidden}
.pl-head{padding:12px;border-bottom:1px solid var(--border)}
.pl-head input{width:100%;padding:10px 12px;border-radius:10px;border:1px solid var(--border);background:var(--bg);color:var(--text);font:inherit}
.pl-head input:focus{outline:2px solid var(--accent);border-color:transparent}
.pl-list{overflow-y:auto;padding:8px;display:flex;flex-direction:column;gap:4px}
.pl-section{font-size:.8rem;color:var(--muted);font-weight:700;padding:10px 8px 4px}
.pl-item{display:flex;align-items:center;gap:10px;width:100%;padding:8px;border-radius:10px;border:1px solid transparent;
  background:transparent;color:var(--text);font:inherit;text-align:right;cursor:pointer;transition:background .15s}
.pl-item:hover{background:var(--panel-2)}
.pl-item.active{background:rgba(79,140,255,.15);border-color:var(--accent)}
.pl-thumb{position:relative;flex-shrink:0;width:120px;aspect-ratio:16/9;border-radius:8px;overflow:hidden;
  background:linear-gradient(135deg,#24304d,#1a2238)}
.pl-thumb::before{content:"";position:absolute;inset:0;margin:auto;width:0;height:0;border-style:solid;
  border-width:9px 0 9px 15px;border-color:transparent transparent transparent rgba(255,255,255,.7)}
.pl-thumb img{position:absolute;inset:0;width:100%;height:100%;object-fit:cover}
.pl-num{position:absolute;bottom:4px;right:4px;background:rgba(0,0,0,.75);color:#fff;font-size:.72rem;padding:0 6px;border-radius:6px}
.pl-text{display:flex;flex-direction:column;min-width:0;gap:2px}
.pl-name{font-size:.9rem;line-height:1.4;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow:hidden}
.pl-status{font-size:.75rem;color:var(--muted)}
.pl-item.active .pl-status{color:var(--accent)}
.pl-item.watched:not(.active) .pl-name{color:var(--muted)}

@media (max-width:900px){
  .vlayout{grid-template-columns:1fr;padding:0;gap:0}
  .player{border-radius:0;border:0}
  .now{padding:12px 14px;margin:0}
  .now-text{flex-basis:100%}
  .now-actions{width:100%}
  .now-actions .btn{flex:1;justify-content:center}
  .boost-row{margin:0 14px 12px}
  .playlist{position:static;max-height:none;border-radius:0;border-left:0;border-right:0}
}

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
