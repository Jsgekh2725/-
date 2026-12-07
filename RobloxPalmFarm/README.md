# نظام مزرعة النخيل – Roblox Palm Farm Simulator (الجزء الأول)

نظام كامل وجاهز للعمل، مقسّم إلى `Script` و `LocalScript` و `ModuleScript`، مع إنشاء
`RemoteEvents` تلقائياً من السيرفر. كل العمليات الحساسة تُنفَّذ ويتم التحقق منها في السيرفر.

---

## 1) اصطلاح أسماء الملفات

| امتداد الملف | نوعه في Roblox Studio |
|---|---|
| `*.server.lua` | **Script** (سيرفر) |
| `*.client.lua` | **LocalScript** (عميل) |
| `*.lua` (بدون لاحقة) | **ModuleScript** |

اسم الكائن في الاستوديو = اسم الملف **بدون** الامتدادات.
مثال: `PalmFarmBootstrap.server.lua` ← `Script` اسمه `PalmFarmBootstrap`.

---

## 2) مكان كل ملف بالتحديد

```
ServerScriptService
├── PalmFarmBootstrap              (Script)        ← PalmFarmBootstrap.server.lua
└── Modules                        (Folder)
    ├── Config                     (ModuleScript)  ← كل الأرقام والأسماء
    ├── Util                       (ModuleScript)  ← دوال مساعدة
    ├── RateLimiter                (ModuleScript)  ← التهدئة ومنع السبام
    ├── Remotes                    (ModuleScript)  ← إنشاء RemoteEvents
    ├── Runtime                    (ModuleScript)  ← مجلدات الأشياء المؤقتة
    ├── PlantRegistry              (ModuleScript)  ← ذاكرة النخلات
    ├── FarmService                (ModuleScript)  ← نظام توزيع المزارع
    ├── TeleportService            (ModuleScript)  ← نظام الانتقال
    ├── SoilEffect                 (ModuleScript)  ← تأثير التربة
    ├── PlantingService            (ModuleScript)  ← نظام الزراعة
    ├── PalmGrowthService          (ModuleScript)  ← نظام نمو النخلة
    ├── DateService                (ModuleScript)  ← ظهور التمر ومراحله
    ├── HarvestService             (ModuleScript)  ← نظام جمع التمر (طيران التمر)
    ├── ShovelService              (ModuleScript)  ← حذف النخيل بالمجرفة
    ├── InventoryService           (ModuleScript)  ← حفظ واسترجاع الأدوات والبذور
    ├── PlantPersistence           (ModuleScript)  ← تحويل النخلات والتمر لبيانات حفظ
    └── DataService                (ModuleScript)  ← الحفظ في DataStore

ReplicatedStorage
├── SharedModules                  (Folder)
│   ├── RemoteNames                (ModuleScript)
│   └── SharedConfig               (ModuleScript)
└── RemoteEvents                   (Folder)  ← يُنشئه السيرفر تلقائياً، لا تنشئه يدوياً
    ├── PlantSapling               (RemoteEvent)
    ├── RequestTeleport            (RemoteEvent)
    ├── RemovePalm                 (RemoteEvent)
    ├── FarmAssigned               (RemoteEvent)
    └── Notify                     (RemoteEvent)

StarterGui
└── TleGui                         (ScreenGui)     ← موجود مسبقاً
    └── TleFrame                   (Frame)         ← موجود مسبقاً
        ├── MzrTle                 (ImageButton)   ← موجود مسبقاً
        ├── BayTle                 (ImageButton)   ← موجود مسبقاً
        ├── SellTle                (ImageButton)   ← موجود مسبقاً
        └── TleButtonsClient       (LocalScript)   ← TleButtonsClient.client.lua

StarterPlayer
└── StarterPlayerScripts
    ├── PlantingClient             (LocalScript)   ← PlantingClient.client.lua
    ├── ShovelClient               (LocalScript)   ← ShovelClient.client.lua
    └── PalmInteractionClient      (LocalScript)   ← PalmInteractionClient.client.lua

ServerStorage  (موجودة مسبقاً، لا تُغيَّر أسماؤها)
├── Palm1            (Model)  ← النخلة، بارتاتها مسمّاة 1، 2، 3 … بالتسلسل
├── Palm11           (Model)  ← التمر المرحلة 1
├── Palm12           (Model)  ← التمر المرحلة 2
├── Palm13           (Model)  ← التمر المرحلة 3
├── النخلة الاصيلة    (Tool)
└── التمر             (Tool)

Workspace
├── SpaPart1 … SpaPart6   (سبون المزارع)
├── GatPart1 … GatPart6   (أرضية المزارع)
├── ShopPart
├── SellPart
└── PalmFarmRuntime  (Folder) ← يُنشئه السيرفر تلقائياً للأشياء المؤقتة
```

