# مساعد الكتابة العربي – Arabic Writing Assistant

موقع كامل في ملف واحد `worker.js` يعمل على Cloudflare Workers: يقدّم الواجهة ويتصل بـ Claude من جهة الخادم. مفتاح الـ API لا يصل إلى المتصفح أبداً.

## النشر

### الطريقة 1: من لوحة Cloudflare (بدون أدوات)
1. Workers & Pages ← Create ← Create Worker ← Deploy.
2. Edit code ← الصق محتوى `worker.js` كاملاً ← Deploy.
3. Settings ← Variables and Secrets ← Add ← النوع **Secret**، الاسم `ANTHROPIC_API_KEY`، والقيمة مفتاحك من console.anthropic.com.

### الطريقة 2: Wrangler
```bash
cd arabic-writing-assistant
npx wrangler secret put ANTHROPIC_API_KEY
npx wrangler deploy
```
للتجربة المحلية: ضع `ANTHROPIC_API_KEY=...` في ملف `.dev.vars` (لا ترفعه إلى git) ثم `npx wrangler dev`.

## الكتابة بيد التحكم (PlayStation وغيرها)
وصّل يد DualSense أو DualShock (أو أي يد قياسية) واضغط أي زر، فيظهر الكيبورد ومعه التعليمات.
| الزر | الوظيفة |
|---|---|
| الأسهم / العصا اليسرى | التنقل بين الحروف وأزرار الصفحة |
| ✕ | ضغط الحرف أو الزر (وعلى حقل نصي: الكتابة فيه) |
| ○ | حذف (وإغلاق المكتبة) |
| □ | مسافة |
| △ | حروف / رموز وحركات |
| L1 / R1 | تحريك المؤشر |
| L2 | أرقام عربية / إنجليزية |
| R2 | قبول الكلمة المقترحة |
| Options | سطر جديد |
| Create / Share | التبديل بين الكيبورد والصفحة |
| L3 / R3 | تراجع / إعادة |
| العصا اليمنى | تمرير الصفحة |

## المتغيرات
| الاسم | النوع | الوصف |
|---|---|---|
| `ANTHROPIC_API_KEY` | Secret (إلزامي) | مفتاح Anthropic |
| `MODEL` | Var (اختياري) | الافتراضي `claude-opus-5-5` |
| `SUGGEST_MODEL` | Var (اختياري) | نموذج الاقتراحات القصيرة (الكلمة التالية، الكلمات، الجمل). الافتراضي = `MODEL` |

## المسارات
- `GET /` الواجهة
- `GET /api/health` هل المفتاح مضبوط
- `POST /api/generate` قصة، فقرة، رسالة، تعبير، وأدوات النص (بث مباشر NDJSON)
- `POST /api/suggest` اقتراحات منظمة JSON: `word`، `next`، `sentence`، `vocab`

## الحماية
- الموجّهات تُبنى على الخادم من قيم محددة مسبقاً؛ الواجهة لا ترسل موجّه نظام.
- رفض الطلبات القادمة من مواقع أخرى (فحص Origin)، وحد أقصى لحجم النص.
- حدّ تقريبي 40 طلباً في الدقيقة لكل IP داخل كل نسخة من الـ Worker. للحماية الكاملة أضف Rate Limiting Rule من لوحة Cloudflare على `/api/*`.
