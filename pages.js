/* =========================================================
   صفحات الموقع: الرئيسية، الدروس، الدرس، الاختبار، التدريب،
   المراجعة الشاملة، القوانين، الإنجازات
   ========================================================= */
(function () {
  "use strict";
  var A = window.App, icon = A.icon, $ = A.$, $$ = A.$$, Store = A.Store;
  var LESSONS = window.LESSONS, QUIZZES = window.QUIZZES || {}, CATS = window.CATEGORIES;
  var KEYS = ["أ", "ب", "ج", "د", "هـ"];
  var app = document.getElementById("app");

  function norm(s) {
    return String(s || "").replace(/<[^>]+>/g, " ").replace(/[\u064B-\u0652\u0640]/g, "").replace(/[أإآ]/g, "ا").replace(/ة/g, "ه").replace(/ى/g, "ي").toLowerCase();
  }
  function shuffle(a) { return window.MathGen.shuffle(Math.random, a); }
  function prepare(q) {
    if (q.t === "tf") return { t: q.t, l: q.l, q: q.q, options: q.o.slice(), answer: q.a, explain: q.e };
    var order = shuffle(q.o.map(function (_, i) { return i; }));
    return { t: q.t, l: q.l, q: q.q, options: order.map(function (i) { return q.o[i]; }), answer: order.indexOf(q.a), explain: q.e };
  }
  function optionsHtml(opts) {
    return '<div class="options" role="list">' + opts.map(function (o, i) {
      return '<button type="button" class="option" data-i="' + i + '" role="listitem"><span class="o-key">' + KEYS[i] + '</span><span class="o-txt">' + o + '</span><span class="o-state"></span></button>';
    }).join("") + "</div>";
  }
  function markOptions(box, picked, answer, revealAll) {
    $$(".option", box).forEach(function (b) {
      var i = +b.getAttribute("data-i");
      b.disabled = true;
      if (i === answer && (revealAll || picked === answer)) { b.classList.add("correct"); b.querySelector(".o-state").innerHTML = icon("checkCircle"); }
      else if (i === picked) { b.classList.add("wrong"); b.querySelector(".o-state").innerHTML = icon("xCircle"); }
      else b.classList.add("dim");
    });
  }
  function bindKeys(handler) {
    function onKey(e) {
      if (e.target && /input|textarea|select/i.test(e.target.tagName)) return;
      var map = { "1": 0, "2": 1, "3": 2, "4": 3, "أ": 0, "ب": 1, "ج": 2, "د": 3 };
      if (map[e.key] !== undefined) handler(map[e.key]);
    }
    document.addEventListener("keydown", onKey);
    return function () { document.removeEventListener("keydown", onKey); };
  }
  function scrollTopSmooth(el) {
    var y = (el || app).getBoundingClientRect().top + window.pageYOffset - 80;
    if (window.pageYOffset > y) window.scrollTo({ top: Math.max(0, y), behavior: "smooth" });
  }
  function pageTitle(ico, title, sub) {
    return '<div class="page-title"><h1><span class="ico">' + icon(ico) + "</span>" + title + "</h1>" + (sub ? "<p>" + sub + "</p>" : "") + "</div>";
  }

  /* =====================================================
     الصفحة الرئيسية
     ===================================================== */
  function pageHome() {
    var s = Store.get(), done = A.completedCount(s), pct = Math.round(done / LESSONS.length * 100), avg = A.avgScore(s);
    var last = s.lastLesson ? A.lessonById(s.lastLesson) : null;
    var startHref = last ? A.lessonUrl(last.id) : A.lessonUrl(1);
    var symbols = ["π", "%", "∠", "÷", "∼", "Δ", "×", "√"];
    var sym = symbols.map(function (c, i) {
      return '<span style="top:' + (10 + (i * 37) % 75) + "%;left:" + (4 + i * 8) + "%;animation-delay:" + i * 0.6 + 's">' + c + "</span>";
    }).join("");

    app.innerHTML = '<div class="container page">' +
      '<section class="hero"><div class="hero-symbols" aria-hidden="true">' + sym + '</div><div class="hero-content">' +
      '<div class="badge-line">' + icon("book").replace("<svg", '<svg style="width:18px;height:18px"') + " الصف الثاني المتوسط • المنهج السعودي</div>" +
      "<h1>أهلاً بك في رحلة تعلم الرياضيات!</h1>" +
      "<p>عشرة دروس مشروحة من الصفر بلغة سهلة، مع أمثلة محلولة خطوة بخطوة، واختبارات تفاعلية تصحَّح فوراً، وتدريبات لا تنتهي، ومراجعة شاملة تقيس مستواك.</p>" +
      '<div class="btn-row"><a class="btn btn-light" href="' + startHref + '">' + icon("play") + (last ? "تابع التعلم" : "ابدأ التعلم") + '</a><a class="btn btn-ghost" href="lessons.html">' + icon("grid") + "تصفح الدروس</a></div>" +
      "</div></section>" +

      '<div class="overview">' +
      '<div class="card progress-card">' + A.ring(pct, "من المنهج") + '<div><h3>تقدمك في المنهج</h3><div class="muted">أكملت <b style="color:var(--text)">' + done + "</b> من " + LESSONS.length + " دروس</div>" +
      '<div class="last">' + (last ? "آخر درس درسته: <a href=\"" + A.lessonUrl(last.id) + '">' + last.title + "</a>" : "لم تبدأ أي درس بعد، ابدأ بالدرس الأول!") + "</div></div></div>" +
      '<div class="grid grid-4">' +
      stat("c-blue", "book", done, "الدروس المكتملة") +
      stat("c-sky", "clipboard", s.quizAttempts, "الاختبارات المنجزة") +
      stat("c-amber", "chart", avg === null ? "—" : avg + "%", "متوسط الدرجات") +
      stat("c-green", "checkCircle", s.totalCorrect, "الإجابات الصحيحة") +
      "</div></div>" +

      '<section class="section"><div class="card daily" id="daily"></div></section>' +

      '<section class="section" id="lessons"><div class="section-head"><div><h2><span class="ico">' + icon("book") + "</span>جميع الدروس</h2><p>اختر درساً وابدأ التعلم، أو ابحث عن درس معين.</p></div></div>" +
      '<div class="search-box" style="margin-bottom:16px">' + icon("search") + '<input type="search" id="homeSearch" placeholder="ابحث عن درس... مثال: التناسب، الزوايا، الخصم" aria-label="البحث عن درس"></div>' +
      '<div class="grid grid-3" id="homeLessons"></div><div class="empty hidden" id="homeEmpty">' + icon("search") + "<p>لا توجد دروس مطابقة لبحثك.</p></div></section>" +

      '<section class="section"><div class="section-head"><div><h2><span class="ico">' + icon("clipboard") + "</span>الاختبارات</h2><p>اختبار من 10 أسئلة لكل درس، مع تصحيح فوري وشرح للحل.</p></div><a class=\"btn btn-outline btn-sm\" href=\"quiz.html\">كل الاختبارات</a></div>" +
      '<div class="grid grid-2">' + quizTile({ featured: true }) + LESSONS.slice(0, 5).map(function (l) { return quizTile({ l: l, s: s }); }).join("") + "</div></section>" +

      '<section class="section quick-links"><div class="grid grid-3">' +
      ql("practice.html", "c-sky", "target", "تدرب بنفسك", "مسائل جديدة بأرقام مختلفة في كل مرة") +
      ql("formulas.html", "c-blue", "sigma", "القوانين الرياضية", "جميع قوانين الدروس في مكان واحد") +
      ql("achievements.html", "c-amber", "trophy", "إنجازاتي وشاراتي", Object.keys(s.badges).length + " من " + A.BADGES.length + " شارات") +
      "</div></section></div>";

    renderLessonGrid();
    $("#homeSearch").addEventListener("input", renderLessonGrid);
    A.bindFavButtons($("#homeLessons"));
    renderDaily();

    function renderLessonGrid() {
      var q = norm($("#homeSearch").value.trim()), st = Store.get();
      var list = LESSONS.filter(function (l) { return !q || norm(l.title + " " + l.short + " " + l.keywords + " " + CATS[l.category].name).indexOf(q) > -1; });
      $("#homeLessons").innerHTML = list.map(function (l, i) { return A.lessonCard(l, st, i); }).join("");
      $("#homeEmpty").classList.toggle("hidden", list.length > 0);
    }
  }
  function stat(c, ico, val, label) {
    return '<div class="stat"><span class="s-ico ' + c + '">' + icon(ico) + "</span><b>" + val + "</b><span>" + label + "</span></div>";
  }
  function ql(href, c, ico, t, sub) {
    return '<a class="ql" href="' + href + '"><span class="q-ico ' + c + '">' + icon(ico) + "</span><span><strong>" + t + "</strong><small>" + sub + "</small></span></a>";
  }
  function quizTile(o) {
    if (o.featured) {
      var last = Store.get().reviews.slice(-1)[0];
      return '<a class="quiz-tile featured" href="review.html"><span class="qt-num">' + icon("chart").replace("<svg", '<svg style="width:22px;height:22px"') + '</span><span class="qt-body"><strong>المراجعة الشاملة</strong><small>30 سؤالاً من جميع الدروس • مؤقت اختياري</small></span>' +
        (last ? '<span class="qt-score">' + Math.round(last.score / last.total * 100) + "%</span>" : "") + "</a>";
    }
    var q = o.s.quiz[o.l.id];
    return '<a class="quiz-tile" href="quiz.html?id=' + o.l.id + '"><span class="qt-num">' + o.l.id + '</span><span class="qt-body"><strong>' + o.l.title + "</strong><small>" +
      (q ? "عدد المحاولات: " + q.attempts : "لم يُختبر بعد • 10 أسئلة") + "</small></span>" +
      (q ? '<span class="qt-score" style="color:var(--' + (q.best >= 6 ? "success" : "warning") + ')">' + q.best + "/10</span>" : '<span class="qt-score muted">' + icon("chevL").replace("<svg", '<svg style="width:20px;height:20px"') + "</span>") + "</a>";
  }

  /* ---------------- تحدي اليوم ---------------- */
  function hash(str) { var h = 2166136261; for (var i = 0; i < str.length; i++) { h ^= str.charCodeAt(i); h = Math.imul(h, 16777619); } return h >>> 0; }
  function renderDaily() {
    var box = $("#daily"), key = A.todayKey(), seed = hash("daily-" + key);
    var now = new Date(), day = Math.floor(Date.UTC(now.getFullYear(), now.getMonth(), now.getDate()) / 864e5);
    var lessonId = (day % 10) + 1, level = 2 + (seed % 2);
    var p = window.MathGen.generate(lessonId, level, window.MathGen.seeded(seed));
    var L = A.lessonById(lessonId), rec = Store.get().daily[key];
    if (!p) { box.innerHTML = "<p>تعذر إنشاء تحدي اليوم.</p>"; return; }
    box.innerHTML = '<div class="daily-head"><span class="d-ico">' + icon("flame") + '</span><div style="flex:1"><h3>تحدي اليوم</h3><div class="muted" style="font-size:14.5px">من درس: ' + L.title + "</div></div>" + A.levelTag(level) + "</div>" +
      '<div class="q-text" style="font-size:18px">' + p.q + "</div>" + optionsHtml(p.options) + '<div id="dailyFb"></div>';
    A.renderMath(box);
    if (rec) { showResult(rec.picked); return; }
    box.querySelector(".options").addEventListener("click", function (e) {
      var b = e.target.closest(".option");
      if (!b || b.disabled) return;
      var picked = +b.getAttribute("data-i"), ok = picked === p.answer;
      Store.update(function (s) { s.daily[key] = { correct: ok, picked: picked, lesson: lessonId }; s.totalAnswered++; if (ok) s.totalCorrect++; });
      showResult(picked);
      if (ok) A.confetti();
      A.checkBadges();
    });
    function showResult(picked) {
      var ok = picked === p.answer;
      markOptions(box, picked, p.answer, true);
      var fb = $("#dailyFb");
      fb.innerHTML = '<div class="feedback ' + (ok ? "ok" : "bad") + '"><div class="fb-title">' + icon(ok ? "checkCircle" : "xCircle") + (ok ? "أحسنت! أنجزت تحدي اليوم" : "إجابة غير صحيحة هذه المرة") + '</div><div class="fb-body"><b>طريقة الحل:</b><div class="solution">' + p.solution + '</div><p class="muted mt-1 mb-0">عد غداً لتحدٍّ جديد! وحتى ذلك الحين يمكنك <a href="practice.html">التدرب على مسائل أخرى</a>.</p></div></div>';
      A.renderMath(fb);
    }
  }

  /* =====================================================
     صفحة جميع الدروس
     ===================================================== */
  function pageLessons() {
    var cat = "all", status = "all";
    app.innerHTML = '<div class="container page">' + pageTitle("book", "الدروس", "عشرة دروس في التناسب والنسبة المئوية والهندسة، مرتبة كما في المنهج.") +
      '<div class="filters"><div class="search-box">' + icon("search") + '<input type="search" id="lsSearch" placeholder="ابحث باسم الدرس أو موضوعه..." aria-label="البحث عن درس"></div>' +
      '<div class="chips scroll" id="catChips">' +
      chip("all", "الكل", true) + Object.keys(CATS).map(function (k) { return chip(k, CATS[k].name); }).join("") + "</div></div>" +
      '<div class="chips" id="stChips" style="margin-bottom:18px">' +
      '<button class="chip active" data-st="all">جميع الحالات</button><button class="chip" data-st="fav">' + icon("star").replace("<svg", '<svg style="width:16px;height:16px"') + ' المفضلة</button><button class="chip" data-st="done">المكتملة</button><button class="chip" data-st="todo">غير المكتملة</button></div>' +
      '<div class="grid grid-3" id="lsGrid"></div><div class="empty hidden" id="lsEmpty">' + icon("search") + '<p id="lsEmptyMsg">لا توجد دروس مطابقة.</p></div></div>';
    function chip(k, t, on) { return '<button class="chip ' + (on ? "active" : "") + '" data-cat="' + k + '">' + t + "</button>"; }
    function render() {
      var q = norm($("#lsSearch").value.trim()), s = Store.get();
      var list = LESSONS.filter(function (l) {
        if (cat !== "all" && l.category !== cat) return false;
        if (status === "fav" && s.favorites.indexOf(l.id) < 0) return false;
        if (status === "done" && !s.completed[l.id]) return false;
        if (status === "todo" && s.completed[l.id]) return false;
        return !q || norm(l.title + " " + l.short + " " + l.keywords).indexOf(q) > -1;
      });
      $("#lsGrid").innerHTML = list.map(function (l, i) { return A.lessonCard(l, s, i); }).join("");
      $("#lsEmpty").classList.toggle("hidden", list.length > 0);
      $("#lsEmptyMsg").textContent = status === "fav" && !q ? "لم تضف أي درس إلى المفضلة بعد. اضغط على النجمة في بطاقة الدرس لإضافته." : "لا توجد دروس مطابقة.";
    }
    $("#lsSearch").addEventListener("input", render);
    $("#catChips").addEventListener("click", function (e) {
      var b = e.target.closest("[data-cat]"); if (!b) return;
      cat = b.getAttribute("data-cat");
      $$("#catChips .chip").forEach(function (c) { c.classList.toggle("active", c === b); });
      render();
    });
    $("#stChips").addEventListener("click", function (e) {
      var b = e.target.closest("[data-st]"); if (!b) return;
      status = b.getAttribute("data-st");
      $$("#stChips .chip").forEach(function (c) { c.classList.toggle("active", c === b); });
      render();
    });
    A.bindFavButtons($("#lsGrid"), function () { if (status === "fav") render(); });
    var q0 = A.param("q");
    if (q0) $("#lsSearch").value = q0;
    render();
  }

  /* =====================================================
     صفحة الدرس
     ===================================================== */
  function pageLesson() {
    var id = +document.body.getAttribute("data-lesson") || +A.param("id") || 1;
    var L = A.lessonById(id);
    if (!L) { app.innerHTML = '<div class="container page"><div class="empty">الدرس غير موجود. <a href="lessons.html">العودة إلى الدروس</a></div></div>'; return; }
    document.title = L.title + " | رياضيات ببساطة";
    Store.update(function (s) { s.lastLesson = id; s.lastTime = new Date().toISOString(); });
    var s = Store.get(), prev = A.lessonById(id - 1), next = A.lessonById(id + 1), cat = CATS[L.category];
    var secs = [["intro", "مقدمة الدرس"], ["explain", "الشرح المبسط"], ["examples", "أمثلة محلولة"], ["mistakes", "أخطاء شائعة"], ["summary", "ملخص الدرس"]];

    var html = '<div class="container page">' +
      '<nav class="breadcrumb" aria-label="مسار التنقل"><a href="index.html">الرئيسية</a>' + icon("chevL") + '<a href="lessons.html">الدروس</a>' + icon("chevL") + "<span>الدرس " + id + "</span></nav>" +
      '<header class="lesson-hero"><div class="lesson-symbol" style="--c1:' + L.colors[0] + ";--c2:" + L.colors[1] + '">' + L.symbol + '</div><div class="lh-body">' +
      '<div class="lh-meta"><span class="tag blue">الدرس ' + id + " من " + LESSONS.length + '</span><span class="tag">' + cat.name + '</span><span class="tag amber">' + icon("clock") + L.minutes + ' دقيقة</span><span id="doneTag">' + (s.completed[id] ? '<span class="tag green">' + icon("check") + "مكتمل</span>" : "") + "</span></div>" +
      "<h1>" + L.title + '</h1><p class="muted mb-0">' + L.short + "</p></div>" +
      '<div class="lh-actions"><button class="icon-btn ' + (A.isFav(id) ? "on" : "") + '" id="favBtn" aria-label="المفضلة" title="إضافة إلى المفضلة">' + icon("star") + '</button><a class="icon-btn" href="quiz.html?id=' + id + '" aria-label="اختبار الدرس" title="اختبار الدرس">' + icon("clipboard") + "</a></div></header>" +
      '<div class="lesson-layout"><aside class="toc" aria-label="أقسام الدرس"><div class="toc-progress">تقدمك في قراءة الدرس: <span id="tocPct">0%</span><div class="progress sm"><span id="tocBar"></span></div></div><div class="chips">' +
      secs.map(function (x, i) { return '<a class="chip" href="#sec-' + x[0] + '" data-sec="' + x[0] + '"><span class="n">' + (i + 1) + "</span>" + x[1] + "</a>"; }).join("") +
      '<a class="chip" href="#sec-finish" data-sec="finish"><span class="n">' + icon("check").replace("<svg", '<svg style="width:14px;height:14px"') + "</span>اختبر نفسك</a></div></aside><div>";

    /* 1) المقدمة */
    html += section("intro", 1, "مقدمة الدرس", '<div class="definition">' + L.intro.definition + "</div>" +
      '<div class="info-cols"><div class="info-box"><h4>' + icon("target") + 'ماذا سنتعلم؟</h4><ul class="check-list">' + L.intro.learn.map(li).join("") + "</ul></div>" +
      '<div class="info-box"><h4>' + icon("bulb") + 'أين نستخدمه في حياتنا؟</h4><ul>' + L.intro.life.map(li).join("") + "</ul></div></div>");
    /* 2) الشرح */
    html += section("explain", 2, "الشرح المبسط", L.explain.map(function (st, i) {
      return '<div class="step"><span class="step-n">' + (i + 1) + '</span><div class="step-body"><h3>' + st.title + "</h3>" + st.html + "</div></div>";
    }).join(""));
    /* 3) الأمثلة */
    html += section("examples", 3, "أمثلة محلولة", '<p class="muted">فكّر في حل كل مثال أولاً، ثم اضغط «اعرض الحل» لمقارنة حلك بالحل المفصل.</p>' + L.examples.map(function (ex, i) {
      var open = i === 0;
      return '<div class="example ' + (open ? "open" : "") + '"><div class="example-head"><div class="ex-title">' + icon("bulb").replace("<svg", '<svg style="width:20px;height:20px"') + "مثال " + (i + 1) + ": " + ex.title + '</div><div class="ex-q">' + ex.q + "</div>" +
        '<button class="btn btn-soft btn-sm toggle-sol" type="button" aria-expanded="' + open + '">' + (open ? "إخفاء الحل" : "اعرض الحل") + '</button></div><div class="example-body">' +
        (ex.given ? part("", "info", "المعطيات", ex.given) : "") +
        part("law", "sigma", "القانون المستخدم", ex.law) +
        part("sub", "arrowL", "التعويض في القانون", ex.sub) +
        '<div class="ex-part"><span class="lbl">' + icon("list") + 'خطوات الحل</span><ol class="ex-steps">' + ex.steps.map(li).join("") + "</ol></div>" +
        '<div class="ex-part"><div class="ex-result">' + icon("checkCircle") + "<span>الناتج النهائي: " + ex.result + "</span></div></div>" +
        '<div class="ex-part mb-0"><div class="ex-meaning"><b>تفسير الإجابة: </b>' + ex.meaning + "</div></div></div></div>";
    }).join(""));
    /* 4) الأخطاء الشائعة */
    html += section("mistakes", 4, "أخطاء شائعة وكيف تتجنبها", L.mistakes.map(function (m) {
      return '<div class="mistake"><div class="bad"><b>' + icon("xCircle") + "خطأ شائع</b>" + m.bad + '</div><div class="good"><b>' + icon("checkCircle") + "الصواب</b>" + m.good + "</div></div>";
    }).join(""));
    /* 5) الملخص */
    html += section("summary", 5, "ملخص الدرس", '<div class="grid grid-2">' + L.summary.map(function (c) {
      return '<div class="summary-card"><h4>' + c.t + "</h4><p>" + c.d + "</p></div>";
    }).join("") + '</div><h3 class="mt-3">القوانين الأساسية في الدرس</h3>' + L.formulas.map(formulaBox).join("") +
      '<a class="btn btn-outline btn-sm" href="formulas.html#lesson-' + id + '">' + icon("sigma") + "كل القوانين في صفحة القوانين</a>");

    html += '<section class="l-section" id="sec-finish"><div class="card finish-box"><h3>هل أنهيت دراسة الدرس؟</h3><p class="muted">حدّد الدرس كمكتمل لتحديث تقدمك، ثم اختبر فهمك بعشرة أسئلة متنوعة.</p>' +
      '<div class="btn-row"><button class="btn btn-success" id="doneBtn" type="button"></button><a class="btn btn-primary" href="quiz.html?id=' + id + '">' + icon("clipboard") + "ابدأ اختبار الدرس</a>" +
      '<a class="btn btn-outline" href="practice.html?lesson=' + id + '">' + icon("target") + "تدرب على مسائل الدرس</a></div></div></section>" +
      '<nav class="lesson-nav" aria-label="التنقل بين الدروس">' +
      (prev ? '<a href="' + A.lessonUrl(prev.id) + '"><small>' + icon("arrowR") + "الدرس السابق</small><strong>" + prev.title + "</strong></a>" : '<span class="ph"></span>') +
      (next ? '<a class="next" href="' + A.lessonUrl(next.id) + '"><small>الدرس التالي' + icon("arrowL") + "</small><strong>" + next.title + "</strong></a>" : '<a class="next" href="review.html"><small>الخطوة التالية' + icon("arrowL") + "</small><strong>المراجعة الشاملة</strong></a>") +
      "</nav></div></div></div>";
    app.innerHTML = html;

    function li(x) { return "<li>" + x + "</li>"; }
    function part(cls, ico, label, content) { return '<div class="ex-part ' + cls + '"><span class="lbl">' + icon(ico) + label + "</span><div>" + content + "</div></div>"; }

    /* المفضلة */
    $("#favBtn").addEventListener("click", function () { this.classList.toggle("on", A.toggleFav(id)); });
    /* الإكمال */
    function paintDone() {
      var d = !!Store.get().completed[id];
      $("#doneBtn").innerHTML = d ? icon("checkCircle") + "أكملت هذا الدرس (إلغاء)" : icon("check") + "تحديد الدرس كمكتمل";
      $("#doneBtn").className = "btn " + (d ? "btn-outline" : "btn-success");
      $("#doneTag").innerHTML = d ? '<span class="tag green">' + icon("check") + "مكتمل</span>" : "";
    }
    paintDone();
    $("#doneBtn").addEventListener("click", function () {
      var d = !!Store.get().completed[id];
      A.markComplete(id, !d);
      if (!d) { Store.update(function (st) { st.read[id] = 100; }); A.toast("رائع! تم تحديد الدرس كمكتمل", "checkCircle"); }
      paintDone();
    });
    /* إظهار وإخفاء الحلول */
    app.addEventListener("click", function (e) {
      var b = e.target.closest(".toggle-sol"); if (!b) return;
      var ex = b.closest(".example"), open = !ex.classList.contains("open");
      ex.classList.toggle("open", open);
      b.textContent = open ? "إخفاء الحل" : "اعرض الحل";
      b.setAttribute("aria-expanded", open);
    });
    /* مؤشر التقدم داخل الدرس */
    var bar = $("#readProgress"), tocBar = $("#tocBar"), tocPct = $("#tocPct"), maxPct = Store.get().read[id] || 0, ticking = false, savedPct = maxPct;
    function onScroll() {
      if (ticking) return; ticking = true;
      requestAnimationFrame(function () {
        ticking = false;
        var h = document.documentElement.scrollHeight - window.innerHeight;
        var p = h > 0 ? Math.min(100, Math.round(window.pageYOffset / h * 100)) : 100;
        bar.style.width = p + "%";
        if (p > maxPct) maxPct = p;
        tocBar.style.width = maxPct + "%"; tocPct.textContent = maxPct + "%";
        if (maxPct - savedPct >= 5 || (maxPct === 100 && savedPct !== 100)) persist();
      });
    }
    function persist() { savedPct = maxPct; Store.update(function (st) { if ((st.read[id] || 0) < maxPct) st.read[id] = maxPct; }); }
    window.addEventListener("scroll", onScroll, { passive: true });
    window.addEventListener("pagehide", persist);
    onScroll();
    /* تمييز القسم الحالي */
    if ("IntersectionObserver" in window) {
      var chips = $$(".toc .chip");
      var io = new IntersectionObserver(function (entries) {
        entries.forEach(function (en) {
          if (en.isIntersecting) {
            var k = en.target.id.replace("sec-", "");
            chips.forEach(function (c) { c.classList.toggle("active", c.getAttribute("data-sec") === k); });
          }
        });
      }, { rootMargin: "-25% 0px -65% 0px" });
      $$(".l-section").forEach(function (sec) { io.observe(sec); });
    }
  }
  function section(id, n, title, body) {
    return '<section class="l-section" id="sec-' + id + '"><div class="card"><h2><span class="num">' + n + "</span>" + title + "</h2>" + body + "</div></section>";
  }
  function formulaBox(f) {
    return '<div class="formula-box"><div class="f-name">' + icon("sigma") + f.name + "</div>" +
      (f.word ? '<div class="f-word">' + f.word + "</div>" : "") + (f.tex ? '<div class="f-main">\\[' + f.tex + "\\]</div>" : "") +
      '<div class="when"><b>مثال سريع: </b>' + f.example + "</div></div>";
  }

  /* =====================================================
     الاختبارات
     ===================================================== */
  function pageQuiz() {
    var id = +A.param("id"), L = A.lessonById(id);
    if (!L || !QUIZZES[id]) return quizIndex();
    document.title = "اختبار: " + L.title + " | رياضيات ببساطة";
    var best = Store.get().quiz[id];
    app.innerHTML = '<div class="container page"><div class="quiz-wrap">' +
      '<nav class="breadcrumb"><a href="index.html">الرئيسية</a>' + icon("chevL") + '<a href="quiz.html">الاختبارات</a>' + icon("chevL") + "<span>الدرس " + id + "</span></nav>" +
      '<div id="quizArea"></div></div></div>';
    var area = $("#quizArea"), unbind = null;
    intro();

    function intro() {
      area.innerHTML = '<div class="card result-card"><div class="lesson-symbol" style="margin:0 auto 14px;--c1:' + L.colors[0] + ";--c2:" + L.colors[1] + '">' + L.symbol + "</div>" +
        "<h2>اختبار: " + L.title + '</h2><p class="muted">10 أسئلة متنوعة متدرجة من السهل إلى الصعب. اختر إجابة واحدة لكل سؤال، وستعرف فوراً هل إجابتك صحيحة مع شرح طريقة الحل.</p>' +
        '<div class="result-stats"><div><b>10</b><span>أسئلة</span></div><div><b>' + Object.keys(QUIZZES[id].reduce(function (m, q) { m[q.t] = 1; return m; }, {})).length + '</b><span>أنواع أسئلة</span></div><div><b>' + (best ? best.best + "/10" : "—") + "</b><span>أفضل نتيجة</span></div></div>" +
        '<div class="btn-row"><button class="btn btn-primary" id="startQuiz">' + icon("play") + 'ابدأ الاختبار</button><a class="btn btn-outline" href="' + A.lessonUrl(id) + '">' + icon("book") + "راجع الدرس أولاً</a></div></div>";
      $("#startQuiz").addEventListener("click", run);
    }

    function run() {
      var qs = QUIZZES[id].map(prepare), idx = 0, score = 0, answers = [];
      show();
      function show() {
        var q = qs[idx];
        area.innerHTML = '<div class="quiz-top"><span>السؤال ' + (idx + 1) + " من " + qs.length + '</span><span class="score-pill">' + icon("check") + "الإجابات الصحيحة: " + score + "</span></div>" +
          '<div class="progress"><span style="width:' + (idx / qs.length * 100) + '%"></span></div>' +
          '<div class="card q-card"><div class="q-meta"><span class="tag blue">' + A.TYPE_NAMES[q.t] + "</span>" + A.levelTag(q.l) + "</div>" +
          '<div class="q-text">' + q.q + "</div>" + optionsHtml(q.options) + '<div id="fb"></div><div class="q-actions hidden" id="qAct"><button class="btn btn-primary" id="nextBtn">' +
          (idx + 1 < qs.length ? "السؤال التالي" + icon("arrowL") : "عرض النتيجة" + icon("chart")) + "</button></div></div>";
        A.renderMath(area);
        var box = area.querySelector(".q-card");
        box.querySelector(".options").addEventListener("click", function (e) {
          var b = e.target.closest(".option"); if (b && !b.disabled) pick(+b.getAttribute("data-i"));
        });
        if (unbind) unbind();
        unbind = bindKeys(function (i) { if (i < q.options.length && !answers[idx] && answers.length === idx) pick(i); });
        $("#nextBtn").addEventListener("click", function () { idx++; if (idx < qs.length) { show(); scrollTopSmooth(area); } else finish(); });
        function pick(i) {
          if (answers.length > idx) return;
          var ok = i === q.answer;
          if (ok) score++;
          answers.push({ picked: i, ok: ok });
          markOptions(box, i, q.answer, true);
          var fb = $("#fb");
          fb.innerHTML = '<div class="feedback ' + (ok ? "ok" : "bad") + '"><div class="fb-title">' + icon(ok ? "checkCircle" : "xCircle") + (ok ? "إجابة صحيحة! أحسنت" : "إجابة خاطئة") + '</div><div class="fb-body">' +
            (ok ? "" : '<p class="mb-0">الإجابة الصحيحة: <span class="correct-ans">' + q.options[q.answer] + "</span></p>") +
            '<div class="solution"><b>' + (ok ? "لماذا؟ " : "طريقة الحل الصحيحة: ") + "</b>" + q.explain + "</div></div></div>";
          A.renderMath(fb);
          $("#qAct").classList.remove("hidden");
          area.querySelector(".progress span").style.width = ((idx + 1) / qs.length * 100) + "%";
          area.querySelector(".score-pill").innerHTML = icon("check") + "الإجابات الصحيحة: " + score;
          setTimeout(function () { $("#nextBtn").focus({ preventScroll: true }); var r = $("#qAct").getBoundingClientRect(); if (r.bottom > window.innerHeight) window.scrollBy({ top: r.bottom - window.innerHeight + 90, behavior: "smooth" }); }, 60);
        }
      }
      function finish() {
        if (unbind) { unbind(); unbind = null; }
        var pct = score * 10, rt = A.rating(pct), passed = score >= 6, wasDone = !!Store.get().completed[id];
        Store.update(function (s) {
          var old = s.quiz[id];
          s.quiz[id] = { best: Math.max(old ? old.best : 0, score), last: score, attempts: (old ? old.attempts : 0) + 1, date: new Date().toISOString() };
          s.quizAttempts++; s.totalCorrect += score; s.totalAnswered += qs.length;
          if (passed) s.completed[id] = true;
        });
        var nextL = A.lessonById(id + 1);
        area.innerHTML = '<div class="card result-card"><div class="result-score">' + A.ring(pct, "النسبة") + "</div>" +
          '<div class="rating tag ' + rt.c + '">' + icon(rt.i) + rt.t + "</div><h2>نتيجتك: " + score + " من 10</h2><p class=\"muted\">" + rt.m + "</p>" +
          (passed && !wasDone ? '<p class="tag green" style="font-size:15px">' + icon("checkCircle") + "اجتزت الاختبار، فتم تحديد الدرس كمكتمل</p>" : "") +
          '<div class="result-stats"><div><b style="color:var(--success)">' + score + '</b><span>صحيحة</span></div><div><b style="color:var(--danger)">' + (10 - score) + '</b><span>خاطئة</span></div><div><b>' + pct + "%</b><span>النسبة المئوية</span></div></div>" +
          '<div class="btn-row"><button class="btn btn-primary" id="retry">' + icon("refresh") + 'إعادة الاختبار</button><a class="btn btn-outline" href="' + A.lessonUrl(id) + '">' + icon("book") + "العودة إلى الدرس</a>" +
          (nextL ? '<a class="btn btn-soft" href="' + A.lessonUrl(nextL.id) + '">الدرس التالي' + icon("arrowL") + "</a>" : '<a class="btn btn-soft" href="review.html">المراجعة الشاملة' + icon("arrowL") + "</a>") + "</div>" +
          '<div class="review-list"><h3>مراجعة إجاباتك</h3>' + qs.map(function (q, i) { return reviewItem(q, answers[i].picked, i); }).join("") + "</div></div>";
        A.renderMath(area);
        $("#retry").addEventListener("click", function () { run(); scrollTopSmooth(area); });
        scrollTopSmooth(area);
        if (score === 10) A.confetti();
        A.checkBadges();
      }
    }
  }
  function reviewItem(q, picked, i) {
    var ok = picked === q.answer, none = picked === undefined || picked === null;
    return '<div class="review-item ' + (ok ? "ok" : "bad") + '"><div class="ri-head">' + icon(ok ? "checkCircle" : "xCircle") + '<div class="ri-q">' + (i + 1) + ". " + q.q +
      '<div class="ri-ans">' + (none ? "لم تُجب عن هذا السؤال. " : "إجابتك: " + q.options[picked] + " ") + (ok ? "" : "— الإجابة الصحيحة: <b>" + q.options[q.answer] + "</b>") + "</div>" +
      "<details" + (ok ? "" : " open") + "><summary>طريقة الحل</summary><div class=\"solution\">" + q.explain + "</div></details></div></div></div>";
  }
  function quizIndex() {
    var s = Store.get();
    app.innerHTML = '<div class="container page">' + pageTitle("clipboard", "الاختبارات", "اختر اختبار الدرس الذي تريد قياس مستواك فيه. كل اختبار 10 أسئلة مع تصحيح فوري.") +
      '<div class="grid grid-2">' + quizTile({ featured: true }) + LESSONS.map(function (l) { return quizTile({ l: l, s: s }); }).join("") + "</div>" +
      '<div class="section quick-links"><div class="grid grid-2">' + ql("practice.html", "c-sky", "target", "تدرب بنفسك", "مسائل عشوائية بلا حدود قبل الاختبار") + ql("formulas.html", "c-blue", "sigma", "راجع القوانين", "جميع القوانين في مكان واحد") + "</div></div></div>";
  }

  /* =====================================================
     تدرب بنفسك
     ===================================================== */
  function pagePractice() {
    var lessonSel = +A.param("lesson") || 0, levelSel = 0, sess = { answered: 0, correct: 0, streak: 0 };
    if (!A.lessonById(lessonSel)) lessonSel = 0;
    app.innerHTML = '<div class="container page"><div class="quiz-wrap">' + pageTitle("target", "تدرب بنفسك", "مسائل جديدة في كل مرة بأرقام مختلفة. حاول، وإن أخطأت أعد المحاولة أو اطلب الحل المفصل.") +
      '<div class="card practice-controls"><div><div class="lbl">اختر الدرس</div><div class="chips scroll" id="pLessons"><button class="chip" data-l="0">جميع الدروس</button>' +
      LESSONS.map(function (l) { return '<button class="chip" data-l="' + l.id + '" title="' + l.title + '">' + l.id + ". " + l.title + "</button>"; }).join("") + "</div></div>" +
      '<div><div class="lbl">مستوى الصعوبة</div><div class="opt-group" id="pLevels">' +
      [[0, "منوّع"], [1, "سهل"], [2, "متوسط"], [3, "صعب"]].map(function (x) { return '<label><input type="radio" name="lvl" value="' + x[0] + '"' + (x[0] === 0 ? " checked" : "") + '><span class="chip">' + x[1] + "</span></label>"; }).join("") + "</div></div>" +
      '<div class="mini-stats"><div><b id="sA">0</b><span>مسائل حللتها</span></div><div><b id="sC">0</b><span>صحيحة من أول محاولة</span></div><div><b id="sS">0</b><span>إجابات متتالية</span></div></div></div>' +
      '<div id="pArea"></div></div></div>';
    function paintChips() { $$("#pLessons .chip").forEach(function (c) { c.classList.toggle("active", +c.getAttribute("data-l") === lessonSel); }); }
    paintChips();
    $("#pLessons").addEventListener("click", function (e) { var b = e.target.closest("[data-l]"); if (!b) return; lessonSel = +b.getAttribute("data-l"); paintChips(); next(); });
    $("#pLevels").addEventListener("change", function (e) { levelSel = +e.target.value; next(); });
    var unbind = null;
    next();

    function paintStats() { $("#sA").textContent = sess.answered; $("#sC").textContent = sess.correct; $("#sS").textContent = sess.streak; }
    function next() {
      var lid = lessonSel || 1 + Math.floor(Math.random() * 10), lvl = levelSel || 1 + Math.floor(Math.random() * 3);
      var p = window.MathGen.generate(lid, lvl);
      var area = $("#pArea");
      if (!p) { area.innerHTML = '<div class="card empty">تعذر إنشاء مسألة، حاول مجدداً.</div>'; return; }
      var L = A.lessonById(lid), attempts = 0, finished = false;
      area.innerHTML = '<div class="card q-card"><div class="q-meta"><a class="tag blue" href="' + A.lessonUrl(lid) + '">' + L.title + "</a>" + A.levelTag(lvl) + '</div><div class="q-text">' + p.q + "</div>" + optionsHtml(p.options) +
        '<div id="pFb"></div><div class="q-actions" id="pAct"><button class="btn btn-outline" id="skipBtn">' + icon("shuffle") + "مسألة أخرى</button></div></div>";
      A.renderMath(area);
      var box = area.querySelector(".q-card");
      box.querySelector(".options").addEventListener("click", function (e) { var b = e.target.closest(".option"); if (b && !b.disabled) pick(+b.getAttribute("data-i")); });
      $("#skipBtn").addEventListener("click", next);
      if (unbind) unbind();
      unbind = bindKeys(function (i) { var b = box.querySelector('.option[data-i="' + i + '"]'); if (b && !b.disabled && !finished) pick(i); });

      function record(firstTry) {
        finished = true;
        sess.answered++;
        if (firstTry) { sess.correct++; sess.streak++; } else sess.streak = 0;
        Store.update(function (s) { s.practice.answered++; s.totalAnswered++; if (firstTry) { s.practice.correct++; s.totalCorrect++; } });
        paintStats();
        A.checkBadges();
      }
      function done(ok, reveal) {
        var fb = $("#pFb");
        fb.innerHTML = '<div class="feedback ' + (ok ? "ok" : "bad") + '"><div class="fb-title">' + icon(ok ? "checkCircle" : "info") + (ok ? (attempts === 1 ? "إجابة صحيحة من أول محاولة! ممتاز" : "إجابة صحيحة! أحسنت المحاولة") : "إليك الحل المفصل") +
          '</div><div class="fb-body">' + (reveal ? '<p class="mb-0">الإجابة الصحيحة: <span class="correct-ans">' + p.options[p.answer] + "</span></p>" : "") + '<div class="solution"><b>طريقة الحل:</b>' + p.solution + "</div></div></div>";
        A.renderMath(fb);
        $("#pAct").innerHTML = '<button class="btn btn-primary" id="newBtn">' + icon("refresh") + "مسألة جديدة</button>";
        $("#newBtn").addEventListener("click", function () { next(); scrollTopSmooth($("#pArea")); });
        setTimeout(function () { $("#newBtn").focus({ preventScroll: true }); }, 50);
      }
      function pick(i) {
        if (finished) return;
        attempts++;
        var btn = box.querySelector('.option[data-i="' + i + '"]');
        if (i === p.answer) {
          btn.classList.add("correct"); btn.querySelector(".o-state").innerHTML = icon("checkCircle");
          $$(".option", box).forEach(function (b) { b.disabled = true; if (!b.classList.contains("correct") && !b.classList.contains("wrong")) b.classList.add("dim"); });
          record(attempts === 1);
          done(true, false);
          return;
        }
        btn.classList.add("wrong"); btn.disabled = true; btn.querySelector(".o-state").innerHTML = icon("xCircle");
        $$(".option", box).forEach(function (b) { if (!b.classList.contains("wrong")) b.disabled = true; });
        $("#pFb").innerHTML = '<div class="feedback bad"><div class="fb-title">' + icon("xCircle") + 'إجابة غير صحيحة</div><div class="fb-body">لا بأس، الخطأ جزء من التعلم. هل تريد المحاولة مرة أخرى أم عرض الحل؟</div></div>';
        $("#pAct").innerHTML = '<button class="btn btn-primary" id="retryBtn">' + icon("refresh") + 'أعد المحاولة</button><button class="btn btn-outline" id="solBtn">' + icon("eye") + "أظهر الحل</button>";
        $("#retryBtn").addEventListener("click", function () {
          $("#pFb").innerHTML = "";
          $$(".option", box).forEach(function (b) { if (!b.classList.contains("wrong")) b.disabled = false; });
          $("#pAct").innerHTML = '<button class="btn btn-outline" id="solBtn2">' + icon("eye") + "أظهر الحل</button>";
          $("#solBtn2").addEventListener("click", reveal);
        });
        $("#solBtn").addEventListener("click", reveal);
      }
      function reveal() {
        if (finished) return;
        markOptions(box, -1, p.answer, true);
        record(false);
        done(false, true);
      }
    }
  }

  /* =====================================================
     المراجعة الشاملة
     ===================================================== */
  function pageReview() {
    var timerMin = 0;
    var s = Store.get(), hist = s.reviews.slice(-3).reverse();
    app.innerHTML = '<div class="container page"><div class="quiz-wrap" id="rvArea"></div></div>';
    var area = $("#rvArea");
    startScreen();

    function startScreen() {
      area.innerHTML = pageTitle("chart", "المراجعة الشاملة", "اختبار يحاكي الاختبارات المدرسية ويغطي الدروس العشرة.") +
        '<div class="card"><div class="result-stats"><div><b>30</b><span>سؤالاً</span></div><div><b>10</b><span>دروس</span></div><div><b>3</b><span>مستويات</span></div></div>' +
        '<ul class="check-list"><li>3 أسئلة من كل درس: سهل ومتوسط وصعب.</li><li>يمكنك التنقل بين الأسئلة وتغيير إجابتك قبل التسليم.</li><li>تظهر النتيجة والتصحيح بعد إنهاء الاختبار، مع تحديد الدروس التي تتقنها والدروس التي تحتاج إلى مراجعة.</li><li>الأسئلة تتغير في كل مرة تبدأ فيها اختباراً جديداً.</li></ul>' +
        '<div class="lbl" style="font-weight:800;margin:14px 0 8px">المؤقت (اختياري)</div><div class="opt-group" id="tmr">' +
        [[0, "بدون مؤقت"], [30, "30 دقيقة"], [45, "45 دقيقة"], [60, "60 دقيقة"]].map(function (x) { return '<label><input type="radio" name="tm" value="' + x[0] + '"' + (x[0] === 0 ? " checked" : "") + '><span class="chip">' + x[1] + "</span></label>"; }).join("") +
        '</div><div class="btn-row mt-2"><button class="btn btn-primary btn-block" id="rvStart">' + icon("play") + "ابدأ المراجعة الشاملة</button></div></div>" +
        (hist.length ? '<div class="card mt-2"><h3>آخر محاولاتك</h3>' + hist.map(function (r) {
          var p = Math.round(r.score / r.total * 100);
          return '<div class="quiz-tile" style="margin-bottom:8px"><span class="qt-num">' + icon("chart").replace("<svg", '<svg style="width:20px;height:20px"') + '</span><span class="qt-body"><strong>' + r.score + " من " + r.total + "</strong><small>" + A.fmtDate(r.date) + '</small></span><span class="qt-score">' + p + "%</span></div>";
        }).join("") + "</div>" : "");
      $("#tmr").addEventListener("change", function (e) { timerMin = +e.target.value; });
      $("#rvStart").addEventListener("click", run);
    }

    function build() {
      var qs = [];
      LESSONS.forEach(function (L) {
        var bank = (QUIZZES[L.id] || []).filter(function (q) { return q.l <= 2 && q.q.indexOf("<svg") < 0; });
        var b = prepare(bank[Math.floor(Math.random() * bank.length)]);
        b.lesson = L.id; qs.push(b);
        [2, 3].forEach(function (lv) {
          var p = window.MathGen.generate(L.id, lv);
          if (p) qs.push({ t: "calc", l: lv, q: p.q, options: p.options, answer: p.answer, explain: p.solution, lesson: L.id });
        });
      });
      return qs;
    }

    function run() {
      var qs = build(), picks = new Array(qs.length), idx = 0, t0 = Date.now(), endAt = timerMin ? t0 + timerMin * 60000 : 0, timerId = null, over = false;
      function guard(e) { if (!over) { e.preventDefault(); e.returnValue = ""; } }
      window.addEventListener("beforeunload", guard);
      area.innerHTML = '<div class="exam-bar"><span><b id="eCur">1</b> / ' + qs.length + ' • أجبت عن <b id="eAns">0</b></span>' + (endAt ? '<span class="timer" id="eTimer">' + icon("clock") + "<span></span></span>" : "") +
        '<button class="btn btn-sm btn-primary" id="eFinish">' + icon("check") + 'إنهاء وتسليم</button></div><div id="eQ"></div>' +
        '<div class="card mt-2"><div class="lbl" style="font-weight:800;margin-bottom:10px">الانتقال إلى سؤال</div><div class="q-grid" id="eGrid">' +
        qs.map(function (_, i) { return '<button type="button" data-g="' + i + '" aria-label="السؤال ' + (i + 1) + '">' + (i + 1) + "</button>"; }).join("") + "</div></div>";
      $("#eGrid").addEventListener("click", function (e) { var b = e.target.closest("[data-g]"); if (b) { idx = +b.getAttribute("data-g"); show(); } });
      $("#eFinish").addEventListener("click", function () {
        var left = picks.filter(function (p) { return p === undefined; }).length;
        if (left) A.confirmBox("إنهاء الاختبار؟", "لم تُجب عن " + left + " سؤالاً. هل تريد التسليم الآن؟", "نعم، سلّم الاختبار", finish);
        else finish();
      });
      if (endAt) { tick(); timerId = setInterval(tick, 1000); }
      show();

      function tick() {
        var left = Math.max(0, Math.round((endAt - Date.now()) / 1000)), el = $("#eTimer");
        if (!el) return;
        el.querySelector("span").textContent = Math.floor(left / 60) + ":" + ("0" + (left % 60)).slice(-2);
        el.classList.toggle("warn", left <= 60);
        if (left === 0) { A.toast("انتهى الوقت! تم تسليم الاختبار تلقائياً", "clock"); finish(); }
      }
      function paintGrid() {
        $$("#eGrid button").forEach(function (b, i) { b.className = (picks[i] !== undefined ? "answered " : "") + (i === idx ? "current" : ""); });
        $("#eCur").textContent = idx + 1;
        $("#eAns").textContent = picks.filter(function (p) { return p !== undefined; }).length;
      }
      function show() {
        var q = qs[idx], L = A.lessonById(q.lesson);
        $("#eQ").innerHTML = '<div class="card q-card"><div class="q-meta"><span class="tag blue">' + L.title + "</span>" + A.levelTag(q.l) + '</div><div class="q-text">' + (idx + 1) + ". " + q.q + "</div>" + optionsHtml(q.options) +
          '<div class="q-actions"><button class="btn btn-outline" id="ePrev"' + (idx === 0 ? " disabled" : "") + ">" + icon("arrowR") + 'السابق</button><button class="btn btn-primary" id="eNext">' +
          (idx === qs.length - 1 ? "إنهاء وتسليم" + icon("check") : "التالي" + icon("arrowL")) + "</button></div></div>";
        A.renderMath($("#eQ"));
        if (picks[idx] !== undefined) $('#eQ .option[data-i="' + picks[idx] + '"]').classList.add("selected");
        $("#eQ .options").addEventListener("click", function (e) {
          var b = e.target.closest(".option"); if (!b) return;
          picks[idx] = +b.getAttribute("data-i");
          $$("#eQ .option").forEach(function (o) { o.classList.toggle("selected", o === b); });
          paintGrid();
        });
        $("#ePrev").addEventListener("click", function () { if (idx > 0) { idx--; show(); } });
        $("#eNext").addEventListener("click", function () { if (idx < qs.length - 1) { idx++; show(); scrollTopSmooth(area); } else $("#eFinish").click(); });
        paintGrid();
      }
      function finish() {
        if (over) return;
        over = true;
        if (timerId) clearInterval(timerId);
        window.removeEventListener("beforeunload", guard);
        var score = 0, per = {};
        qs.forEach(function (q, i) {
          per[q.lesson] = per[q.lesson] || { c: 0, n: 0 };
          per[q.lesson].n++;
          if (picks[i] === q.answer) { score++; per[q.lesson].c++; }
        });
        var pct = Math.round(score / qs.length * 100), rt = A.rating(pct), secs = Math.round((Date.now() - t0) / 1000);
        Store.update(function (st) {
          st.reviews.push({ date: new Date().toISOString(), score: score, total: qs.length, secs: secs, per: per });
          if (st.reviews.length > 30) st.reviews = st.reviews.slice(-30);
          st.totalCorrect += score; st.totalAnswered += qs.length;
        });
        var mastered = [], needs = [];
        var rows = LESSONS.map(function (L) {
          var r = per[L.id] || { c: 0, n: 0 }, st = r.c === r.n ? ["green", "متقن"] : r.c >= r.n - 1 && r.n > 1 ? ["blue", "جيد"] : ["red", "يحتاج مراجعة"];
          (st[1] === "يحتاج مراجعة" ? needs : st[1] === "متقن" ? mastered : []).push(L);
          return "<tr><td><a href=\"" + A.lessonUrl(L.id) + '">' + L.id + ". " + L.title + "</a></td><td>" + r.c + " / " + r.n + '</td><td><span class="tag ' + st[0] + '">' + st[1] + "</span></td></tr>";
        }).join("");
        area.innerHTML = '<div class="card result-card"><div class="result-score">' + A.ring(pct, "النسبة") + '</div><div class="rating tag ' + rt.c + '">' + icon(rt.i) + rt.t + "</div>" +
          "<h2>نتيجتك: " + score + " من " + qs.length + '</h2><p class="muted">' + rt.m + "</p>" +
          '<div class="result-stats"><div><b style="color:var(--success)">' + score + '</b><span>صحيحة</span></div><div><b style="color:var(--danger)">' + (qs.length - score) + '</b><span>خاطئة أو متروكة</span></div><div><b>' + Math.floor(secs / 60) + ":" + ("0" + secs % 60).slice(-2) + "</b><span>الوقت المستغرق</span></div></div>" +
          '<div class="btn-row"><button class="btn btn-primary" id="rvAgain">' + icon("refresh") + 'اختبار شامل جديد</button><a class="btn btn-outline" href="index.html">' + icon("home") + "الرئيسية</a></div></div>" +
          '<div class="grid grid-2 mt-2"><div class="card"><h3 style="color:var(--success)">' + icon("checkCircle").replace("<svg", '<svg style="width:22px;height:22px;vertical-align:-5px"') + " دروس تتقنها</h3>" +
          (mastered.length ? "<ul>" + mastered.map(function (L) { return "<li>" + L.title + "</li>"; }).join("") + "</ul>" : '<p class="muted mb-0">لا يوجد بعد درس أجبت عن جميع أسئلته بشكل صحيح.</p>') + "</div>" +
          '<div class="card"><h3 style="color:var(--danger)">' + icon("alert").replace("<svg", '<svg style="width:22px;height:22px;vertical-align:-5px"') + " دروس تحتاج إلى مراجعة</h3>" +
          (needs.length ? "<ul>" + needs.map(function (L) { return '<li><a href="' + A.lessonUrl(L.id) + '">' + L.title + "</a></li>"; }).join("") + "</ul>" : '<p class="muted mb-0">ممتاز! لا توجد دروس ضعيفة.</p>') + "</div></div>" +
          '<div class="card mt-2"><h3>نتيجتك في كل درس</h3><div class="table-wrap"><table class="breakdown"><tr><th>الدرس</th><th>الصحيحة</th><th>المستوى</th></tr>' + rows + "</table></div></div>" +
          '<div class="card mt-2"><div class="review-list" style="margin-top:0"><h3>مراجعة جميع الأسئلة</h3>' + qs.map(function (q, i) { return reviewItem(q, picks[i], i); }).join("") + "</div></div>";
        A.renderMath(area);
        $("#rvAgain").addEventListener("click", function () { s = Store.get(); hist = s.reviews.slice(-3).reverse(); startScreen(); scrollTopSmooth(area); });
        scrollTopSmooth(area);
        if (pct >= 80) A.confetti();
        A.checkBadges();
      }
    }
  }

  /* =====================================================
     القوانين الرياضية
     ===================================================== */
  function pageFormulas() {
    var all = [];
    app.innerHTML = '<div class="container page">' + pageTitle("sigma", "القوانين الرياضية", "جميع قوانين الدروس العشرة مع شرح الرموز ومثال سريع. اضغط زر النسخ لنسخ أي قانون.") +
      '<div class="filters"><div class="search-box">' + icon("search") + '<input type="search" id="fSearch" placeholder="ابحث عن قانون... مثال: التغير المئوي، الميل، الزوايا" aria-label="البحث عن قانون"></div></div>' +
      '<div class="chips scroll" style="margin-bottom:22px">' + LESSONS.map(function (l) { return '<a class="chip" href="#lesson-' + l.id + '">' + l.id + ". " + l.title + "</a>"; }).join("") + "</div>" +
      LESSONS.map(function (l) {
        return '<section class="formula-group" id="lesson-' + l.id + '" data-group><h2><span class="lesson-symbol" style="--c1:' + l.colors[0] + ";--c2:" + l.colors[1] + '">' + l.symbol + "</span>" + l.title +
          '</h2><div class="grid grid-2">' + l.formulas.map(function (f, i) {
            var key = l.id + "-" + i;
            all.push({ key: key, text: f.name + ": " + f.plain, search: norm(l.title + " " + f.name + " " + f.plain + " " + l.keywords) });
            return '<article class="formula-card" data-f="' + key + '"><h3>' + f.name + '</h3><button class="icon-btn copy-btn" data-copy="' + key + '" aria-label="نسخ القانون" title="نسخ القانون">' + icon("copy") + "</button>" +
              (f.tex ? '<div class="f-display">\\[' + f.tex + "\\]</div>" : "") + (f.word ? '<div class="f-display word">' + f.word + "</div>" : "") +
              '<table class="symbols"><tr><th>الرمز</th><th>معناه</th></tr>' + f.symbols.map(function (r) { return "<tr><td>" + r[0] + "</td><td>" + r[1] + "</td></tr>"; }).join("") + "</table>" +
              '<div class="f-ex"><b>مثال سريع: </b>' + f.example + '</div><a class="btn btn-soft btn-sm" href="' + A.lessonUrl(l.id) + '">' + icon("book") + "شرح القانون في الدرس</a></article>";
          }).join("") + "</div></section>";
      }).join("") + '<div class="empty hidden" id="fEmpty">' + icon("search") + "<p>لا توجد قوانين مطابقة لبحثك.</p></div></div>";
    var byKey = {};
    all.forEach(function (x) { byKey[x.key] = x; });
    app.addEventListener("click", function (e) {
      var b = e.target.closest("[data-copy]"); if (!b) return;
      A.copyText(byKey[b.getAttribute("data-copy")].text).then(function (ok) {
        A.toast(ok ? "تم نسخ القانون" : "تعذر النسخ، حدد النص وانسخه يدوياً", ok ? "check" : "alert");
        if (ok) { b.innerHTML = icon("check"); setTimeout(function () { b.innerHTML = icon("copy"); }, 1500); }
      });
    });
    $("#fSearch").addEventListener("input", function () {
      var q = norm(this.value.trim()), any = false;
      $$(".formula-card").forEach(function (c) { var show = !q || byKey[c.getAttribute("data-f")].search.indexOf(q) > -1; c.classList.toggle("hidden", !show); });
      $$("[data-group]").forEach(function (g) { var vis = $$(".formula-card:not(.hidden)", g).length > 0; g.classList.toggle("hidden", !vis); if (vis) any = true; });
      $("#fEmpty").classList.toggle("hidden", any);
    });
  }

  /* =====================================================
     الإنجازات والتقدم
     ===================================================== */
  function pageAchievements() {
    var s = Store.get(), done = A.completedCount(s), pct = Math.round(done / LESSONS.length * 100), avg = A.avgScore(s);
    var earned = Object.keys(s.badges).length;
    app.innerHTML = '<div class="container page">' + pageTitle("trophy", "إنجازاتي", "تابع تقدمك في المنهج، وشاهد الشارات التي حصلت عليها.") +
      '<div class="overview" style="margin-top:0"><div class="card progress-card">' + A.ring(pct, "من المنهج") + "<div><h3>نسبة إكمال المنهج</h3><div class=\"muted\">" + done + " من " + LESSONS.length + " دروس مكتملة</div><div class=\"last\">الشارات: <b>" + earned + "</b> من " + A.BADGES.length + "</div></div></div>" +
      '<div class="grid grid-4">' + stat("c-sky", "clipboard", s.quizAttempts, "اختبارات منجزة") + stat("c-amber", "chart", avg === null ? "—" : avg + "%", "متوسط الدرجات") +
      stat("c-green", "checkCircle", s.totalCorrect, "إجابات صحيحة") + stat("c-blue", "target", s.practice.answered, "مسائل تدريبية") + "</div></div>" +
      '<section class="section"><div class="section-head"><h2><span class="ico">' + icon("award") + '</span>الشارات</h2></div><div class="grid badges-grid">' +
      A.BADGES.map(function (b) {
        var at = s.badges[b.id];
        return '<div class="badge-card ' + (at ? "" : "locked") + '"><div class="badge-icon">' + icon(b.ico) + "</div><h4>" + b.name + "</h4><p>" + b.desc + "</p>" + (at ? '<div class="when-earned">حصلت عليها في ' + A.fmtDate(at) + "</div>" : '<div class="when-earned" style="color:var(--muted)">لم تُفتح بعد</div>') + "</div>";
      }).join("") + "</div></section>" +
      '<section class="section"><div class="section-head"><h2><span class="ico">' + icon("list") + '</span>تقدمك في كل درس</h2></div><div class="card"><div class="table-wrap"><table class="breakdown"><tr><th>الدرس</th><th>القراءة</th><th>الحالة</th><th>أفضل نتيجة</th></tr>' +
      LESSONS.map(function (l) {
        var q = s.quiz[l.id], r = s.completed[l.id] ? 100 : (s.read[l.id] || 0);
        return '<tr><td><a href="' + A.lessonUrl(l.id) + '">' + l.id + ". " + l.title + '</a></td><td style="min-width:110px"><div class="progress sm"><span style="width:' + r + '%"></span></div><small class="muted">' + r + "%</small></td><td>" +
          (s.completed[l.id] ? '<span class="tag green">مكتمل</span>' : '<span class="tag amber">قيد التعلم</span>') + "</td><td>" + (q ? '<a href="quiz.html?id=' + l.id + '">' + q.best + "/10</a>" : '<a class="muted" href="quiz.html?id=' + l.id + '">لم يُختبر</a>') + "</td></tr>";
      }).join("") + "</table></div></div></section>" +
      (s.reviews.length ? '<section class="section"><div class="section-head"><h2><span class="ico">' + icon("chart") + '</span>سجل المراجعات الشاملة</h2></div><div class="card">' + s.reviews.slice().reverse().slice(0, 8).map(function (r) {
        return '<div class="quiz-tile" style="margin-bottom:8px"><span class="qt-num">' + Math.round(r.score / r.total * 100) + '%</span><span class="qt-body"><strong>' + r.score + " من " + r.total + "</strong><small>" + A.fmtDate(r.date) + "</small></span></div>";
      }).join("") + "</div></section>" : "") +
      '<section class="section"><div class="card"><h3>إعادة ضبط التقدم</h3><p class="muted">سيؤدي ذلك إلى حذف جميع بياناتك المحفوظة على هذا الجهاز: الدروس المكتملة، والدرجات، والشارات.</p><button class="btn btn-danger-outline" id="resetBtn">' + icon("trash") + "حذف التقدم والبدء من جديد</button></div></section></div>";
    $("#resetBtn").addEventListener("click", function () {
      A.confirmBox("حذف كل التقدم؟", "لا يمكن التراجع عن هذه الخطوة.", "نعم، احذف", function () { Store.reset(); A.toast("تم حذف التقدم", "trash"); setTimeout(function () { location.reload(); }, 600); });
    });
  }

  function page404() {
    app.innerHTML = '<div class="container page"><div class="card empty" style="padding:50px 20px"><div class="brand-logo" style="margin:0 auto 14px;width:70px;height:70px;font-size:34px">؟</div><h1>الصفحة غير موجودة</h1><p>يبدو أن الرابط غير صحيح.</p><a class="btn btn-primary" href="index.html">' + icon("home") + "العودة إلى الرئيسية</a></div></div>";
  }

  /* ---------------- التشغيل ---------------- */
  var ROUTES = { home: [pageHome, "home"], lessons: [pageLessons, "lessons"], lesson: [pageLesson, "lessons"], quiz: [pageQuiz, "quiz"], practice: [pagePractice, "practice"], review: [pageReview, "review"], formulas: [pageFormulas, "formulas"], achievements: [pageAchievements, ""], notfound: [page404, ""] };
  function boot() {
    var page = document.body.getAttribute("data-page") || "home", r = ROUTES[page] || ROUTES.home;
    A.renderShell(r[1]);
    try { r[0](); }
    catch (e) {
      if (window.console) console.error(e);
      app.innerHTML = '<div class="container page"><div class="card empty"><h2>حدث خطأ غير متوقع</h2><p>حاول تحديث الصفحة. إذا استمرت المشكلة فارجع إلى الصفحة الرئيسية.</p><a class="btn btn-primary" href="index.html">الرئيسية</a></div></div>';
    }
    A.renderMath(app);
    if (location.hash) { var t = document.getElementById(location.hash.slice(1)); if (t) setTimeout(function () { t.scrollIntoView(); }, 80); }
  }
  boot();
})();