> ملاحظة: مجلد `Modules` داخل `ServerScriptService` **لازم** بهذا الاسم بالضبط،
> لأن `PalmFarmBootstrap` يبحث عنه بـ `WaitForChild("Modules")`.

---

## 3) كيف يعمل النظام

### توزيع المزارع (`FarmService`)
- عند دخول اللاعب يُختار له رقم مزرعة عشوائي من الأرقام **الفارغة** فقط.
- الرقم مشترك بين السبون والأرضية: من حصل على `SpaPart3` فمزرعته `GatPart3`.
- الرقم محفوظ في `playerFarm[userId]` + خاصية `FarmIndex` على اللاعب، ولا يتغير أبداً
  طوال وجوده في السيرفر.
- عند الخروج: `FarmService.release` يُفرغ المزرعة فوراً لتُعطى لغيره، ومع ذلك يتم
  تنظيف نخلاته ومجلده المؤقت.
- إذا دخل لاعب سابع (لا توجد مزرعة): يُبلَّغ برسالة، ولا يستطيع الانتقال إلى مزرعة أحد.
  **يُنصح بضبط عدد اللاعبين لكل سيرفر على 6** في إعدادات اللعبة.

### الانتقال (`TeleportService`)
- العميل لا يرسل بارتاً، بل يرسل كلمة واحدة فقط: `farm` / `shop` / `sell`.
- السيرفر هو من يحدد البارت: `farm` تستخدم رقم مزرعة اللاعب نفسه، لذلك
  **من المستحيل الانتقال إلى مزرعة لاعب آخر** حتى لو تلاعب العميل بالطلب.
- كولداون 0.5 ثانية (`Config.Teleport.Cooldown`) + منع تنفيذ طلبين في نفس الوقت (`setBusy`).
- الوجهة تُحسب فوق سطح البارت: قمة البارت + المسافة الحقيقية بين قدمي الشخصية
  و `HumanoidRootPart` (تعمل مع **R6 و R15**) + ارتفاع إضافي، والنقل يتم عبر
  `HumanoidRootPart.CFrame` مع تصفير السرعة.

### الزراعة (`PlantingService` + `SoilEffect`)
تحققات السيرفر بالترتيب:
1. نوع البيانات القادمة من العميل (`Vector3` / `BasePart`).
2. وجود شخصية حية.
3. أداة `النخلة الاصيلة` **داخل الشخصية** (أي ممسوكة باليد فعلاً).
4. ملكية المزرعة.
5. مكان الضغط داخل `GatPart` الخاص باللاعب (البارت أو أحد أبنائه + التحقق من الحدود).
6. المسافة بين اللاعب ومكان الضغط (≤ 60).
7. عدم وجود نخلة قريبة (≤ 6 ستود) ← منع زراعة نخلتين في نفس المكان.
8. الحد الأعلى لعدد النخلات في المزرعة.
9. تهدئة 1.5 ثانية بين كل زراعة.

بعد النجاح: تُحذف الأداة من اليد **ومن الحقيبة**، وتُزرع النخلة في نفس النقطة بالضبط.

### الخط الزمني (قابل للتعديل من `Config`)

