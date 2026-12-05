/* =========================================================
   مولّد المسائل العشوائية — تتغير الأرقام في كل مرة مع حلول مفصلة
   كل مولّد: gen(level, rng) => { q, options, answer, solution }
   level: 1 سهل، 2 متوسط، 3 صعب. rng: دالة عشوائية (0..1)
   ========================================================= */
(function () {
  "use strict";
  var R = String.raw;

  /* ---------- أدوات مساعدة ---------- */
  function ri(rng, a, b) { return a + Math.floor(rng() * (b - a + 1)); }
  function pick(rng, arr) { return arr[Math.floor(rng() * arr.length)]; }
  function round2(n) { return Math.round(n * 100) / 100; }
  function fmt(n) {
    n = round2(n);
    if (Object.is(n, -0)) n = 0;
    return String(n);
  }
  function M(n) { return "\\(" + fmt(n) + "\\)"; }            /* عدد داخل KaTeX */
  function gcd(a, b) { a = Math.abs(a); b = Math.abs(b); while (b) { var t = b; b = a % b; a = t; } return a; }
  function shuffle(rng, arr) {
    for (var i = arr.length - 1; i > 0; i--) { var j = Math.floor(rng() * (i + 1)); var t = arr[i]; arr[i] = arr[j]; arr[j] = t; }
    return arr;
  }
  /* أعداد تجعل النسبة p% من N عدداً صحيحاً */
  function multipleFor(p) { return 100 / gcd(p, 100); }
  function niceN(rng, p, min, max) {
    var step = multipleFor(p);
    var lo = Math.ceil(min / step), hi = Math.floor(max / step);
    if (hi < lo) hi = lo;
    return step * ri(rng, lo, hi);
  }

  /* خيارات رقمية: correct + مشتتات؛ تُزال المكررات وتُكمَّل تلقائياً */
  function numOptions(rng, correct, wrongs, unit, opts) {
    opts = opts || {};
    unit = unit ? " " + unit : "";
    var allowNeg = !!opts.allowNeg;
    var seen = {}, vals = [];
    function add(v) {
      if (typeof v !== "number" || !isFinite(v)) return;
      v = round2(v);
      if (!allowNeg && v < 0) return;
      var key = fmt(v);
      if (seen[key]) return;
      seen[key] = 1; vals.push(v);
    }
    add(correct);
    wrongs.forEach(add);
    var deltas = [1, 2, -1, 3, -2, 5, 10, -5, 4, 6];
    var base = Math.abs(correct) >= 20 ? Math.max(1, Math.round(Math.abs(correct) / 10)) : 1;
    for (var i = 0; vals.length < 4 && i < 40; i++) add(correct + deltas[i % deltas.length] * base * (1 + Math.floor(i / deltas.length)));
    vals = vals.slice(0, 4);
    var c = fmt(correct);
    var fmtFn = opts.fmt || function (v) { return M(v) + unit; };
    var list = shuffle(rng, vals.map(function (v) { return { t: fmtFn(v), ok: fmt(v) === c }; }));
    return { options: list.map(function (o) { return o.t; }), answer: list.findIndex(function (o) { return o.ok; }) };
  }
  /* خيارات نصية */
  function textOptions(rng, correct, wrongs, extras) {
    var seen = {}, arr = [];
    [correct].concat(wrongs, extras || []).forEach(function (t) { if (!seen[t] && arr.length < 4) { seen[t] = 1; arr.push(t); } });
    var list = shuffle(rng, arr.map(function (t) { return { t: t, ok: t === correct }; }));
    return { options: list.map(function (o) { return o.t; }), answer: list.findIndex(function (o) { return o.ok; }) };
  }
  function steps(arr) { return "<ol>" + arr.map(function (s) { return "<li>" + s + "</li>"; }).join("") + "</ol>"; }
  function table(rows) {
    var h = '<div class="table-wrap"><table class="data"><tbody>';
    rows.forEach(function (r) { h += "<tr><th>" + r[0] + "</th>" + r.slice(1).map(function (c) { return "<td>" + fmt(c) + "</td>"; }).join("") + "</tr>"; });
    return h + "</tbody></table></div>";
  }
  /* تصحيح تمييز العدد مع كلمة «ريال» بحسب القواعد العربية */
  function riyalWord(n) {
    if (n % 1 !== 0) return "ريال";
    var m = n % 100;
    if (m >= 3 && m <= 10) return "ريالات";
    if (m >= 11) return "ريالاً";
    return "ريال";
  }
  function fixRiyal(str) {
    return String(str).replace(/(\d+(?:\.\d+)?)(\\\)|\})?(\s)(ريالاً|ريالات|ريال)(?![\u0600-\u06FF])/g, function (all, num, close, sp) {
      return num + (close || "") + sp + riyalWord(parseFloat(num));
    });
  }
  function out(q, o, sol) {
    return { q: fixRiyal(q), options: o.options.map(fixRiyal), answer: o.answer, solution: fixRiyal(sol) };
  }

  /* ===================================================== الدرس 1 */
  function g1(level, rng) {
    var items = [["دفاتر", "الدفتر الواحد"], ["أقلام", "القلم الواحد"], ["علب عصير", "العلبة الواحدة"], ["كتب", "الكتاب الواحد"], ["كراسات رسم", "الكراسة الواحدة"]];
    if (level === 1) {
      var it = pick(rng, items), k = pick(rng, [2, 3, 4, 5, 6, 7, 8, 9, 12, 15]), n = ri(rng, 3, 10);
      if (rng() < 0.5) {
        return out(R`في علاقة متناسبة، ثمن ${it[1]} ${k} ريال. ما ثمن ${n} ${it[0]}؟`,
          numOptions(rng, k * n, [k + n, k * (n - 1), k * n + k], "ريالاً"),
          steps([R`ثابت التناسب \(k = ${k}\) (ثمن القطعة الواحدة).`, R`نستخدم \(y = kx\): \(y = ${k} \times ${n}\).`, R`\(y = ${k * n}\) ريالاً.`]));
      }
      return out(R`في علاقة متناسبة، ثمن ${n} ${it[0]} هو ${k * n} ريالاً. ما ثابت التناسب (ثمن ${it[1]})؟`,
        numOptions(rng, k, [k * n * n, k * n - n, k + 1], "ريالات"),
        steps([R`ثابت التناسب \(k = \frac{y}{x}\).`, R`\(k = \frac{${k * n}}{${n}} = ${k}\) ريالات.`]));
    }
    if (level === 2) {
      var xs = shuffle(rng, [1, 2, 3, 4, 5, 6]).slice(0, 3).sort(function (a, b) { return a - b; });
      var k2 = ri(rng, 2, 9), prop = rng() < 0.5, b = prop ? 0 : ri(rng, 2, 12);
      var ys = xs.map(function (x) { return k2 * x + b; });
      var tb = table([["\\(x\\)"].concat(xs), ["\\(y\\)"].concat(ys)]);
      var ratios = xs.map(function (x, i) { return R`\(\frac{${ys[i]}}{${x}} = ${fmt(ys[i] / x)}\)`; }).join(" ، ");
      var C1 = "متناسبة، وثابت التناسب " + k2, NOT = "غير متناسبة لأن النسب مختلفة";
      var r1 = fmt(ys[0] / xs[0]);
      var o = prop ? textOptions(rng, C1, [NOT, "متناسبة، وثابت التناسب " + (k2 + 1), "متناسبة، وثابت التناسب " + ys[2]], ["متناسبة، وثابت التناسب " + (k2 * 2)])
                   : textOptions(rng, NOT, ["متناسبة، وثابت التناسب " + r1, "متناسبة، وثابت التناسب " + k2, "متناسبة، وثابت التناسب " + b], ["متناسبة، وثابت التناسب " + (k2 + b + 1)]);
      return out("هل العلاقة في الجدول متناسبة؟" + tb, o,
        steps([R`نحسب النسبة \(\frac{y}{x}\) لكل عمود: ${ratios}`, prop ? R`جميع النسب متساوية، إذن العلاقة متناسبة وثابت التناسب \(k = ${k2}\).` : "النسب غير متساوية، إذن العلاقة غير متناسبة."]));
    }
    var kk = pick(rng, [1.5, 2.5, 3.5, 4.5, 1.25, 0.75, 6.5]), x1 = ri(rng, 2, 9), x2 = ri(rng, 10, 24);
    var y1 = round2(kk * x1);
    return out(R`في علاقة متناسبة، إذا كانت \(y = ${fmt(y1)}\) عندما \(x = ${x1}\)، فما قيمة \(y\) عندما \(x = ${x2}\)؟`,
      numOptions(rng, kk * x2, [y1 + (x2 - x1), y1 * x2, x2 / kk]),
      steps([R`نوجد ثابت التناسب: \(k = \frac{${fmt(y1)}}{${x1}} = ${fmt(kk)}\).`, R`نكتب المعادلة \(y = ${fmt(kk)}x\).`, R`نعوض \(x = ${x2}\): \(y = ${fmt(kk)} \times ${x2} = ${fmt(kk * x2)}\).`]));
  }

  /* ===================================================== الدرس 2 */
  function g2(level, rng) {
    if (level === 1) {
      var ctx = pick(rng, [
        { a: "قطعت سيارة", u1: "ساعة", u2: "كم", unit: "كم لكل ساعة", r: pick(rng, [40, 45, 50, 55, 60, 65, 70, 75, 80, 90]), y0: [30, 200] },
        { a: "طول نبتة", u1: "أسبوع", u2: "سم", unit: "سم لكل أسبوع", r: ri(rng, 2, 6), y0: [2, 15] },
        { a: "مدخرات ريم", u1: "أسبوع", u2: "ريال", unit: "ريال لكل أسبوع", r: pick(rng, [15, 20, 25, 30, 40, 50]), y0: [50, 300] }
      ]);
      var x1 = ri(rng, 1, 4), dx = ri(rng, 2, 5), x2 = x1 + dx, y1 = ri(rng, ctx.y0[0], ctx.y0[1]), y2 = y1 + ctx.r * dx;
      var hrs = function (n) { return n === 1 ? "ساعة واحدة" : n === 2 ? "ساعتين" : n + " ساعات"; };
      var lead = ctx.a === "قطعت سيارة" ? R`قطعت سيارة ${y1} كم بعد ${hrs(x1)} من انطلاقها، و ${y2} كم بعد ${hrs(x2)}.`
        : ctx.a === "طول نبتة" ? R`كان طول نبتة ${y1} سم في نهاية الأسبوع ${x1}، وأصبح ${y2} سم في نهاية الأسبوع ${x2}.`
        : R`كانت مدخرات ريم ${y1} ريالاً في الأسبوع ${x1}، وأصبحت ${y2} ريالاً في الأسبوع ${x2}.`;
      return out(lead + " ما معدل التغير؟", numOptions(rng, ctx.r, [y2 - y1, round2(y2 / x2), ctx.r + dx], ctx.unit),
        steps([R`معدل التغير \(= \frac{y_2 - y_1}{x_2 - x_1}\)`, R`\(= \frac{${y2} - ${y1}}{${x2} - ${x1}} = \frac{${y2 - y1}}{${dx}}\)`, R`\(= ${ctx.r}\) ${ctx.unit}.`]));
    }
    if (level === 2) {
      if (rng() < 0.5) {
        var t1 = ri(rng, 1, 4), dt = ri(rng, 2, 5), t2 = t1 + dt, r = -ri(rng, 1, 4), T1 = ri(rng, 30, 44), T2 = T1 + r * dt;
        return out(R`كانت درجة الحرارة \(${T1}^\circ\) الساعة ${t1} مساءً، وأصبحت \(${T2}^\circ\) الساعة ${t2} مساءً. ما معدل التغير في درجة الحرارة؟`,
          numOptions(rng, r, [-r, T2 - T1, r - 1], "درجة لكل ساعة", { allowNeg: true }),
          steps([R`معدل التغير \(= \frac{${T2} - ${T1}}{${t2} - ${t1}} = \frac{${T2 - T1}}{${dt}} = ${r}\)`, "الإشارة السالبة تعني أن درجة الحرارة تنخفض."]));
      }
      var w1 = ri(rng, 1, 4), dw = ri(rng, 2, 6), w2 = w1 + dw, rr = -pick(rng, [10, 15, 20, 25, 30, 40, 50]), B1 = ri(rng, 40, 90) * 10, B2 = B1 + rr * dw;
      return out(R`كان رصيد سلمى ${B1} ريالاً في الأسبوع ${w1}، وأصبح ${B2} ريالاً في الأسبوع ${w2}. ما معدل التغير في رصيدها؟`,
        numOptions(rng, rr, [-rr, B2 - B1, rr * 2], "ريالاً لكل أسبوع", { allowNeg: true }),
        steps([R`معدل التغير \(= \frac{${B2} - ${B1}}{${w2} - ${w1}} = \frac{${B2 - B1}}{${dw}} = ${rr}\)`, R`أي أن الرصيد يقل ${-rr} ريالاً كل أسبوع.`]));
    }
    var step = pick(rng, [1, 2]), xs = [0, step, 2 * step, 3 * step];
    var incs = shuffle(rng, [2, 4, 6, 8, 10, 12]).slice(0, 3).map(function (v) { return v * step; });
    var y = [ri(rng, 10, 40)];
    incs.forEach(function (d) { y.push(y[y.length - 1] + d); });
    var maxI = incs.indexOf(Math.max.apply(null, incs));
    var labels = [0, 1, 2].map(function (i) { return "من " + xs[i] + " إلى " + xs[i + 1]; });
    var rates = incs.map(function (d, i) { return R`${labels[i]}: \(\frac{${d}}{${step}} = ${fmt(d / step)}\)`; });
    return out("يبين الجدول عدد زوار موقع (بالمئات) خلال عدة أيام. في أي فترة كان معدل التغير أكبر؟" + table([["اليوم"].concat(xs), ["الزوار"].concat(y)]),
      textOptions(rng, labels[maxI], labels.filter(function (_, i) { return i !== maxI; }).concat(["المعدل متساوٍ في جميع الفترات"])),
      steps(["نحسب معدل التغير لكل فترة: " + rates.join(" ، "), R`أكبر معدل ${fmt(incs[maxI] / step)} في الفترة ${labels[maxI]}.`]));
  }

  /* ===================================================== الدرس 3 */
  function g3(level, rng) {
    if (level === 1) {
      var m = ri(rng, 2, 15), xs = [1, 2, 3, 4], ys = xs.map(function (x) { return m * x; });
      return out("ما المعدل الثابت للتغير في الجدول؟" + table([["الساعات"].concat(xs), ["الأجر (ريال)"].concat(ys)]),
        numOptions(rng, m, [4 * m, m + 1, m * 2], "ريالاً لكل ساعة"),
        steps([R`\(m = \frac{${ys[1]} - ${ys[0]}}{2 - 1} = ${m}\)`, R`والمعدل نفسه بين أي عمودين، فهو المعدل الثابت: ${m} ريالاً لكل ساعة.`]));
    }
    if (level === 2) {
      var m2 = pick(rng, [2, 3, 4, 5, 6, -2, -3, -5, 7]), prop = rng() < 0.3, b = prop ? 0 : ri(rng, 1, 15) * (rng() < 0.8 ? 1 : 2);
      if (!prop && b === m2) b += 1;
      if (m2 < 0 && !prop) b += 30;
      var xs2 = [1, 2, 3, 4], ys2 = xs2.map(function (x) { return m2 * x + b; });
      var C = prop ? m2 + "، ومتناسبة" : m2 + "، وغير متناسبة";
      var o = prop ? textOptions(rng, C, [m2 + "، وغير متناسبة", (m2 * 2) + "، ومتناسبة", (m2 + 1) + "، ومتناسبة"])
                   : textOptions(rng, C, [m2 + "، ومتناسبة", b + "، وغير متناسبة", fmt(ys2[0]) + "، ومتناسبة"], [(m2 + 2) + "، وغير متناسبة"]);
      return out("ما المعدل الثابت للتغير في الجدول؟ وهل العلاقة متناسبة؟" + table([["\\(x\\)"].concat(xs2), ["\\(y\\)"].concat(ys2)]), {
        options: o.options.map(function (t) { return t.replace(/^(-?\d+)/, "\\($1\\)"); }), answer: o.answer
      }, steps([R`\(m = \frac{${ys2[1]} - ${ys2[0]}}{2 - 1} = ${m2}\)، والفروق متساوية بين جميع الأعمدة.`,
        R`عند \(x = 0\) تكون \(y = ${ys2[0]} - (${m2}) = ${b}\).`,
        prop ? "إذن المستقيم يمر بنقطة الأصل، والعلاقة متناسبة." : R`بما أن \(y \neq 0\) عندما \(x = 0\) فالعلاقة غير متناسبة.`]));
    }
    var m3 = pick(rng, [2, 3, 4, 5, 6, 7, 8, 9]), b3 = ri(rng, 1, 20), x1 = ri(rng, 1, 5), x2 = x1 + ri(rng, 2, 5), x3 = x2 + ri(rng, 2, 6);
    var y1 = m3 * x1 + b3, y2 = m3 * x2 + b3, ans = m3 * x3 + b3;
    return out(R`علاقة خطية تمر بالنقطتين \((${x1}, ${y1})\) و \((${x2}, ${y2})\). ما قيمة \(y\) عندما \(x = ${x3}\)؟`,
      numOptions(rng, ans, [m3 * x3, y2 + (x3 - x2), y1 * x3 / x1]),
      steps([R`المعدل الثابت: \(m = \frac{${y2} - ${y1}}{${x2} - ${x1}} = \frac{${y2 - y1}}{${x2 - x1}} = ${m3}\)`,
        R`من \(x = ${x2}\) إلى \(x = ${x3}\) تزيد \(x\) بمقدار ${x3 - x2}، فتزيد \(y\) بمقدار \(${m3} \times ${x3 - x2} = ${m3 * (x3 - x2)}\).`,
        R`\(y = ${y2} + ${m3 * (x3 - x2)} = ${ans}\)`]));
  }

  /* ===================================================== الدرس 4 */
  function g4(level, rng) {
    if (level === 1) {
      var a = ri(rng, 1, 9), b = ri(rng, 2, 9), k = ri(rng, 2, 6);
      if (a === b) b += 1;
      return out(R`حل التناسب: \(\frac{${a}}{${b}} = \frac{x}{${b * k}}\)`,
        numOptions(rng, a * k, [a + b * k - b, a * b * k, b * k - a], "", { fmt: function (v) { return R`\(x = ${fmt(v)}\)`; } }),
        steps([R`نضرب تبادلياً: \(${b}x = ${a} \times ${b * k} = ${a * b * k}\)`, R`نقسم على ${b}: \(x = \frac{${a * b * k}}{${b}} = ${a * k}\)`]));
    }
    if (level === 2) {
      if (rng() < 0.5) {
        var p = pick(rng, [1.5, 2, 2.5, 3, 3.5, 4, 4.5, 5, 6, 7.5]), n1 = ri(rng, 3, 6), n2 = ri(rng, 7, 15), c1 = round2(p * n1);
        return out(R`ثمن ${n1} علب ${fmt(c1)} ريالاً. ما ثمن ${n2} ${n2 <= 10 ? "علب" : "علبة"} بالسعر نفسه؟`,
          numOptions(rng, p * n2, [c1 + (n2 - n1), c1 * n2, n2 * n1 / c1], "ريالاً"),
          steps([R`نكتب التناسب: \(\frac{${n1}}{${fmt(c1)}} = \frac{${n2}}{x}\)`, R`نضرب تبادلياً: \(${n1}x = ${fmt(c1)} \times ${n2} = ${fmt(c1 * n2)}\)`, R`\(x = \frac{${fmt(c1 * n2)}}{${n1}} = ${fmt(p * n2)}\) ريالاً.`]));
      }
      var s = pick(rng, [5, 10, 20, 25, 40, 50]), d = ri(rng, 3, 19) / 2;
      return out(R`مقياس رسم خريطة 1 سم : ${s} كم. إذا كانت المسافة بين مدينتين على الخريطة ${fmt(d)} سم، فما المسافة الحقيقية؟`,
        numOptions(rng, s * d, [s + d, s * d / 10, s * (d + 1)], "كم"),
        steps([R`\(\frac{1}{${s}} = \frac{${fmt(d)}}{x}\)`, R`نضرب تبادلياً: \(x = ${s} \times ${fmt(d)} = ${fmt(s * d)}\) كم.`]));
    }
    var pq = pick(rng, [[2, 3], [3, 4], [2, 5], [3, 5], [4, 5], [3, 7], [5, 6], [4, 7], [2, 7]]);
    if (rng() < 0.5) pq = [pq[1], pq[0]];
    var m1 = ri(rng, 1, 6), m2 = ri(rng, 2, 7);
    if (m1 === m2) m2 += 1;
    var A = pq[0] * m1, X = pq[1] * m1, Cc = pq[0] * m2, D = pq[1] * m2;
    return out(R`حل التناسب: \(\frac{${A}}{x} = \frac{${Cc}}{${D}}\)`,
      numOptions(rng, X, [A * Cc / D, Cc * D / A, D - Cc + A], "", { fmt: function (v) { return R`\(x = ${fmt(v)}\)`; } }),
      steps([R`نضرب تبادلياً: \(${Cc}x = ${A} \times ${D} = ${A * D}\)`, R`نقسم على ${Cc}: \(x = \frac{${A * D}}{${Cc}} = ${X}\)`, R`تحقق: \(\frac{${A}}{${X}}\) و \(\frac{${Cc}}{${D}}\) كلتاهما تساوي \(\frac{${pq[0]}}{${pq[1]}}\) ✓`]));
  }

  /* ===================================================== الدرس 5 */
  function g5(level, rng) {
    if (level === 1) {
      var k = ri(rng, 2, 5), s = ri(rng, 2, 12);
      return out(R`مضلعان متشابهان، معامل التشابه من الأصغر إلى الأكبر ${k}. إذا كان طول ضلع في المضلع الأصغر ${s} سم، فما طول الضلع المناظر له في الأكبر؟`,
        numOptions(rng, s * k, [s + k, s * (k + 1), s * k + s], "سم"),
        steps([R`الضلع في الأكبر = الضلع في الأصغر × معامل التشابه.`, R`\(${s} \times ${k} = ${s * k}\) سم.`]));
    }
    if (level === 2) {
      if (rng() < 0.35) {
        var A = ri(rng, 30, 80), B = ri(rng, 30, 100);
        if (A + B > 160) B = 160 - A;
        var C = 180 - A - B;
        return out(R`\(\triangle ABC \sim \triangle DEF\). إذا كان \(\angle A = ${A}^\circ\) و \(\angle B = ${B}^\circ\)، فما قياس \(\angle F\)؟`,
          numOptions(rng, C, [A, B, A + B], "", { fmt: function (v) { return R`\(${fmt(v)}^\circ\)`; } }),
          steps([R`\(\angle C = 180^\circ - (${A}^\circ + ${B}^\circ) = ${C}^\circ\)`, R`\(\angle F\) تناظر \(\angle C\)، والزوايا المتناظرة متطابقة، إذن \(\angle F = ${C}^\circ\).`]));
      }
      var kk = pick(rng, [[3, 2], [5, 2], [2, 3], [4, 3], [3, 4], [5, 3], [3, 5]]);
      var ab = kk[1] * ri(rng, 2, 6), bc = kk[1] * ri(rng, 2, 7);
      if (ab === bc) bc += kk[1];
      var de = ab * kk[0] / kk[1], ef = bc * kk[0] / kk[1];
      return out(R`\(\triangle ABC \sim \triangle DEF\)، حيث \(AB = ${ab}\) ، \(BC = ${bc}\) ، \(DE = ${de}\). أوجد \(EF\).`,
        numOptions(rng, ef, [bc + de - ab, bc * ab / de, de * bc]),
        steps([R`\(\frac{AB}{DE} = \frac{BC}{EF}\) ← \(\frac{${ab}}{${de}} = \frac{${bc}}{EF}\)`, R`نضرب تبادلياً: \(${ab} \cdot EF = ${de} \times ${bc} = ${de * bc}\)`, R`\(EF = \frac{${de * bc}}{${ab}} = ${fmt(ef)}\)`]));
    }
    if (rng() < 0.5) {
      var hs = pick(rng, [[1.5, 3], [1.6, 2], [1.8, 1.5], [1.5, 1.2], [1.8, 2.4], [1.6, 3.2], [1.7, 3.4], [1.2, 1.6]]), mm = ri(rng, 4, 12);
      var h = hs[0], sh = hs[1], T = round2(sh * mm), H = round2(h * mm);
      return out(R`شخص طوله ${fmt(h)} م، وطول ظله ${fmt(sh)} م. وفي الوقت نفسه كان طول ظل عمود ${fmt(T)} م. ما ارتفاع العمود؟`,
        numOptions(rng, H, [T * sh / h, h + T - sh, T - sh], "م"),
        steps([R`المثلثان المتكونان من الجسم وظله متشابهان: \(\frac{${fmt(h)}}{${fmt(sh)}} = \frac{x}{${fmt(T)}}\)`, R`نضرب تبادلياً: \(${fmt(sh)}x = ${fmt(h)} \times ${fmt(T)} = ${fmt(h * T)}\)`, R`\(x = ${fmt(H)}\) م.`]));
    }
    var sc = pick(rng, [[5, 2], [3, 2], [4, 3], [5, 3], [7, 2], [2, 5]]), P = sc[1] * ri(rng, 3, 15), BigP = P * sc[0] / sc[1];
    return out(R`مضلعان متشابهان، معامل التشابه من الأول إلى الثاني \(\frac{${sc[0]}}{${sc[1]}}\)، ومحيط الأول ${P} سم. ما محيط الثاني؟`,
      numOptions(rng, BigP, [P * sc[1] / sc[0], P * sc[0], P + sc[0] - sc[1]], "سم"),
      steps([R`نسبة المحيطين تساوي معامل التشابه: \(\frac{x}{${P}} = \frac{${sc[0]}}{${sc[1]}}\)`, R`\(${sc[1]}x = ${P * sc[0]}\) ← \(x = ${fmt(BigP)}\) سم.`]));
  }

  /* ===================================================== الدرس 6 */
  function g6(level, rng) {
    if (level === 1) {
      var t = pick(rng, [10, 50, 25]), N;
      if (t === 10) { N = ri(rng, 3, 99) * 10; return out(R`أوجد ذهنياً: \(10\%\) من ${N}`, numOptions(rng, N / 10, [N / 100, N / 5, N / 10 + 10]), steps([R`10% تعني القسمة على 10 (ننقل الفاصلة منزلة واحدة لليسار).`, R`\(${N} \div 10 = ${fmt(N / 10)}\)`])); }
      if (t === 50) { N = ri(rng, 6, 99) * 2; return out(R`أوجد ذهنياً: \(50\%\) من ${N}`, numOptions(rng, N / 2, [N / 5, N / 4, N * 2]), steps([R`\(50\% = \frac{1}{2}\)`, R`نصف ${N} = ${N / 2}`])); }
      N = ri(rng, 5, 50) * 4;
      return out(R`أوجد ذهنياً: \(25\%\) من ${N}`, numOptions(rng, N / 4, [N / 2, N / 5, N - N / 4]), steps([R`\(25\% = \frac{1}{4}\)`, R`ربع ${N} = \(${N} \div 4 = ${N / 4}\)`]));
    }
    if (level === 2) {
      var p = pick(rng, [1, 3, 5, 20, 30, 40, 60, 75]), N2 = niceN(rng, p, 40, 900), ans = p * N2 / 100;
      var how = {
        1: [R`1% يعني القسمة على 100: \(${N2} \div 100 = ${fmt(ans)}\)`],
        3: [R`1% من ${N2} = ${fmt(N2 / 100)}`, R`3% = 3 × ${fmt(N2 / 100)} = ${fmt(ans)}`],
        5: [R`10% من ${N2} = ${fmt(N2 / 10)}`, R`5% نصف 10% = ${fmt(ans)}`],
        20: [R`\(20\% = \frac{1}{5}\)`, R`\(${N2} \div 5 = ${fmt(ans)}\)`],
        30: [R`10% من ${N2} = ${fmt(N2 / 10)}`, R`30% = 3 × ${fmt(N2 / 10)} = ${fmt(ans)}`],
        40: [R`10% من ${N2} = ${fmt(N2 / 10)}`, R`40% = 4 × ${fmt(N2 / 10)} = ${fmt(ans)}`],
        60: [R`10% من ${N2} = ${fmt(N2 / 10)}`, R`60% = 6 × ${fmt(N2 / 10)} = ${fmt(ans)}`],
        75: [R`\(75\% = \frac{3}{4}\)`, R`ربع ${N2} = ${fmt(N2 / 4)}، إذن ثلاثة أرباع = ${fmt(ans)}`]
      }[p];
      return out(R`أوجد ذهنياً: \(${p}\%\) من ${N2}`, numOptions(rng, ans, [ans * 10, ans / 10, ans + p, N2 - ans]), steps(how));
    }
    var d = pick(rng, [15, 20, 25, 35]), price = niceN(rng, d, 60, 600), disc = d * price / 100, askFinal = rng() < 0.5;
    var how2 = d === 15 ? R`10% من ${price} = ${fmt(price / 10)}، و 5% = ${fmt(price / 20)}، إذن 15% = ${fmt(disc)}`
      : d === 35 ? R`10% = ${fmt(price / 10)}، و 30% = ${fmt(3 * price / 10)}، و 5% = ${fmt(price / 20)}، إذن 35% = ${fmt(disc)}`
      : d === 20 ? R`\(20\% = \frac{1}{5}\): \(${price} \div 5 = ${fmt(disc)}\)` : R`\(25\% = \frac{1}{4}\): \(${price} \div 4 = ${fmt(disc)}\)`;
    if (askFinal) {
      return out(R`سعر جهاز ${price} ريالاً، وعليه خصم ${d}%. ما سعره بعد الخصم؟`,
        numOptions(rng, price - disc, [disc, price + disc, price - d], "ريالاً"),
        steps(["قيمة الخصم: " + how2 + " ريالاً.", R`السعر بعد الخصم: \(${price} - ${fmt(disc)} = ${fmt(price - disc)}\) ريالاً.`]));
    }
    return out(R`سعر حقيبة ${price} ريالاً، وعليها خصم ${d}%. كم ريالاً يوفّر المشتري؟`,
      numOptions(rng, disc, [price - disc, disc * 2, d], "ريالاً"),
      steps([how2 + " ريالاً.", "قيمة التوفير هي قيمة الخصم نفسها."]));
  }

  /* ===================================================== الدرس 7 */
  function g7(level, rng) {
    function off(r) { var v = ri(r, 1, 4); return r() < 0.5 ? -v : v; }
    if (level === 1) {
      var H = ri(rng, 2, 9), N = H * 100 + off(rng), p = pick(rng, [48, 49, 51, 52]);
      return out(R`أفضل تقدير لـ \(${p}\%\) من ${N} هو:`, numOptions(rng, 50 * H, [25 * H, 100 * H, 5 * H]),
        steps([R`نقرّب \(${p}\% \approx 50\% = \frac{1}{2}\)، ونقرّب ${N} ≈ ${H * 100}.`, R`\(\frac{1}{2} \times ${H * 100} = ${50 * H}\)`]));
    }
    if (level === 2) {
      var kind = pick(rng, [
        { near: [24, 26], easy: 25, den: 4, frac: R`\frac{1}{4}` },
        { near: [19, 21], easy: 20, den: 5, frac: R`\frac{1}{5}` },
        { near: [9, 11], easy: 10, den: 10, frac: R`\frac{1}{10}` },
        { near: [32, 34], easy: R`33\frac{1}{3}`, den: 3, frac: R`\frac{1}{3}` }
      ]);
      var m = ri(rng, 8, 40), base = kind.den * m, N2 = base + (rng() < 0.5 ? -1 : 1) * ri(rng, 1, 2), pp = pick(rng, kind.near);
      return out(R`قدّر: \(${pp}\%\) من ${N2}`, numOptions(rng, m, [m * 2, base - m, m + 10]),
        steps([R`نقرّب \(${pp}\% \approx ${kind.easy}\% = ${kind.frac}\)، ونقرّب ${N2} إلى العدد المتناغم ${base}.`, R`\(${kind.frac} \times ${base} = ${m}\)`]));
    }
    var v = pick(rng, ["half", "150", "pct"]);
    if (v === "half") {
      var h = ri(rng, 2, 9), N3 = 200 * h + off(rng);
      return out(R`قدّر: \(0.5\%\) من ${N3}`, numOptions(rng, h, [10 * h, 2 * h, 100 * h]),
        steps([R`نقرّب ${N3} ≈ ${200 * h}.`, R`1% من ${200 * h} = ${2 * h}.`, R`0.5% نصف 1% ← ${h}.`]));
    }
    if (v === "150") {
      var mm = ri(rng, 10, 40), N4 = 2 * mm + (rng() < 0.5 ? -1 : 1), p4 = pick(rng, [148, 149, 151, 152]);
      return out(R`قدّر: \(${p4}\%\) من ${N4}`, numOptions(rng, 3 * mm, [mm, 2 * mm, 5 * mm]),
        steps([R`نقرّب \(${p4}\% \approx 150\%\) و ${N4} ≈ ${2 * mm}.`, R`150% = العدد + نصفه: \(${2 * mm} + ${mm} = ${3 * mm}\)`]));
    }
    var F = pick(rng, [[1, 2, 50], [1, 4, 25], [1, 3, 33], [3, 4, 75], [1, 5, 20], [2, 5, 40]]);
    var k = ri(rng, 6, 20), b = F[1] * k + (rng() < 0.5 ? -1 : 1), a = F[0] * k + (rng() < 0.5 ? -1 : 1);
    var pcts = [50, 25, 33, 75, 20, 40, 10, 60].filter(function (x) { return x !== F[2]; });
    var o = textOptions(rng, F[2] + "%", [a + "%", pick(rng, pcts) + "%"].concat(shuffle(rng, pcts.slice()).map(function (x) { return x + "%"; })));
    return out(R`أجاب ${a} طالباً من أصل ${b} طالباً بـ «نعم» في استطلاع. ما النسبة المئوية التقريبية؟`, o,
      steps([R`نقرّب: \(\frac{${a}}{${b}} \approx \frac{${F[0] * k}}{${F[1] * k}} = \frac{${F[0]}}{${F[1]}}\)`, R`\(\frac{${F[0]}}{${F[1]}} \approx ${F[2]}\%\)`]));
  }

  /* ===================================================== الدرس 8 */
  function g8(level, rng) {
    var P = [5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 60, 65, 70, 75, 80, 85, 90];
    if (level === 1) {
      var p = pick(rng, P), W = niceN(rng, p, 20, 400), a = p * W / 100;
      return out(R`ما \(${p}\%\) من ${W}؟`, numOptions(rng, a, [a * 10, a / 10, W - a, a + p]),
        steps([R`الجزء = النسبة × الكل`, R`نحوّل النسبة: \(${p}\% = ${fmt(p / 100)}\)`, R`\(${fmt(p / 100)} \times ${W} = ${fmt(a)}\)`]));
    }
    if (level === 2) {
      var p2 = pick(rng, P), W2 = niceN(rng, p2, 20, 80), a2 = p2 * W2 / 100;
      var qtext = rng() < 0.5 ? R`في اختبار من ${W2} سؤالاً، أجاب طالب عن ${a2} سؤالاً إجابة صحيحة. ما نسبة إجاباته الصحيحة؟`
        : R`ما النسبة المئوية التي يمثلها العدد ${a2} من ${W2}؟`;
      return out(qtext, numOptions(rng, p2, [a2, 100 - p2, p2 + 5, round2(W2 / a2 * 10)], "", { fmt: function (v) { return R`\(${fmt(v)}\%\)`; } }),
        steps([R`النسبة = الجزء ÷ الكل`, R`\(\frac{${a2}}{${W2}} = ${fmt(p2 / 100)}\)`, R`\(${fmt(p2 / 100)} = ${p2}\%\)`]));
    }
    var p3 = pick(rng, [5, 10, 15, 20, 25, 30, 40, 60, 75]), W3 = niceN(rng, p3, 200, 3000), a3 = p3 * W3 / 100;
    return out(R`دفع خالد دفعة أولى قدرها ${fmt(a3)} ريالاً، وهي تمثل ${p3}% من ثمن جهاز. ما ثمن الجهاز؟`,
      numOptions(rng, W3, [a3 * p3 / 100, a3 * 100 / (100 - p3), a3 + p3 * 10], "ريالاً"),
      steps([R`الجزء = النسبة × الكل ← \(${fmt(a3)} = ${fmt(p3 / 100)} \times b\)`, R`\(b = \frac{${fmt(a3)}}{${fmt(p3 / 100)}} = ${fmt(W3)}\) ريالاً.`, R`تحقق: \(${fmt(p3 / 100)} \times ${W3} = ${fmt(a3)}\) ✓`]));
  }

  /* ===================================================== الدرس 9 */
  function g9(level, rng) {
    function pctFmt(v) { return R`\(${fmt(v)}\%\)`; }
    if (level === 1 || level === 2) {
      var inc = level === 1, p = inc ? pick(rng, [5, 10, 15, 20, 25, 40, 50, 60, 75]) : pick(rng, [5, 10, 15, 20, 25, 30, 40, 50]);
      var O = niceN(rng, p, 20, 600), ch = p * O / 100, N = inc ? O + ch : O - ch;
      var wrongByNew = round2(ch / N * 1000) / 10;
      var kindT = inc ? "زيادة" : "نقصان", other = inc ? "نقصان" : "زيادة";
      var items = inc ? ["سعر سلعة", "ريالاً"] : ["عدد زوار متحف", "زائراً"];
      var o = textOptions(rng, kindT + " بنسبة " + pctFmt(p), [kindT + " بنسبة " + pctFmt(wrongByNew), other + " بنسبة " + pctFmt(p), kindT + " بنسبة " + pctFmt(ch)], [kindT + " بنسبة " + pctFmt(p + 5), kindT + " بنسبة " + pctFmt(p + 10), other + " بنسبة " + pctFmt(wrongByNew)]);
      return out(R`${inc ? "ارتفع" : "انخفض"} ${items[0]} من ${O} إلى ${N} ${items[1]}. ما التغير المئوي؟`, o,
        steps([R`مقدار التغير: \(${Math.max(O, N)} - ${Math.min(O, N)} = ${fmt(ch)}\)`, R`نقسم على الكمية الأصلية: \(\frac{${fmt(ch)}}{${O}} = ${fmt(p / 100)}\)`, R`\(${fmt(p / 100)} \times 100\% = ${p}\%\) ${kindT} (لأن الكمية ${inc ? "زادت" : "نقصت"}).`]));
    }
    var v = pick(rng, ["disc", "vat", "orig"]);
    if (v === "disc") {
      var d = pick(rng, [10, 20, 25, 30, 40, 50, 15]), P = niceN(rng, d, 60, 800), dv = d * P / 100;
      return out(R`سعر معطف ${P} ريالاً، وعليه خصم ${d}%. ما سعره بعد الخصم؟`, numOptions(rng, P - dv, [dv, P + dv, P - d], "ريالاً"),
        steps([R`قيمة الخصم: \(${fmt(d / 100)} \times ${P} = ${fmt(dv)}\) ريالاً.`, R`السعر بعد الخصم: \(${P} - ${fmt(dv)} = ${fmt(P - dv)}\) ريالاً.`]));
    }
    if (v === "vat") {
      var P2 = ri(rng, 2, 40) * 20, t = P2 * 0.15;
      return out(R`سعر منتج قبل الضريبة ${P2} ريالاً. ما سعره بعد إضافة ضريبة القيمة المضافة 15%؟`, numOptions(rng, P2 + t, [t, P2 + 15, P2 * 1.5], "ريالاً"),
        steps([R`قيمة الضريبة: \(0.15 \times ${P2} = ${fmt(t)}\) ريالاً.`, R`السعر النهائي: \(${P2} + ${fmt(t)} = ${fmt(P2 + t)}\) ريالاً.`]));
    }
    var d3 = pick(rng, [10, 20, 25, 40, 50]), O3 = niceN(rng, d3, 60, 600), F = O3 * (100 - d3) / 100;
    return out(R`بعد خصم ${d3}% أصبح سعر حقيبة ${fmt(F)} ريالاً. ما سعرها الأصلي؟`,
      numOptions(rng, O3, [F * (1 + d3 / 100), F + d3, F * d3 / 100], "ريالاً"),
      steps([R`بعد خصم ${d3}% يبقى \(${100 - d3}\%\) من السعر الأصلي.`, R`\(${fmt((100 - d3) / 100)} \times b = ${fmt(F)}\)`, R`\(b = \frac{${fmt(F)}}{${fmt((100 - d3) / 100)}} = ${O3}\) ريالاً.`]));
  }

  /* ===================================================== الدرس 10 */
  var PAIRS = [
    [1, 5, "متناظرتان", true], [2, 6, "متناظرتان", true], [3, 7, "متناظرتان", true], [4, 8, "متناظرتان", true],
    [1, 4, "متقابلتان بالرأس", true], [2, 3, "متقابلتان بالرأس", true], [5, 8, "متقابلتان بالرأس", true], [6, 7, "متقابلتان بالرأس", true],
    [3, 6, "متبادلتان داخلياً", true], [4, 5, "متبادلتان داخلياً", true], [1, 8, "متبادلتان خارجياً", true], [2, 7, "متبادلتان خارجياً", true],
    [3, 5, "داخليتان على جهة واحدة من القاطع", false], [4, 6, "داخليتان على جهة واحدة من القاطع", false],
    [1, 2, "متجاورتان على مستقيم", false], [3, 4, "متجاورتان على مستقيم", false], [5, 7, "متجاورتان على مستقيم", false], [6, 8, "متجاورتان على مستقيم", false]
  ];
  var ACUTE = { 2: 1, 3: 1, 6: 1, 7: 1 };
  function deg(v) { return R`\(${fmt(v)}^\circ\)`; }
  function g10(level, rng) {
    var degFmt = { fmt: deg };
    if (level === 1) {
      if (rng() < 0.5) {
        var a = ri(rng, 10, 80);
        return out(R`ما قياس الزاوية المتممة للزاوية \(${a}^\circ\)؟`, numOptions(rng, 90 - a, [180 - a, a, 360 - a], "", degFmt),
          steps([R`مجموع الزاويتين المتتامتين \(90^\circ\).`, R`\(90^\circ - ${a}^\circ = ${90 - a}^\circ\)`]));
      }
      var b = ri(rng, 20, 170);
      if (b === 90) b = 95;
      return out(R`ما قياس الزاوية المكملة للزاوية \(${b}^\circ\)؟`, numOptions(rng, 180 - b, [Math.abs(90 - b), b, 360 - b], "", degFmt),
        steps([R`مجموع الزاويتين المتكاملتين \(180^\circ\).`, R`\(180^\circ - ${b}^\circ = ${180 - b}^\circ\)`]));
    }
    if (level === 2) {
      var pr = pick(rng, PAIRS);
      if (rng() < 0.5) pr = [pr[1], pr[0], pr[2], pr[3]];
      var acute = ri(rng, 35, 80), given = ACUTE[pr[0]] ? acute : 180 - acute, ans = pr[3] ? given : 180 - given;
      var fig = (window.FIGS && window.FIGS.parallel) || "";
      return out(R`في الشكل، المستقيمان ل و م متوازيان. إذا كان \(\angle ${pr[0]} = ${given}^\circ\)، فما قياس \(\angle ${pr[1]}\)؟` + fig,
        numOptions(rng, ans, [180 - ans, Math.abs(90 - ans), 360 - ans], "", degFmt),
        steps([R`الزاويتان \(\angle ${pr[0]}\) و \(\angle ${pr[1]}\) ${pr[2]}.`, pr[3] ? R`إذن هما متطابقتان: \(\angle ${pr[1]} = ${given}^\circ\).` : R`إذن هما متكاملتان: \(\angle ${pr[1]} = 180^\circ - ${given}^\circ = ${ans}^\circ\).`]));
    }
    var v = pick(rng, ["eq", "supp", "comp"]);
    if (v === "eq") {
      var x = ri(rng, 5, 30), p = ri(rng, 2, 5), q = ri(rng, 1, 25), val = p * x + q;
      if (val > 170) { x = 10; val = p * x + q; }
      var rel = pick(rng, ["متقابلتان بالرأس", "متبادلتان داخلياً (والمستقيمان متوازيان)", "متناظرتان (والمستقيمان متوازيان)"]);
      return out(R`زاويتان ${rel}، قياس إحداهما \((${p}x + ${q})^\circ\) وقياس الأخرى \(${val}^\circ\). ما قيمة \(x\)؟`,
        numOptions(rng, x, [(val + q) / p, val - q, (180 - val - q) / p]),
        steps([R`الزاويتان متطابقتان: \(${p}x + ${q} = ${val}\)`, R`\(${p}x = ${val} - ${q} = ${val - q}\)`, R`\(x = \frac{${val - q}}{${p}} = ${x}\)`]));
    }
    var total = v === "supp" ? 180 : 90, ks = v === "supp" ? [2, 3, 4, 5] : [2, 4, 5, 8], k = pick(rng, ks), small = total / (k + 1), askBig = rng() < 0.5;
    var word = v === "supp" ? "متكاملتان" : "متتامتان", kw = { 2: "ضعف", 3: "ثلاثة أمثال", 4: "أربعة أمثال", 5: "خمسة أمثال", 8: "ثمانية أمثال" }[k];
    var ans3 = askBig ? small * k : small;
    return out(R`زاويتان ${word}، قياس إحداهما ${kw} قياس الأخرى. ما قياس الزاوية ${askBig ? "الكبرى" : "الصغرى"}؟`,
      numOptions(rng, ans3, [askBig ? small : small * k, total / k, total - ans3 / 2], "", degFmt),
      steps([R`نفرض الصغرى \(x\) والكبرى \(${k}x\).`, R`\(x + ${k}x = ${total}\) ← \(${k + 1}x = ${total}\) ← \(x = ${small}\)`, R`الصغرى \(${small}^\circ\) والكبرى \(${small * k}^\circ\).`]));
  }

  var GENERATORS = { 1: g1, 2: g2, 3: g3, 4: g4, 5: g5, 6: g6, 7: g7, 8: g8, 9: g9, 10: g10 };

  /* مولد أرقام عشوائية بذرة ثابتة (لتحدي اليوم) */
  function seeded(seed) {
    var a = seed >>> 0;
    return function () {
      a = (a + 0x6D2B79F5) >>> 0;
      var t = a;
      t = Math.imul(t ^ (t >>> 15), t | 1);
      t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }

  function generate(lessonId, level, rng) {
    rng = rng || Math.random;
    var fn = GENERATORS[lessonId];
    for (var tries = 0; tries < 8; tries++) {
      try {
        var p = fn(level, rng);
        if (p && p.options && p.options.length >= 2 && p.answer >= 0) { p.lesson = lessonId; p.level = level; return p; }
      } catch (e) { if (window.console) console.warn("generator error", lessonId, level, e); }
    }
    return null;
  }

  window.MathGen = { generate: generate, seeded: seeded, shuffle: shuffle, fmt: fmt };
})();
