# عارض ملفات Google Drive (Cloudflare Worker)

موقع على Cloudflare Workers: تضع رابط ملف من Google Drive، فيُعرض الملف كاملاً داخل واجهة عربية، وأي شخص يفتح رابط الموقع يشاهد الملف مباشرة.

## المميزات
- يعرض الملف كاملاً بملء الصفحة (PDF، صور، فيديو، Word، Excel، PowerPoint، وغيرها).
- يدعم: ملفات Drive، والمجلدات، ومستندات وجداول وعروض ونماذج Google.
- يجلب اسم الملف تلقائياً ويعرضه أعلى الصفحة.
- أزرار: **تحميل**، **فتح في Google**، **ملء الشاشة**، **مشاركة رابط الموقع**.
- يعمل على الجوال والكمبيوتر.
- **إذا كان الرابط لمجلد فيديوهات:** يعرض كل الفيديوهات (والمجلدات الفرعية) كقائمة تشغيل مع صور مصغّرة، بحث، السابق/التالي، وتمييز ما تمت مشاهدته، ورابط مشاركة لكل فيديو.
- **تعزيز الصوت حتى 400%** عبر المشغل المحسّن (الفيديو يمر عبر الـ Worker)، ولو ما اشتغل فيديو يتحول تلقائياً لمشغل Drive.
- لوحة تحكم اختيارية `/admin` لتغيير الملف بدون تعديل الكود.

## ⚠️ قبل البدء: شارك الملف
في Google Drive: زر يمين على الملف ← **مشاركة** ← "الوصول العام" ← **أي شخص لديه الرابط** ← **عارض**.
بدون هذه الخطوة لن يظهر الملف للزوار.

## طريقة النشر السريعة (من لوحة Cloudflare بدون برامج)
1. ادخل [dash.cloudflare.com](https://dash.cloudflare.com) ← **Workers & Pages** ← **Create** ← **Create Worker** ← **Deploy**.
2. اضغط **Edit code**، احذف الكود الموجود، والصق محتوى ملف `worker.js` كاملاً.
3. في أعلى الكود عدّل هذا السطر وضع رابط ملفك:
   ```js
   const DRIVE_LINK = "https://drive.google.com/file/d/xxxxxxxx/view?usp=sharing";
   ```
4. اضغط **Deploy**. انتهى ✅ — رابط الموقع يكون مثل: `https://drive-viewer.اسمك.workers.dev`

## تفعيل لوحة التحكم `/admin` (اختياري)
لتغيير الملف من المتصفح بدون تعديل الكود:
1. **Workers & Pages ← KV** ← **Create namespace** (أي اسم).
2. افتح الـ Worker ← **Settings ← Bindings** ← **Add ← KV namespace**، الاسم: `DRIVE_KV` واختر الـ namespace.
3. **Settings ← Variables and Secrets** ← **Add** ← النوع **Secret**، الاسم: `ADMIN_PASSWORD` والقيمة كلمة مرور قوية.
4. افتح `https://موقعك/admin`، ضع الرابط وكلمة المرور واضغط **حفظ ونشر**.

> الرابط المحفوظ من لوحة التحكم له الأولوية على `DRIVE_LINK` الموجود في الكود.

## النشر عبر Wrangler (للمطورين)
```bash
cd drive-viewer-worker
npx wrangler deploy
```
ويمكن بدلاً من تعديل الكود تعيين الرابط كمتغير بيئة باسم `DRIVE_LINK`.

## الروابط المدعومة
| النوع | مثال |
|---|---|
| ملف Drive | `https://drive.google.com/file/d/ID/view` |
| رابط open/uc | `https://drive.google.com/open?id=ID` |
| مجلد | `https://drive.google.com/drive/folders/ID` |
| مستند | `https://docs.google.com/document/d/ID/edit` |
| جدول | `https://docs.google.com/spreadsheets/d/ID/edit` |
| عرض تقديمي | `https://docs.google.com/presentation/d/ID/edit` |
| نموذج | `https://docs.google.com/forms/d/ID/viewform` |

## (اختياري) مفتاح Google Drive API
الموقع يقرأ المجلد بدون أي مفتاح. لو حاب قراءة أدق (مجلدات كبيرة جداً)، أنشئ مفتاح API من Google Cloud وفعّل Drive API، ثم أضفه في الـ Worker كمتغير سري باسم `GOOGLE_API_KEY`.

> قائمة الفيديوهات تُحدَّث كل 5 دقائق تقريباً بعد إضافة فيديوهات جديدة للمجلد.