| اللحظة | ما يحدث |
|---|---|
| 0 ث | دائرة ترابية بنية غامقة، غير مكتملة وغير منتظمة، فوق سطح المزرعة |
| 3 ث | يبدأ لون التربة بالاختفاء تدريجياً (خلال ثانيتين) حتى يعود لون الأرض (دائرة واحدة فقط) |
| 5 ث | انتهاء اختفاء التربة، ثم انتظار 5 ثوانٍ إضافية |
| 10 ث | **بدء نمو النخلة** |
| 90–120 ث | ظهور البارتات المرقمة واحداً بعد آخر (ظهور فوري، والفاصل = الزمن ÷ عدد البارتات) |
| + 7 ث | ظهور أول حبة تمر `Palm11` في بارت عشوائي |
| + 20–30 ث (عشوائي) | استبدال فوري بـ `Palm12` |
| + 20–30 ث (عشوائي) | استبدال فوري بـ `Palm13` + ظهور `ProximityPrompt` |
| + 30–40 ث (عشوائي) | بدء حبة جديدة (إن كان العدد < 5) |

### نمو النخلة (`PalmGrowthService`)
- نسخة من `Palm1` تُثبَّت بالكامل (`Anchored = true`) فلا تسقط ولا تتحرك.
- تُقرأ البارتات المرقمة وتُرتَّب **رقمياً** (1، 2، … 147) لا أبجدياً.
- الإخفاء = `Transparency = 1` + `CanCollide = false` مع حفظ القيم الأصلية في خصائص،
  والإظهار يرجّعها فوراً (لا تدريج شفافية).
- خيط مستقل لكل نخلة (`task.spawn` + `task.wait`)، فلا حلقات عامة ولا استهلاك دائم،
  ويدعم نمو عدة نخلات لعدة لاعبين في نفس الوقت.
- عند الاكتمال: `DateService.onPalmComplete`.

### التمر (`DateService`)
- الأماكن المسموحة: `221, 168, 196, 170, 153, 181, 182, 210, 129, 158, 211, 160, 186, 189, 161, 166` ويتم **التأكد من وجود البارت**
  داخل الموديل قبل استخدامه (`FindFirstChild(name, true)`).
- يُفضَّل المكان الفارغ دائماً، فلا تظهر حبتان في نفس المكان ما دام هناك مكان آخر.
- حجز المكان وزيادة العدّاد يحدثان **في نفس اللحظة** بدون أي انتظار بينهما، فلا
  يمكن تجاوز الحد الأقصى (5) بأي حال.
- تغيير المرحلة = إنشاء موديل المرحلة الجديدة في نفس الموضع ثم حذف القديم (فوري،
  بنفس المكان والاتجاه لأن الوضع إزاحة فقط بدون أي تدوير).
- كل حبة لها مراحلها المستقلة تماماً.

### جمع التمر (`HarvestService`)
- **لا يوجد RemoteEvent للجمع إطلاقاً**: الحدث يأتي من `ProximityPrompt.Triggered`
  وهو حدث سيرفر، فلا يستطيع اللاعب تحديد حبة أو مكان من اختياره.
- التحقق: الملكية + المرحلة الأخيرة فقط + لم تُجمع سابقاً + المسافة + تهدئة 0.5 ث.
- الحبة تُعلَّم `collected = true` ويُحذف الـ Prompt **قبل** إعطاء الأداة، فلا يمكن
  جمع نفس الحبة مرتين.
- تُنسخ أداة `التمر` من `ServerStorage` إلى الحقيبة، ثم يُحرَّر المكان وتبدأ حبة
  جديدة فوراً إذا كان العدد أقل من 5.
- `PalmInteractionClient` يخفي أزرار التفاعل الخاصة بالآخرين (تجميل فقط؛ الرفض
  الحقيقي في السيرفر).

### التنظيف عند الخروج
`PlayerRemoving` ينفذ: تحرير المزرعة + حذف بيانات التهدئة + حذف النخلات من الذاكرة +
حذف مجلد `Workspace > PalmFarmRuntime > Player_<UserId>` بكل ما فيه.

---

## 4) خطوات التركيب في الاستوديو

