# SmartResponsiveGUI — نظام التحجيم التلقائي الذكي لواجهات Roblox

سكربت واحد (`SmartResponsiveGUI.client.luau`) يجعل أي واجهة GUI مناسبة لكل الأجهزة
دون تغيير التصميم الأصلي (ألوان، خطوط، صور، أنيميشن، أسماء، ترتيب، وظائف).

## مكان وضع السكربت

1. في Roblox Studio افتح `StarterGui` → اختر الـ **ScreenGui** المستهدف.
2. اضغط **+** على الـ ScreenGui → أضف **LocalScript**.
3. الصق محتوى `SmartResponsiveGUI.client.luau` داخله (واسمه مثلًا `SmartResponsiveGUI`).

يجب أن يكون الـ LocalScript **ابنًا للـ ScreenGui** (أو في أي مكان داخله).

بديل اختياري: ضعه في `StarterPlayer > StarterPlayerScripts` فيعمل تلقائيًا على كل
واجهات اللاعب (كل ScreenGui في PlayerGui).

## كيف يعمل (مختصر)

1. **اكتشاف الجهاز**: هاتف صغير / هاتف / جهاز لوحي / كمبيوتر / كونسول، مع الاتجاه
   والنسبة والدقة (`AbsoluteSize`, `TouchEnabled`, `IsTenFootInterface`, ...).
2. **استنتاج دقة التصميم**: يقيس أكبر لوحة في الواجهة ليعرف على أي دقة صُممت
   (ليس نسبة ثابتة لكل الأجهزة) — أو اضبطها يدويًا بـ Attribute.
3. **اختيار أهداف التحجيم بذكاء**: العنصر الممتد مع الشاشة (`Size.Scale ≥ 0.9`،
   مثل الخلفيات والأشرطة) لا يُحجَّم بـ UIScale — بل يُحجَّم الـ Offset فقط ويُغاص
   إلى أبنائه. اللوحات العادية تأخذ `UIScale` واحدًا (بلا تكرار).
4. **معامل التحجيم**: نسبة احتواء + تهدئة (damping) + معامل الجهاز + حدود دنيا/عليا،
   ثم **بحث ثنائي** على أكبر معامل يبقي كل اللوحات داخل المساحة الآمنة.
5. **ضبط نهائي**: منع الخروج عن الشاشة، تناسب الأبعاد (`UIAspectRatioConstraint`)،
   أهداف لمس ≥ 44px (`UISizeConstraint`)، نصوص مقروءة، مسافات `UIPadding` و`UIListLayout`
   و`UIGridLayout`، مناطق الأمان/النوتش، وتنقل يد التحكم.
6. **التحديث**: بالأحداث فقط (`AbsoluteSize`, `ViewportSize`, `LastInputTypeChanged`,
   `TopbarInset`, `DescendantAdded/Removing`) مع تهدئة — بدون حلقات مستمرة.

## خيارات (Attributes على الـ ScreenGui)

| Attribute | النوع | الافتراضي | الوظيفة |
|---|---|---|---|
| `Responsive_DesignResolution` | Vector2 | تلقائي | دقة التصميم الأصلية |
| `Responsive_PreserveAspect` | boolean | true | منع تشوه النسب |
| `Responsive_ClampIntoScreen` | boolean | true | منع الخروج عن الشاشة |
| `Responsive_ScaleText` | boolean | true | ضمان قراءة النصوص |
| `Responsive_TouchTargets` | boolean | true | أزرار مناسبة للمس |
| `Responsive_GamepadSupport` | boolean | true | تنقل يد التحكم |
| `Responsive_ApplySafeInsets` | boolean | true | النوتش + الشريط العلوي |
| `Responsive_Debug` | boolean | false | طباعة تقرير التحجيم |

لاستثناء عنصر (هو وأبنائه): اضبط عليه `ResponsiveIgnore = true`.

يكتب السكربت للقراءة فقط: `Responsive_AppliedScale` و`Responsive_DeviceClass`.

## نتائج الاختبار الحسابي (لوحة 700×450 مركزية)

| الجهاز | الدقة | الصنف | التحجيم | الحجم الناتج |
|---|---|---|---|---|
| iPhone SE | 667×375 | PhoneSmall | 0.652 | 456×293 |
| iPhone 14 | 844×390 | Phone | 0.610 | 427×274 |
| هاتف عمودي | 390×844 | Phone | 0.535 | 374×241 |
| iPad | 1024×768 | Tablet | 0.830 | 581×374 |
| لابتوب | 1366×768 | Desktop | 1.037 | 726×467 |
| 1080p | 1920×1080 | Desktop | 1.275 | 892×574 |
| 4K | 3840×2160 | Desktop | 1.350 | 945×608 |
| Ultrawide | 3440×1440 | Desktop | 1.350 | 945×608 |
| كونسول | 1920×1080 | Console | 1.466 | 1026×660 |

في كل الحالات: لا خروج عن الحدود، والنسبة الأصلية محفوظة (1.556 / 1.778).
