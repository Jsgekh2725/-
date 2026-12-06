# آخر نداء | THE LAST CALL

لعبة رعب قصصية عربية لـ Roblox: وادي السكون، 2008. *«بعض الوعود لا تنتهي أبداً».*

## حالة المشروع
| المرحلة | الحالة |
|---|---|
| 1. مخطط الخريطة وتوزيع المناطق والمقاسات + النموذج الرمادي | ✅ جاهزة للاختبار |
| 2. المباني والغرف والأثاث | ⏳ بانتظار تأكيد اختبار المرحلة 1 |
| 3 إلى 10 | — |

## البنية
```
the-last-call/
├─ default.project.json            Rojo
├─ build/TheLastCall_Phase1.rbxlx  ملف مكان جاهز يُفتح في Studio
├─ tools/
│  ├─ map_data.py                  مصدر الخريطة الوحيد (عدّل هنا)
│  ├─ generate_map.py              مدقق + مولّد MapLayout.lua والخرائط
│  └─ build_place.py               مولّد ملف المكان .rbxlx
├─ src/
│  ├─ ReplicatedStorage/Configuration/   MapLayout (مُولَّد)، DevConfig
│  ├─ ReplicatedStorage/SharedModules/   MapQueries
│  ├─ ServerStorage/MapTools/            MapBuilder، MapValidator
│  └─ ServerScriptService/               MapBootstrap، DevCommands
└─ docs/
   ├─ phase-1-map-blueprint.md     مستند المرحلة الأولى (ابدأ هنا)
   ├─ phase-1-test-checklist.md    قائمة الاختبار
   └─ map/                         الخريطة العلوية، مخطط البيت، تقرير المسار
```

## بداية سريعة
1. افتح `build/TheLastCall_Phase1.rbxlx` في Roblox Studio (File › Open from File)، أو استخدم `rojo serve`، أو انسخ الملفات يدوياً (التفاصيل في مستند المرحلة الأولى، القسم 11).
2. Command Bar: `require(game.ServerStorage.MapTools.MapBuilder).Build()`، أو اضغط Play مباشرة.
3. راقب تقرير `[MapValidator]` في Output.

## تعديل الخريطة
```bash
python3 tools/generate_map.py    # يرفض الحفظ إذا وجد تداخلاً أو باباً خاطئاً
```