1. أنشئ `Folder` باسم `Modules` داخل `ServerScriptService`، وضع فيه كل ملفات
   `src/ServerScriptService/Modules` كـ **ModuleScript**.
2. ضع `PalmFarmBootstrap` كـ **Script** داخل `ServerScriptService` مباشرة.
3. أنشئ `Folder` باسم `SharedModules` داخل `ReplicatedStorage` وضع فيه
   `RemoteNames` و `SharedConfig` كـ **ModuleScript**.
4. ضع `TleButtonsClient` كـ **LocalScript** داخل `StarterGui > TleGui > TleFrame`.
5. ضع `PlantingClient` و `PalmInteractionClient` كـ **LocalScript** داخل
   `StarterPlayer > StarterPlayerScripts`.
6. تأكد أن `ServerStorage` يحتوي: `Palm1`, `Palm11`, `Palm12`, `Palm13`,
   وأداة `النخلة الاصيلة`، وأداة `التمر`.
7. تأكد أن `Workspace` يحتوي: `SpaPart1..6`, `GatPart1..6`, `ShopPart`, `SellPart`.
8. شغّل اللعبة: ستجد في الـ Output أسطر `[PalmFarm] تم تشغيل ...` لكل نظام.

### نقاط مهمة قبل التشغيل
- أدوات `Tool` يجب أن تحتوي `Handle` أو تضبط `RequiresHandle = false`، وإلا لن يتمكن
  اللاعب من حملها.
- `Config.GiveSaplingOnSpawn = true` يعطي اللاعب شتلة واحدة عند كل ظهور لتجربة النظام.
  **أوقفه (`false`) عند إضافة نظام المتجر** حتى لا يحصل اللاعب على شتلات مجانية.
- إذا كانت أرضية المزرعة مجموعة موديلات بدل بارت واحد، أبقِ `GatPartN` بارتاً واحداً
  يغطي حدود المزرعة (ولو شفافاً) لأن النظام يستخدمه للتحقق من الحدود.

---

## 5) التوسعة مستقبلاً

النظام مبني ليُضاف إليه بدون إعادة بناء:

- **نظام جديد:** أنشئ `ModuleScript` داخل `Modules` فيه `init()`، ثم أضف سطراً واحداً
  في قائمة `systems` داخل `PalmFarmBootstrap`. لا تعديل على أي نظام آخر.
- **حدث جديد بين العميل والسيرفر:** أضف اسمه في `RemoteNames` فقط، و `Remotes.init`
  ينشئه تلقائياً.
- **أرقام وأوقات:** كلها في `Config`، لا أرقام سحرية داخل السكربتات.
- **بيانات نخلة إضافية** (سقاية، تسميد، جودة، مستوى): أضف حقولك على جدول `plant`
  في `PlantRegistry` واستخدمها في نظامك الجديد.
- **بيع التمر:** استخدم `SellPart` + أداة `التمر` + نظام جديد `SellService`.
- **حفظ البيانات:** أضف `DataService` يستمع لنفس أحداث `PlayerAdded/PlayerRemoving`.

---

## 6) ملخص الحماية

| الخطر | الحماية |
|---|---|
| سبام الانتقال | `RateLimiter` 2 ث + `setBusy` |
| سبام الزراعة | `RateLimiter` 1.5 ث + `setBusy` |
| الانتقال لمزرعة الغير | العميل يرسل كلمة فقط، والسيرفر يستخدم رقم مزرعة اللاعب |
| الزراعة بلا أداة | التحقق من وجود `Tool` داخل الشخصية |
| الزراعة خارج المزرعة | التحقق من البارت + حدود `GatPart` |
| الزراعة من بعيد | التحقق من المسافة (60) |
| نخلتان في نفس المكان | التحقق من التباعد (6) |
| جمع التمر مرتين | `collected` + حذف الـ Prompt قبل إعطاء الأداة |
| الجمع قبل النضوج | التحقق من `stage == Palm13` و `ripe` |
| تجاوز 5 حبات | الحجز وزيادة العدّاد في نفس اللحظة |
| إنشاء أداة التمر بالاستغلال | لا يوجد Remote للجمع؛ النسخ من `ServerStorage` فقط |
| بيانات مزيفة من العميل | التحقق من الأنواع والقيم قبل أي استخدام |
| بقايا بعد الخروج | تنظيف كامل في `PlayerRemoving` |

