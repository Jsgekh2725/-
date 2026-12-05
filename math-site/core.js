/* =========================================================
   النواة: التخزين، الواجهة المشتركة، الأيقونات، عرض الرياضيات، الشارات
   ========================================================= */
(function () {
  "use strict";

  /* ---------------- الأيقونات ---------------- */
  var ICONS = {
    home: '<path d="M3 10.5 12 3l9 7.5"/><path d="M5 9.5V21h14V9.5"/><path d="M10 21v-6h4v6"/>',
    book: '<path d="M2 4h6a4 4 0 0 1 4 4v13a3 3 0 0 0-3-3H2z"/><path d="M22 4h-6a4 4 0 0 0-4 4v13a3 3 0 0 1 3-3h7z"/>',
    target: '<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="5"/><circle cx="12" cy="12" r="1.5"/>',
    clipboard: '<rect x="5" y="4" width="14" height="18" rx="2"/><path d="M9 4V2.5h6V4"/><path d="m9 13 2 2 4-4"/>',
    sigma: '<path d="M18 4H6l6 8-6 8h12"/>',
    trophy: '<path d="M8 21h8M12 17v4M7 4h10v5a5 5 0 0 1-10 0z"/><path d="M17 5h3v2a3 3 0 0 1-3 3M7 5H4v2a3 3 0 0 0 3 3"/>',
    moon: '<path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z"/>',
    sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>',
    star: '<path d="m12 2.5 2.9 6 6.6.9-4.8 4.6 1.2 6.5L12 17.4l-5.9 3.1 1.2-6.5L2.5 9.4l6.6-.9z"/>',
    search: '<circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/>',
    chevL: '<path d="m15 18-6-6 6-6"/>',
    chevR: '<path d="m9 18 6-6-6-6"/>',
    arrowL: '<path d="M19 12H5M12 19l-7-7 7-7"/>',
    arrowR: '<path d="M5 12h14M12 5l7 7-7 7"/>',
    check: '<path d="M20 6 9 17l-5-5"/>',
    x: '<path d="M18 6 6 18M6 6l12 12"/>',
    checkCircle: '<circle cx="12" cy="12" r="9"/><path d="m8 12 3 3 5-6"/>',
    xCircle: '<circle cx="12" cy="12" r="9"/><path d="m15 9-6 6M9 9l6 6"/>',
    clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
    refresh: '<path d="M3 12a9 9 0 0 1 15.5-6.3L21 8"/><path d="M21 3v5h-5"/><path d="M21 12a9 9 0 0 1-15.5 6.3L3 16"/><path d="M3 21v-5h5"/>',
    copy: '<rect x="9" y="9" width="12" height="12" rx="2"/><path d="M5 15H4a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1h10a1 1 0 0 1 1 1v1"/>',
    bulb: '<path d="M9 18h6M10 22h4M12 2a7 7 0 0 0-4 12.7V17h8v-2.3A7 7 0 0 0 12 2z"/>',
    alert: '<path d="M12 3 2 20h20z"/><path d="M12 10v4M12 17h.01"/>',
    flame: '<path d="M12 22c4 0 7-3 7-7 0-4-3-6-4-9-1 2-2 3-4 3 0-2-1-4-3-6 0 4-3 6-3 11 0 4 3 8 7 8z"/>',
    play: '<path d="M7 4v16l13-8z"/>',
    flag: '<path d="M5 22V4M5 4h11l-2 4 2 4H5"/>',
    crown: '<path d="m3 7 4.5 4L12 4l4.5 7L21 7l-2 12H5z"/>',
    award: '<circle cx="12" cy="9" r="6"/><path d="m8.5 14-1.5 8 5-3 5 3-1.5-8"/>',
    calendar: '<rect x="3" y="5" width="18" height="16" rx="2"/><path d="M3 10h18M8 3v4M16 3v4"/>',
    chart: '<path d="M4 20V10M10 20V4M16 20v-7M22 20H2"/>',
    percent: '<path d="M19 5 5 19"/><circle cx="7" cy="7" r="2.5"/><circle cx="17" cy="17" r="2.5"/>',
    triangle: '<path d="M12 3 2 21h20z"/>',
    ratio: '<circle cx="12" cy="5" r="1.6"/><circle cx="12" cy="19" r="1.6"/><path d="M4 12h16"/>',
    grid: '<rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/>',
    info: '<circle cx="12" cy="12" r="9"/><path d="M12 11v6M12 7.5h.01"/>',
    eye: '<path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>',
    trash: '<path d="M3 6h18M8 6V4h8v2M6 6l1 15h10l1-15"/>',
    shuffle: '<path d="M16 3h5v5M4 20 21 3M21 16v5h-5M15 15l6 6M4 4l5 5"/>',
    list: '<path d="M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01"/>',
    heart: '<path d="M12 21s-8-5.5-8-11a4.5 4.5 0 0 1 8-2.8A4.5 4.5 0 0 1 20 10c0 5.5-8 11-8 11z"/>',
    rocket: '<path d="M12 15l-3-3a13 13 0 0 1 10-9 13 13 0 0 1-9 10z"/><path d="M9 12H5l3-4h4M12 15v4l4-3v-4"/><path d="M6 16c-1.5 1.5-2 4-2 4s2.5-.5 4-2"/>'
  };
  function icon(name, cls) {
    return '<svg class="' + (cls || "") + '" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + (ICONS[name] || "") + "</svg>";
  }

  /* ---------------- أدوات ---------------- */
  function $(sel, root) { return (root || document).querySelector(sel); }
  function $$(sel, root) { return Array.prototype.slice.call((root || document).querySelectorAll(sel)); }
  function esc(s) { return String(s).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
  function param(name) {
    var m = new RegExp("[?&]" + name + "=([^&#]*)").exec(location.search);
    return m ? decodeURIComponent(m[1]) : null;
  }
  function todayKey(d) {
    d = d || new Date();
    return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2);
  }
  function fmtDate(iso) {
    try { return new Date(iso).toLocaleDateString("ar-SA-u-nu-latn", { year: "numeric", month: "long", day: "numeric" }); }
    catch (e) { return String(iso).slice(0, 10); }
  }
  function lessonById(id) { id = +id; for (var i = 0; i < window.LESSONS.length; i++) if (window.LESSONS[i].id === id) return window.LESSONS[i]; return null; }
  function lessonUrl(id) { return "lesson-" + id + ".html"; }

  /* ---------------- التخزين (LocalStorage مع بديل آمن) ---------------- */
  var KEY = "riyadiyat-2m-v1";
  var memory = null;
  var canStore = (function () {
    try { var k = "__t"; localStorage.setItem(k, "1"); localStorage.removeItem(k); return true; } catch (e) { return false; }
  })();
  function defaults() {
    return {
      completed: {}, read: {}, quiz: {}, quizAttempts: 0,
      totalCorrect: 0, totalAnswered: 0,
      lastLesson: null, lastTime: null, favorites: [], badges: {},
      practice: { answered: 0, correct: 0 }, daily: {}, reviews: []
    };
  }
  function load() {
    if (memory) return memory;
    var s = null;
    if (canStore) { try { s = JSON.parse(localStorage.getItem(KEY) || "null"); } catch (e) { s = null; } }
    var d = defaults();
    if (s && typeof s === "object") { for (var k in d) if (s[k] === undefined) s[k] = d[k]; }
    else s = d;
    memory = s;
    return s;
  }
  function save(s) {
    memory = s;
    if (canStore) { try { localStorage.setItem(KEY, JSON.stringify(s)); } catch (e) { /* الذاكرة ممتلئة: نكمل بالذاكرة المؤقتة */ } }
  }
  var Store = {
    get: load,
    update: function (fn) { var s = load(); fn(s); save(s); return s; },
    reset: function () { memory = defaults(); save(memory); },
    persistent: canStore
  };
  window.addEventListener("storage", function (e) { if (e.key === KEY) memory = null; });

  /* إحصاءات مشتقة */
  function completedCount(s) { s = s || load(); return Object.keys(s.completed).filter(function (k) { return s.completed[k]; }).length; }
  function avgScore(s) {
    s = s || load();
    var ks = Object.keys(s.quiz);
    if (!ks.length) return null;
    var sum = 0;
    ks.forEach(function (k) { sum += s.quiz[k].best * 10; });
    return Math.round(sum / ks.length);
  }
  function isFav(id) { return load().favorites.indexOf(+id) > -1; }
  function toggleFav(id) {
    id = +id;
    var on;
    Store.update(function (s) {
      var i = s.favorites.indexOf(id);
      if (i > -1) { s.favorites.splice(i, 1); on = false; } else { s.favorites.push(id); on = true; }
    });
    toast(on ? "أُضيف الدرس إلى المفضلة" : "أُزيل الدرس من المفضلة", "star");
    return on;
  }
  function markComplete(id, val) {
    var was = !!load().completed[id];
    Store.update(function (s) { if (val === false) delete s.completed[id]; else s.completed[id] = true; });
    if (!was && val !== false) checkBadges();
  }

  /* ---------------- الوضع الليلي ---------------- */
  function currentTheme() { return document.documentElement.getAttribute("data-theme") === "dark" ? "dark" : "light"; }
  function setTheme(t) {
    if (t === "dark") document.documentElement.setAttribute("data-theme", "dark");
    else document.documentElement.removeAttribute("data-theme");
    try { localStorage.setItem("rb-theme", t); } catch (e) { }
    var b = $("#themeBtn");
    if (b) { b.innerHTML = icon(t === "dark" ? "sun" : "moon"); b.setAttribute("aria-label", t === "dark" ? "الوضع النهاري" : "الوضع الليلي"); }
    var meta = $('meta[name="theme-color"]');
    if (meta) meta.setAttribute("content", t === "dark" ? "#0d1424" : "#1e3a8a");
  }

  /* ---------------- الهيكل المشترك ---------------- */
  var NAV = [
    { id: "home", href: "index.html", label: "الرئيسية", ico: "home" },
    { id: "lessons", href: "lessons.html", label: "الدروس", ico: "book" },
    { id: "quiz", href: "quiz.html", label: "الاختبارات", ico: "clipboard" },
    { id: "practice", href: "practice.html", label: "تدرب بنفسك", short: "تدرّب", ico: "target" },
    { id: "review", href: "review.html", label: "المراجعة الشاملة", ico: "chart", desktopOnly: true },
    { id: "formulas", href: "formulas.html", label: "القوانين", ico: "sigma" }
  ];
  function renderShell(active) {
    var header = document.createElement("header");
    header.className = "site-header";
    header.innerHTML = '<div class="container header-inner">' +
      '<a class="brand" href="index.html" aria-label="الصفحة الرئيسية"><span class="brand-logo">π</span><span class="brand-text"><strong>رياضيات ببساطة</strong><small>ثاني متوسط</small></span></a>' +
      '<nav class="main-nav" aria-label="التنقل الرئيسي">' + NAV.map(function (n) {
        return '<a href="' + n.href + '" class="' + (n.id === active ? "active" : "") + '">' + n.label + "</a>";
      }).join("") + "</nav>" +
      '<div class="header-actions"><a class="icon-btn" href="achievements.html" aria-label="إنجازاتي" title="إنجازاتي">' + icon("trophy") + '</a>' +
      '<button class="icon-btn" id="themeBtn" type="button" aria-label="الوضع الليلي" title="تبديل الوضع">' + icon(currentTheme() === "dark" ? "sun" : "moon") + "</button></div>" +
      '</div><div class="read-progress" id="readProgress"></div>';
    document.body.insertBefore(header, document.body.firstChild);

    var bn = document.createElement("nav");
    bn.className = "bottom-nav";
    bn.setAttribute("aria-label", "التنقل السفلي");
    bn.innerHTML = NAV.filter(function (n) { return !n.desktopOnly; }).map(function (n) {
      return '<a href="' + n.href + '" class="' + (n.id === active ? "active" : "") + '">' + icon(n.ico) + "<span>" + (n.short || n.label) + "</span></a>";
    }).join("");
    document.body.appendChild(bn);

    var footer = document.createElement("footer");
    footer.className = "site-footer";
    footer.innerHTML = '<div class="container"><strong>رياضيات ببساطة | ثاني متوسط</strong><br>منصة تعليمية لشرح دروس الرياضيات للصف الثاني المتوسط بطريقة سهلة وممتعة.' +
      (Store.persistent ? "" : '<br><span style="color:var(--warning)">تنبيه: المتصفح يمنع الحفظ المحلي (ربما في وضع التصفح الخاص)، لذلك لن يُحفظ تقدمك بعد إغلاق الصفحة.</span>') + "</div>";
    var main = $("#app");
    if (main && main.nextSibling) document.body.insertBefore(footer, main.nextSibling); else document.body.appendChild(footer);

    var tw = document.createElement("div");
    tw.className = "toast-wrap"; tw.id = "toasts"; tw.setAttribute("aria-live", "polite");
    document.body.appendChild(tw);

    $("#themeBtn").addEventListener("click", function () { setTheme(currentTheme() === "dark" ? "light" : "dark"); });
  }

  /* ---------------- التنبيهات ---------------- */
  function toast(msg, ico) {
    var wrap = $("#toasts");
    if (!wrap) return;
    var t = document.createElement("div");
    t.className = "toast";
    t.innerHTML = icon(ico || "info") + "<span>" + msg + "</span>";
    wrap.appendChild(t);
    setTimeout(function () { t.classList.add("out"); setTimeout(function () { t.remove(); }, 320); }, 2600);
  }
  function confetti() {
    if (window.matchMedia && matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    var box = document.createElement("div");
    box.className = "confetti";
    var colors = ["#1d4ed8", "#0ea5e9", "#f59e0b", "#16a34a", "#ec4899", "#8b5cf6"];
    for (var i = 0; i < 70; i++) {
      var p = document.createElement("i");
      p.style.left = Math.random() * 100 + "%";
      p.style.background = colors[i % colors.length];
      p.style.animationDuration = (1.8 + Math.random() * 1.8) + "s";
      p.style.animationDelay = Math.random() * 0.5 + "s";
      p.style.transform = "rotate(" + Math.random() * 360 + "deg)";
      box.appendChild(p);
    }
    document.body.appendChild(box);
    setTimeout(function () { box.remove(); }, 4200);
  }
  function modal(html, onClose) {
    var back = document.createElement("div");
    back.className = "modal-back";
    back.innerHTML = '<div class="modal" role="dialog" aria-modal="true">' + html + "</div>";
    function close() { back.remove(); document.removeEventListener("keydown", onKey); if (onClose) onClose(); }
    function onKey(e) { if (e.key === "Escape") close(); }
    back.addEventListener("click", function (e) { if (e.target === back || e.target.closest("[data-close]")) close(); });
    document.addEventListener("keydown", onKey);
    document.body.appendChild(back);
    var f = back.querySelector("button, a");
    if (f) f.focus();
    return close;
  }
  function confirmBox(title, text, okLabel, onOk) {
    var close = modal('<h3>' + title + '</h3><p class="muted">' + text + '</p><div class="btn-row" style="justify-content:center"><button class="btn btn-primary" id="cfOk">' + okLabel + '</button><button class="btn btn-outline" data-close>إلغاء</button></div>');
    $("#cfOk").addEventListener("click", function () { close(); onOk(); });
  }

  /* ---------------- الشارات ---------------- */
  var BADGES = [
    { id: "start", name: "بداية الرحلة", desc: "أكمل أول درس", ico: "flag", test: function (s) { return completedCount(s) >= 1; } },
    { id: "firstQuiz", name: "المختبِر الأول", desc: "أنجز أول اختبار", ico: "clipboard", test: function (s) { return s.quizAttempts >= 1; } },
    { id: "diligent", name: "المجتهد", desc: "أكمل 5 دروس", ico: "flame", test: function (s) { return completedCount(s) >= 5; } },
    { id: "perfect", name: "الدرجة الكاملة", desc: "احصل على 100% في أي اختبار", ico: "star", test: function (s) { return Object.keys(s.quiz).some(function (k) { return s.quiz[k].best === 10; }) || s.reviews.some(function (r) { return r.score === r.total; }); } },
    { id: "trainer", name: "المتدرب النشيط", desc: "أجب عن 25 مسألة تدريبية بشكل صحيح", ico: "target", test: function (s) { return s.practice.correct >= 25; } },
    { id: "daily", name: "متحدي اليوم", desc: "أجب عن تحدي اليوم إجابة صحيحة", ico: "calendar", test: function (s) { return Object.keys(s.daily).some(function (k) { return s.daily[k].correct; }); } },
    { id: "reviewer", name: "المراجع الذكي", desc: "احصل على 80% أو أكثر في المراجعة الشاملة", ico: "award", test: function (s) { return s.reviews.some(function (r) { return r.score / r.total >= 0.8; }); } },
    { id: "quizMaster", name: "خبير الاختبارات", desc: "اجتز اختبارات الدروس العشرة بنسبة 60% فأكثر", ico: "chart", test: function (s) { return window.LESSONS.every(function (l) { return s.quiz[l.id] && s.quiz[l.id].best >= 6; }); } },
    { id: "hero", name: "بطل الرياضيات", desc: "أكمل جميع الدروس العشرة", ico: "crown", test: function (s) { return completedCount(s) >= 10; } }
  ];
  function checkBadges() {
    var s = load(), fresh = [];
    BADGES.forEach(function (b) { if (!s.badges[b.id] && b.test(s)) fresh.push(b); });
    if (!fresh.length) return [];
    Store.update(function (st) { fresh.forEach(function (b) { st.badges[b.id] = new Date().toISOString(); }); });
    var b = fresh[0];
    setTimeout(function () {
      confetti();
      modal('<div class="badge-icon">' + icon(b.ico) + '</div><h3>مبروك! حصلت على شارة جديدة</h3><p style="font-size:20px;font-weight:800;color:var(--primary)">' + b.name + '</p><p class="muted">' + b.desc + '</p><div class="btn-row" style="justify-content:center"><button class="btn btn-primary" data-close>رائع!</button><a class="btn btn-outline" href="achievements.html">إنجازاتي</a></div>');
      fresh.slice(1).forEach(function (o, i) { setTimeout(function () { toast("شارة جديدة: " + o.name, "award"); }, 600 * (i + 1)); });
    }, 350);
    return fresh;
  }

  /* ---------------- عرض الرياضيات (KaTeX) مع بديل نصي ---------------- */
  function texToPlain(t) {
    var prev;
    function wrap(x) { return /^[\w.]+$/.test(x) ? x : "(" + x + ")"; }
    do { prev = t; t = t.replace(/\\[td]?frac\{([^{}]*)\}\{([^{}]*)\}/g, function (m, a, b) { return wrap(a) + "/" + wrap(b); }); } while (t !== prev);
    var map = [[/\\times/g, "×"], [/\\div/g, "÷"], [/\\cdot/g, "·"], [/\\%/g, "%"], [/\^\\circ/g, "°"], [/\\circ/g, "°"], [/\\angle\s?/g, "∠"],
      [/\\triangle\s?/g, "△"], [/\\sim/g, "∼"], [/\\cong/g, "≅"], [/\\parallel/g, "∥"], [/\\perp/g, "⊥"], [/\\neq/g, "≠"], [/\\approx/g, "≈"],
      [/\\Longleftrightarrow/g, "⟺"], [/\\Rightarrow/g, "⇒"], [/\\quad|\\;|\\,/g, " "], [/\\ell/g, "ℓ"], [/_\{?1\}?/g, "₁"], [/_\{?2\}?/g, "₂"],
      [/\^2/g, "²"], [/\\text\{([^}]*)\}/g, "$1"], [/\\[a-zA-Z]+/g, ""], [/[{}]/g, ""]];
    map.forEach(function (m) { t = t.replace(m[0], m[1]); });
    return t;
  }
  function fallbackMath(el) {
    var walker = document.createTreeWalker(el, NodeFilter.SHOW_TEXT, null, false), nodes = [], n;
    while ((n = walker.nextNode())) if (/\\\(|\\\[/.test(n.nodeValue)) nodes.push(n);
    nodes.forEach(function (node) {
      var span = document.createElement("span");
      span.innerHTML = esc(node.nodeValue).replace(/\\\((.+?)\\\)|\\\[(.+?)\\\]/g, function (m, a, b) {
        return '<span class="math-fallback">' + texToPlain(a || b) + "</span>";
      });
      node.parentNode.replaceChild(span, node);
    });
  }
  function renderMath(el) {
    if (!el) return;
    renderGraphs(el);
    if (window.renderMathInElement) {
      try {
        window.renderMathInElement(el, {
          delimiters: [{ left: "\\[", right: "\\]", display: true }, { left: "\\(", right: "\\)", display: false }],
          throwOnError: false, strict: "ignore", ignoredClasses: ["no-math"], macros: { "\\frac": "\\dfrac" }
        });
        return;
      } catch (e) { /* ننتقل للبديل */ }
    }
    fallbackMath(el);
  }

  /* ---------------- رسم التمثيلات البيانية ---------------- */
  function renderGraphs(el) {
    $$(".graph[data-g]", el).forEach(function (box) {
      if (box.getAttribute("data-done")) return;
      var g;
      try { g = JSON.parse(box.getAttribute("data-g")); } catch (e) { return; }
      box.setAttribute("data-done", "1");
      var W = 360, H = 260, L = 52, B = 44, T = 16, Rm = 18;
      var pw = W - L - Rm, ph = H - T - B;
      function X(v) { return L + v / g.xmax * pw; }
      function Y(v) { return T + ph - v / g.ymax * ph; }
      var s = '<svg viewBox="0 0 ' + W + " " + H + '" direction="ltr" role="img" aria-label="تمثيل بياني">';
      for (var x = 0; x <= g.xmax + 1e-9; x += g.xs) s += '<line class="fig-grid" x1="' + X(x) + '" y1="' + T + '" x2="' + X(x) + '" y2="' + (T + ph) + '"/><text class="fig-small" text-anchor="middle" x="' + X(x) + '" y="' + (T + ph + 16) + '">' + x + "</text>";
      for (var y = 0; y <= g.ymax + 1e-9; y += g.ys) s += '<line class="fig-grid" x1="' + L + '" y1="' + Y(y) + '" x2="' + (L + pw) + '" y2="' + Y(y) + '"/><text class="fig-small" text-anchor="end" x="' + (L - 6) + '" y="' + (Y(y) + 4) + '">' + y + "</text>";
      s += '<line class="fig-line" x1="' + L + '" y1="' + (T + ph) + '" x2="' + (L + pw) + '" y2="' + (T + ph) + '" stroke-width="2"/><line class="fig-line" x1="' + L + '" y1="' + T + '" x2="' + L + '" y2="' + (T + ph) + '" stroke-width="2"/>';
      s += '<polyline class="fig-accent" points="' + g.pts.map(function (p) { return X(p[0]) + "," + Y(p[1]); }).join(" ") + '"/>';
      g.pts.forEach(function (p) { s += '<circle class="fig-dot" cx="' + X(p[0]) + '" cy="' + Y(p[1]) + '" r="3.5"/>'; });
      (g.mark || []).forEach(function (p) {
        s += '<circle cx="' + X(p[0]) + '" cy="' + Y(p[1]) + '" r="7" fill="none" stroke="#f59e0b" stroke-width="3"/>';
        s += '<text class="fig-text" text-anchor="' + (p[0] > g.xmax * 0.7 ? "end" : "start") + '" x="' + (X(p[0]) + (p[0] > g.xmax * 0.7 ? -10 : 10)) + '" y="' + (Y(p[1]) - 10) + '">(' + p[0] + ", " + p[1] + ")</text>";
      });
      s += '<text class="fig-small" text-anchor="middle" x="' + (L + pw / 2) + '" y="' + (H - 4) + '">' + esc(g.xl || "") + "</text>";
      s += '<text class="fig-small" text-anchor="start" x="' + (L + 6) + '" y="' + (T + 10) + '">' + esc(g.yl || "") + "</text>";
      box.innerHTML = s + "</svg>";
    });
  }

  /* ---------------- مكونات مشتركة ---------------- */
  function ring(pct, label) {
    return '<div class="ring" style="--p:' + pct + '"><div class="ring-in"><b>' + pct + '%</b>' + (label ? "<small>" + label + "</small>" : "") + "</div></div>";
  }
  function levelTag(l) {
    return l === 1 ? '<span class="tag green">سهل</span>' : l === 2 ? '<span class="tag amber">متوسط</span>' : '<span class="tag red">صعب</span>';
  }
  var TYPE_NAMES = { mc: "اختيار من متعدد", tf: "صح أو خطأ", calc: "مسألة حسابية", fill: "أكمل الفراغ", law: "اختر القانون الصحيح", gen: "مسألة" };
  function rating(pct) {
    if (pct >= 90) return { t: "ممتاز", c: "green", m: "أداء رائع! أنت متمكن من هذا الموضوع.", i: "crown" };
    if (pct >= 75) return { t: "جيد جداً", c: "blue", m: "أداء جميل، راجع الأسئلة التي أخطأت فيها لتصل إلى الامتياز.", i: "star" };
    if (pct >= 60) return { t: "جيد", c: "amber", m: "مستوى مقبول، ننصحك بمراجعة الأمثلة المحلولة ثم إعادة المحاولة.", i: "bulb" };
    if (pct >= 50) return { t: "مقبول", c: "amber", m: "تحتاج إلى مراجعة الشرح والأمثلة قبل إعادة الاختبار.", i: "bulb" };
    return { t: "يحتاج إلى مراجعة", c: "red", m: "لا بأس! ارجع إلى الدرس، واقرأ الشرح خطوة بخطوة، ثم حاول مجدداً.", i: "book" };
  }
  function lessonCard(l, s, i) {
    s = s || load();
    var done = !!s.completed[l.id], fav = s.favorites.indexOf(l.id) > -1, read = s.read[l.id] || 0, q = s.quiz[l.id];
    var pct = done ? 100 : read;
    var cat = window.CATEGORIES[l.category];
    return '<article class="lesson-card" style="animation-delay:' + ((i || 0) * 40) + 'ms">' +
      '<button class="fav-btn ' + (fav ? "on" : "") + '" data-fav="' + l.id + '" aria-label="' + (fav ? "إزالة من المفضلة" : "إضافة إلى المفضلة") + '" aria-pressed="' + fav + '">' + icon("star") + "</button>" +
      '<div class="lc-top"><div class="lesson-symbol" style="--c1:' + l.colors[0] + ";--c2:" + l.colors[1] + '">' + l.symbol + "</div>" +
      '<div><div class="lc-num">الدرس ' + l.id + " • " + cat.name + '</div><h3><a href="' + lessonUrl(l.id) + '">' + l.title + "</a></h3></div></div>" +
      "<p>" + l.short + "</p>" +
      '<div class="lc-meta"><span>' + icon("clock", "") .replace("<svg", '<svg style="width:15px;height:15px;vertical-align:-3px"') + " " + l.minutes + " دقيقة</span>" +
      (done ? '<span class="done-mark">' + icon("checkCircle") + "مكتمل</span>" : "<span>" + pct + "% مقروء</span>") +
      (q ? '<span class="tag ' + (q.best >= 6 ? "green" : "amber") + '">أفضل نتيجة ' + q.best + "/10</span>" : "") + "</div>" +
      '<div class="progress sm"><span style="width:' + pct + '%"></span></div>' +
      '<div class="lc-actions"><a class="btn btn-soft btn-sm" href="' + lessonUrl(l.id) + '">' + icon("book") + "ادرس</a>" +
      '<a class="btn btn-outline btn-sm" href="quiz.html?id=' + l.id + '">' + icon("clipboard") + "اختبر نفسك</a></div></article>";
  }
  function bindFavButtons(root, after) {
    root.addEventListener("click", function (e) {
      var b = e.target.closest("[data-fav]");
      if (!b) return;
      e.preventDefault();
      var on = toggleFav(b.getAttribute("data-fav"));
      b.classList.toggle("on", on);
      b.setAttribute("aria-pressed", on);
      if (after) after();
    });
  }
  function copyText(text) {
    function fallback() {
      var ta = document.createElement("textarea");
      ta.value = text; ta.setAttribute("readonly", ""); ta.style.position = "fixed"; ta.style.opacity = "0";
      document.body.appendChild(ta); ta.select(); ta.setSelectionRange(0, 99999);
      var ok = false; try { ok = document.execCommand("copy"); } catch (e) { }
      ta.remove(); return ok;
    }
    if (navigator.clipboard && window.isSecureContext) {
      return navigator.clipboard.writeText(text).then(function () { return true; }, function () { return fallback(); });
    }
    return Promise.resolve(fallback());
  }

  window.App = {
    icon: icon, $: $, $$: $$, esc: esc, param: param, todayKey: todayKey, fmtDate: fmtDate,
    lessonById: lessonById, lessonUrl: lessonUrl, Store: Store, completedCount: completedCount, avgScore: avgScore,
    isFav: isFav, toggleFav: toggleFav, markComplete: markComplete, renderShell: renderShell, toast: toast,
    confetti: confetti, modal: modal, confirmBox: confirmBox, BADGES: BADGES, checkBadges: checkBadges,
    renderMath: renderMath, ring: ring, levelTag: levelTag, TYPE_NAMES: TYPE_NAMES, rating: rating,
    lessonCard: lessonCard, bindFavButtons: bindFavButtons, copyText: copyText, setTheme: setTheme
  };
})();
