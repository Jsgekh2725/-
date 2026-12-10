# 🎬 POXACOT vs MOHMMEDDA — سينمائية روبلوكس PVP

سينمائية ثلاثية الأبعاد كاملة داخل Roblox Studio (بدون أي مودلز خارجية):
عملة روبوكس تتحول لوحش ذهبي ← شجرة ثلج عملاقة ← poxacot ياكل عملة ويتحول لوحش أضخم ← معركة نهائية ← نهاية كوميدية.
الوحشين مبنيين بالكود ومستوحين من صورة الكونسبت (Golden Robux Beast و Giant Frozen Tree Creature).

---

## 📁 الملفات وأماكنها في Roblox Studio

كل سكربت حجمه **أقل من 25,000 حرف**، عشان كذا الكود مقسّم على عدة ModuleScripts.

| الملف | النوع | المكان في Studio |
|---|---|---|
| `ServerScriptService/AvatarLoader.server.lua` | **Script** | `ServerScriptService` |
| `StarterPlayerScripts/CinematicMain.client.lua` | **LocalScript** | `StarterPlayer > StarterPlayerScripts` |
| `ReplicatedStorage/CinematicModules/*.lua` | **ModuleScript** (×14) | `ReplicatedStorage > CinematicModules` (Folder) |

### الموديولات (ModuleScripts) داخل مجلد `CinematicModules`

| الاسم (لازم يكون نفس الاسم بالضبط) | الوظيفة |
|---|---|
| `Config` | الإعدادات: الأسماء، الأحجام، الأصوات، الحوار |
| `Util` | محرك الوقت (سلو موشن) + Tween + أدوات |
| `Rig` | نظام تحريك المفاصل (Poses + Loops) |
| `Characters` | بناء poxacot و mohmmedda + الوجه المتحرك |
| `MonsterKit` | أدوات بناء الوحوش + وضعياتهم |
| `MonsterRobux` | وحش الروبوكس الذهبي (العادي + الضخم) |
| `MonsterTree` | وحش شجرة الثلج |
| `VFX` | كل التأثيرات (موجات، غبار، حطام، جليد، تفكك...) |
| `Environment` | الساحة + الإضاءة السينمائية |
| `CameraDirector` | الكاميرا السينمائية |
| `UI` | الأشرطة، العناوين، الترجمة، النص النهائي |
| `SceneKit` | أدوات مشتركة للمشاهد |
| `ScenesA` | المشاهد 1 → 4 |
| `ScenesB` | المشاهد 5 → 8 |

---

## ⚡ التركيب السريع (سحب وإفلات)

1. اسحب `CinematicModules.rbxmx` داخل نافذة Studio، وانقل المجلد الناتج إلى `ReplicatedStorage`.
2. اسحب `AvatarLoader.rbxmx` وانقله إلى `ServerScriptService`.
3. اسحب `CinematicMain.rbxmx` وانقله إلى `StarterPlayer > StarterPlayerScripts`.
4. اضغط **Play** ▶️

(أو اتبع الخطوات اليدوية تحت.)

## ⚙️ خطوات التركيب اليدوية

1. افتح Roblox Studio ← **Baseplate** جديد.
2. في `ReplicatedStorage` سوّ **Folder** واسمه `CinematicModules`.
3. داخل المجلد سوّ **14 ModuleScript** بنفس الأسماء اللي فوق، والصق كود كل ملف فيه.
4. في `ServerScriptService` سوّ **Script** اسمه `AvatarLoader` والصق كوده.
5. في `StarterPlayer > StarterPlayerScripts` سوّ **LocalScript** اسمه `CinematicMain` والصق كوده.
6. (اختياري لجودة أعلى) من `Lighting` غيّر `Technology` إلى **Future**.
7. اضغط **Play** ▶️ ، والسينمائية تبدأ تلقائياً.
8. بعد ما تخلص اضغط **R** عشان تعيدها.

> 💡 لتسجيل فيديو: استخدم مسجل روبلوكس (F12) أو OBS، وكبّر نافذة اللعبة.

---

## 👤 الأفاتار الحقيقي

`AvatarLoader` يحمّل أفاتار حساب **poxacot** و **mohmmedda** الحقيقي بنظام R6.
لو فشل التحميل (الاسم غلط أو ما فيه اتصال)، السينمائية تبني شخصيات R6 كلاسيكية بديلة بألوان مميزة:
- **poxacot**: كاب أسود بحافة ذهبية + شعار P
- **mohmmedda**: طاقية شتوية زرقاء + شعار ❄

لإيقاف الأفاتار الحقيقي: `Config.UseRealAvatars = false`

---

## 🔊 الأصوات

بعض الأصوات شغالة مباشرة لأنها موجودة داخل روبلوكس (خطوات، قفز، OOF، ...).
الباقي فاضي `""` لأن روبلوكس يغيّر صلاحيات الأصوات. عشان تضيفها:
1. افتح **Toolbox ← Audio** (أو Creator Store).
2. ابحث عن الصوت (roar, explosion, ice, crunch, burp, epic music ...).
3. انسخ الـ ID وحطه في `Config.Sounds`، مثال:
```lua
Roar = { Id = "rbxassetid://1234567890", Volume = 0.9 },
```

---

## 🎞️ المشاهد

| # | المشهد | أبرز اللقطات |
|---|---|---|
| 1 | THE ROBUX COIN | لقطة افتتاحية + بطاقة VS، لقطة قريبة جداً على العملة، قلب العملة بالسلو موشن، العملة تكبر ← انفجار ← وحش يكبر على مراحل ميكانيكية، العيون تشتعل، زئير |
| 2 | THE FIRST ATTACK | لقطة من فوق كتف mohmmedda، شحن ضربة ذهبية، مراوغة بالسلو موشن مع لفة كاملة، ضربة أرضية بحفرة وشقوق وحطام |
| 3 | THE SNOW TREE SUMMON | شقلبة للخلف، كرة ثلج، الثلج ينتشر بالأرض، شجرة عملاقة تطلع من الأرض، ضربة غصن بالسلو موشن والوحش يطير |
| 4 | THE BEAST FALLS | يحاول يقوم، شقوق ذهبية متوهجة، العيون ترمش، يطيح على ركبه، يتفكك لعملات روبوكس طايرة |
| 5 | THE SECOND TRANSFORMATION | الطاقة تصير عملة عملاقة، poxacot ياكلها (CHOMP! GULP!)، يكبر على مراحل، انفجار، وحش أضخم وأرعب |
| 6 | THE FINAL BATTLE | ضربة أرضية، هجوم جذور، ضربة كاسحة تكسر الأغصان، اندفاع ضخم، الشجرة تنهار وتنفجر جليد |
| 7 | LAST WORDS | حوار بالسعودي، موت روبلوكسي مبالغ فيه (OOF!)، بوف كرتوني، رسبون كوميدي |
| 8 | THE ULTIMATE SNACK | poxacot العملاق يرفعه بيديه وياكله (CHOMP!)، تكريعة BURRRP!، يرجع لحجمه، **POXACOT WINS!** |

---

## 🛠️ تعديلات سريعة (`Config`)

- `MonsterScale` / `MegaScale` / `TreeScale`: أحجام الوحوش
- `GiantPoxacotScale`: حجم poxacot في المشهد الأخير
- `ShowSceneTitles`: عناوين المشاهد
- `Letterbox`: الأشرطة السينمائية
- `Dialogue`: نصوص الحوار
- `ArenaOrigin`: مكان الساحة (بعيد عن خريطتك)