---

## 7) نظام الحفظ (DataStore)

- `DataService` يحمّل بيانات اللاعب عبر `UpdateAsync` مع قفل جلسة، ثم يسترجع الأدوات
  (`InventoryService`) والنخلات والتمر (`PlantPersistence`) بعد تحديد المزرعة.
- لا تُحفظ الموديلات، بل: الموقع النسبي داخل `GatPart`، حالة النمو، المرحلة، والوقت المتبقي.
- الوقت لا يمر واللاعب خارج اللعبة: يُستكمل من حيث توقف.
- الحفظ: عند الخروج + كل 60 ثانية + `BindToClose`، مع إعادة المحاولة عند الفشل.
- الزراعة والجمع ممنوعان قبل اكتمال التحميل (`DataService.isReady`).
- داخل Studio: فعّل `Game Settings > Security > Enable Studio Access to API Services`
  وإلا سيعمل النظام بدون حفظ (مع تحذير في Output).
- عند الزراعة تُحذف الشتلة الممسوكة فقط، وتبقى بقية الشتلات المحفوظة في الحقيبة.

---

## 8) التحديث الثالث

- التمر معلّق أسفل بارت الظهور: أعلى نقطة في موديل التمر تلامس السطح السفلي للبارت.
- هدية البداية: بذرة واحدة مرة واحدة فقط لكل UserId (`starterGiftClaimed` في DataStore،
  تُكتب مع البذرة في نفس `UpdateAsync` الذي يحمّل البيانات).
- جمع التمر: الحبة تطير بمسار قوسي نحو اللاعب، والأداة تُعطى عند الوصول فقط.
  الحبة الطائرة محفوظة كـ "قيد التسليم" لو خرج اللاعب أثناء الطيران.
- المجرفة (`المجرفة` في ServerStorage): Hitbox أحمر على نخلات اللاعب فقط، والحذف
  يتم في السيرفر بعد التحقق، ويُحفظ فوراً فلا تعود النخلة.

## 9) التحديث الرابع: 5 أنواع نخيل + متجر + فلوس + بيع

### ملفات جديدة
| الملف | النوع | المكان |
|---|---|---|
| `PalmTypes` | ModuleScript | `ServerScriptService > Modules` |
| `ShopConfig` | ModuleScript | `ServerScriptService > Modules` |
| `MoneyService` | ModuleScript | `ServerScriptService > Modules` |
| `ShopService` | ModuleScript | `ServerScriptService > Modules` |
| `SellService` | ModuleScript | `ServerScriptService > Modules` |
| `NumberFormat` | ModuleScript | `ReplicatedStorage > SharedModules` |
| `ShopClient` | LocalScript | `StarterGui > ShopGui` |
| `MoneyClient` | LocalScript | `StarterGui > MonyGui` |
| `SellClient` | LocalScript | `StarterGui > SellItemTm` |

RemoteEvents جديدة (تُنشأ تلقائياً): `BuySeed`, `SellDates`, `OpenGui`.
مجلد جديد (يُنشأ تلقائياً): `ReplicatedStorage > PalmShopState` لحالة المتجر الموحّدة.

### أنواع النخيل
كل الأنواع في `PalmTypes.List`: الموديل، مراحل التمر، البذرة، أداة التمر، أوقات النمو،
أماكن ظهور التمر (اختياري لكل نوع)، وسعر البيع. إضافة نوع جديد = جدول جديد فقط.

### استمرار النمو أثناء الغياب
كل الأوقات بتوقيت Unix (`Util.now`). عند العودة يُحسب ما مر فعلاً، ويحاكي
`DateService` مراحل التمر والحبات الجديدة بنفس قواعد اللعب المباشر.
البيانات القديمة (أوقات متبقية) تُحوّل تلقائياً، ونوعها "النخلة الأصيلة".

### الإصلاحات
- المجرفة: Highlight أحمر على شكل النخلة الحقيقي بدل الصندوق.
- طيران التمر: يلاحق الشخصية بسرعة متزايدة حتى يلمسها فعلياً (بدون مدة ثابتة)،
  ثم يلتصق بها لحظة ويختفي، وبعدها تُعطى الأداة.

## 10) التحديث الخامس: أوقات + أسعار + تأكيد المجرفة + عداد النمو + المهمة السرية + نخلة العود + إخفاء النخلات

| النوع | نمو النخلة (ث) | كل مرحلة تمر (ث) | حبة جديدة (ث) | سعر البيع |
|---|---|---|---|---|
| الاصيل | 60–70 | 10 | 10 | 11–16 |
| النفود | 128–144 | 36–40 | 30–40 | 32–53 |
| الشامخة | 200–240 | 48–56 | 30–40 | 158–210 |
| الوديعة | 520–640 | 64–80 | 30–40 | 735–1313 |
| التبر | 1200–1600 | 96–104 | 30–40 | 3675–7875 |

- **المجرفة**: الضغط على النخلة المحددة يفتح `MgaGui > MgaFrame` (MgaButt1 تأكيد / MgaButt2 إلغاء). السيرفر (ShovelService) يتحقق ويحذف ويحفظ.
- **عداد النمو**: `GrowthTimerClient` يقرأ `GrowthEndAt` (النخلة) و `StageDueAt / DateStage / DateStages` (التمر) التي يكتبها السيرفر بساعة `GetServerTimeNow`.
- **المهمة السرية**: `SecretMissionService` + `MissionConfig`. البدء عبر RemoteEvent `StartMission` (بدون بيانات)، خصم 150,000 في السيرفر، عود خاص لكل لاعب في `Workspace > SecretMissionRuntime` فوق `MhmtAly`، التسليم عند `MhmtZr11` → بذرة "نخلة العود" مرة واحدة. الحالة محفوظة في قسم `mission`.
- **نخلة العود (Oud)**: مضافة في PalmTypes كنوع غير مكتمل (البذرة تُحفظ وتُعطى، الزراعة مرفوضة حتى تُضاف أسماء الموديل والمراحل وأداة التمر والأوقات والسعر).
- **AfaAln11**: `PalmVisibilityClient` يخفي نخلات الآخرين محلياً (LocalTransparencyModifier) بدون أي تغيير في العالم أو الحفظ.

## 11) التحديث السادس: عداد يتبع المؤشر + أسعار +5% + تطويرات قولد/رينبو + إشعار المتجر + نخلة العود + انتقال ProximityPrompt + لوحة الأونر

| النوع | سعر البيع الجديد (+5%) |
|---|---|
| الاصيل | 12–17 |
| النفود | 34–56 |
| الشامخة | 166–221 |
| الوديعة | 772–1379 |
| التبر | 3859–8269 |
| العود (Palm6) | 9450–15750 |

- **العداد** (`GrowthTimerClient`): نص واحد يتبع الماوس أو الإصبع، Raycast 10 مرات/ثانية، النص يتحدث كل ثانية.
- **التطويرات** (`DateMutations`): قولد 15% ×1.5، رينبو 5% ×5، تُحدَّد في السيرفر عند إنشاء الحبة وتُحفظ (`m`)، الأداة المطوّرة باسم خاص `(قولد)` / `(رينبو)` ومفتاح حفظ خاص. تلوين الرينبو عند العميل (`MutationVisualClient`).
- **إشعار المتجر** (`ShopRestockClient`): يعتمد على `PalmShopState.RestockId` الذي يزيد مع كل تجديد حقيقي.
- **نخلة العود**: Palm6 + Palm61/62/63، أداة التمر "تمر نخلة العود" (بديل تلقائي: قالب "تمر نخلة التبر").
- **الانتقال** (`PromptTeleportService` + `PromptTeleportConfig`): TlePro1 مدفوع 15,000 مرة واحدة (محفوظ في قسم `promptTeleports`)، TlePro2 مجاني.
- **لوحة الأونر** (`OwnerConfig` + `OwnerPanelService` + `ServerStorage > OwnerPanelClient`): للـ UserId الخاص بـ poxacot فقط، RemoteFunction `OwnerRequest` مع تحقق في كل طلب، Rate Limit، تأكيد للأوامر الحساسة، سجل في DataStore `PalmFarmAdminLog_v1`.
- **LiveSettings**: سرعة النمو ومضاعف الأموال ×2 (مزامنة عبر `ReplicatedStorage > PalmGameState`).

## 12) التحديث السابع: احتمالات التطويرات + أسعار -5% + أماكن تمر العود + مهمة MhmtMj8

- **التطويرات:** قولد 1% (×1.5)، رينبو 0.5% (×5)، عادي 98.5%. تُحدَّد عند إنشاء الحبة فقط وتُحفظ معها ومع الأداة.
- **الأسعار (-5%):** الاصيل 11–16، النفود 32–53، الشماخة 158–210، الوادية 733–1310، التبر 3666–7856، العود 8978–14963 (ثم مضاعف التطوير، في السيرفر فقط).
- **تمر العود:** فقط على البارتات 729، 798، 658، 727، 656، 654، 795، 722، 653، 650، 721، 718، 649، 716، 787، 647 (`PalmTypes.Oud.dateAttachParts`).
- **مهمة MhmtMj8:**
  - `FanMissionConfig` الإعدادات، و`FanNpc` الشخصيات (المظهر، المشهد، الملاحقة)، و`FanMissionService` منطق المهمة والحفظ (قسم `fanMission`).
  - `FanMissionClient` داخل ScreenGui `MhmtMj8`، و`FanSceneClient` في StarterPlayerScripts (خوف MhmtMj8 والاختفاء التدريجي).
  - المظهر: `ServerStorage > Mj8Fans > <اسم اللاعب>` إن وُجد، وإلا المظهر الحقيقي من Roblox.
  - الإكمال: 7 ثوانٍ مشي فعلي يقيسها السيرفر، أو هزيمة الخمسة. المكافأة: بذرة "نخلة النفود" مرة واحدة بعد نص MhmtMjNs2.
  - لوحة الأونر: حالة / إعادة تعيين / إكمال مهمة MhmtMj8.

## 13) التحديث الثامن: تطوير مشهد ومهمة MhmtMj8 (R6 + أنميشن + حوارات + تنظيف شامل)

- **أسباب المشاكل:**
  - ظهور R15: `CreateHumanoidModelFromUserId` ينشئ الشخصية بنوع جسم اللاعب نفسه.
  - مشاكل الظهور: القالب يُحمَّل مرة واحدة فقط (3 محاولات)، وارتفاع القدمين محسوب من صندوق يشمل الإكسسوارات، ولا يوجد فحص للمكان الفارغ ولا فحص دوري للشخصيات المفقودة.
  - بقاء المؤثرات: الإخفاء كان بـ `LocalTransparencyModifier` فقط، وهو لا يؤثر على Particles / Trails / Beams / Lights.
- **الإصلاح:**
  - R6 فقط: `GetHumanoidDescriptionFromUserId` + `CreateHumanoidModelFromDescription(..., R6)` مع فحص الأجزاء والمفاصل، وإعادة المحاولة حتى ينجح التحميل.
  - مكان آمن: Raycast + `GetPartBoundsInBox` + مسافة بين الشخصيات، مع فحص دوري يعيد أي شخصية مفقودة.
  - جلسة لكل لاعب تنظّف الاتصالات والملاحقة والشخصيات والمؤثرات.
- **ملفات جديدة:** `FanSceneData` (أنميشنات R6 والتصرفات والحوارات)، `SpeechBubble` (فقاعات الكلام).
- **ملفات معدّلة:** `FanMissionConfig`، `FanNpc`، `FanMissionService`، `FanSceneClient`.
